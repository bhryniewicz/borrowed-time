# Sonda całego automatu bojowego (wariant a): film start fali → kręcenia → zaklęcia rzucane same → z częściami
# wyzwalacza zaklęcie czeka na zielono i odpala je klik → koniec fali i zamknięcie automatu.
# godot --path . res://tests/scenes/battle_whole_probe.tscn --write-movie X.avi --fixed-fps 30 -- --variant=a
#   [--still --lever=a|b --out=<plik.png>] – sam zrzut ekranu: trzy stany komór naraz; --auto = bez części, zaklęcie
#   właśnie rzuciło się samo; --slot8 = ósmy slot odblokowany; --hover8 = kursor na ósmym; --hover = kursor na stawkach,
#   --loot = Deszcz monet przed zaklęciami i dobicia (dymki premii, kartka zapłaty z łupem); --deny = bez Dusz
#   --stakes = ze stawkami I / II / III pod zegarem (ukryte od 29.12.2026)
#   --spell=<id> – zaklęcie do odblokowania (rat_race, shared_blame, brainstorm, time_bomb; działa też każde inne):
#   trafia na bębny i kamień (ósmy slot otwarty), a w walce dwa pociągnięcia rzucają je same; film kończy się po drugim.
#   Z --still zrzut w chwili, gdy kamień świeci po rzucie; [--spell-s=<s>] – ile czekać po rzucie (domyślnie 6)
#   [--prep=<plik.png>] – z --still: przed startem fali zrzut przygotowania (zwykły panel, do porównania);
#   [--after=<s>] – z --still: ile jeszcze odczekać przed zrzutem (np. trwający Deszcz monet)
# Na stdout `MARK <nazwa> <klatka>`.
extends "res://tests/scenes/phase_hud_probe.gd"

const TRIGGER := preload("res://scripts/systems/battle_trigger.gd")
const TURNS: Array[Dictionary] = [{"bolt": 8, "mark": 5}, {"mark": 8, "cleanup": 6}, {"cleanup": 8, "bolt": 4}]
const MANUAL: Array[Dictionary] = [{"frenzy": 9, "bolt": 5}]
const PULL_S := 3.4

var _symbols: Array


func _ready() -> void:
	_symbols = DB.balance.get_value("battle_reels.symbols", []).duplicate(true)
	_arg.merge({"variant": "a", "lever": "a", "souls": "46", "out": "", "spell": "", "spell-s": "6",
		"prep": "", "after": "0"}, true)
	_flags.append("--horda")
	super._ready()


func _horda() -> void:
	DB.balance.override("phase.boss.mini_hp", 5000)
	DB.balance.override("phase.boss.random_hp", 5000)
	DB.balance.override(BattleStakes.VISIBLE_KEY, "--stakes" in _flags)
	DB.balance.override("battle_reels.symbols", _symbols)
	DB.balance.override(BattleLever.KEY, str(_arg["lever"]))
	if _arg["spell"] != "":
		_unlock_spell(str(_arg["spell"]))
	_skip_to(PhaseSystem.HORDE_READY, 4, 1)
	_hud.sign_view.clear()
	while not _hud.visible or SceneTransition3D.covering(get_tree()) \
			or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START):
		await get_tree().process_frame
	Run.souls = 0 if "--deny" in _flags else int(_arg["souls"])
	Run.sand_ticks = DB.balance.s_to_ticks(525.0)
	if "--still" in _flags:
		await _still()
	elif _arg["spell"] != "":
		await _spell_movie(str(_arg["spell"]))
	else:
		await _movie()
	get_tree().quit()


func _still() -> void:
	var auto: bool = "--auto" in _flags or _arg["spell"] != ""
	if not auto:
		_parts()
	if "--slot8" in _flags:
		Run.effects.apply_effect({"type": "battle_slot_unlock"}, &"counter:probe")
	if _arg["prep"] != "":
		await _wait(2.0)
		await _shot(str(_arg["prep"]))
	GameAPI.decide({"id": PhaseSystem.ACTION_START_HORDE})
	await _wait(2.5)
	Run.battle.meters["mark"] = 4
	Run.battle.meters["cleanup"] = 3
	if auto:
		await _auto_cast("bolt" if _arg["spell"] == "" else str(_arg["spell"]))
	else:
		Run.battle.trigger.hold("bolt", 1, false)
		Run.battle.trigger.hold("frenzy", 1, false)
	if "--hover" in _flags:
		_target = (get_tree().root.find_child("Stakes", true, false) as Control).get_global_rect().get_center()
		get_viewport().warp_mouse(_target)
	if "--hover8" in _flags:
		var stones := get_tree().root.find_child("SpellStones", true, false) as Control
		_target = stones.get_global_transform() * (stones.call(&"box", 7) as Rect2).get_center()
	if not auto:
		await _wait(3.0)
	await _wait(float(_arg["after"]))
	await _shot(str(_arg["out"]))


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(file)


## Zaklęcie z puli battle_reels.unlock na bębny i ósmy kamień.
func _unlock_spell(id: String) -> void:
	assert((DB.balance.get_value("battle_reels.spells", {}) as Dictionary).has(id), "--spell: nieznane zaklęcie " + id)
	DB.balance.override("battle_reels.unlock.active", [id])
	Run.effects.apply_effect({"type": "battle_slot_unlock"}, &"counter:probe")


func _spell_movie(id: String) -> void:
	_mark("start")
	await _wait(0.8)
	await _click_start()
	await _wait(2.5)
	for i in 2:
		_crowd(5 if i == 0 else 3)
		await _wait(0.5)
		_mark("rzut")
		await _auto_cast(id)
		_mark("zaklecie %s trwa %.1f" % [id, BattleReelSystem.spell_left_s(id)])
		await _wait(float(_arg["spell-s"]))
	_mark("stop")


## `n` twardych stworów rozstawionych na swoich drogach – żeby było na kim oglądać zaklęcie.
func _crowd(n: int) -> void:
	for i in n:
		var v := Run.victims.make_victim([&"medium", &"light", &"heavy"][i % 3], &"plain")
		TrapSystem.set_hp(v, 700.0)
		if Run.chute.land_victim(v):
			v.dist = 160.0 + 130.0 * i


## Prawdziwe pociągnięcie dobija komorę `id`; koniec, gdy kamień świeci po rzucie.
func _auto_cast(id: String) -> void:
	var skin := get_tree().root.find_child("BattleSkin", true, false) as BattleSkin
	Run.battle.meters[id] = skin.charge_of(id).y - 1
	DB.balance.override("battle_reels.symbols", _symbols.map(func(s: Dictionary) -> Dictionary:
		return s.merged({"weight": 0 if int(s["weight"]) == 0 else (60 if s["spell"] == id else 1)}, true)))
	GameAPI.decide({"id": BattleReelSystem.ACTION_PULL})
	while not skin.niche_lit(id):
		await get_tree().process_frame
	await _wait(0.6)


func _movie() -> void:
	_mark("start")
	await _wait(0.8)
	await _click_start()
	await _wait(2.6)
	_mark("automat")
	if "--loot" in _flags:
		await _pulls(TURNS.slice(0, 1))
		await _kills()
		await _pulls(TURNS.slice(1))
	else:
		await _pulls(TURNS)
	_parts()
	_mark("reczny")
	await _pulls(MANUAL)
	_target = REST
	await _wait(1.6)
	_mark("czeka")
	var ids := Run.battle.trigger.ready.keys()
	if not ids.is_empty():
		_target = (get_tree().root.find_child("Skill_" + str(ids[0]), true, false) as Control) \
			.get_global_rect().get_center()
		await _wait(1.0)
		_click()
		_mark("klik")
		await _wait(2.4)
	_target = REST
	_mark("koniec")
	while BattleReelSystem.active():
		GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})
		GameAPI.advance(1)
	await _wait(3.4 if "--loot" in _flags else 1.6)
	_mark("nagroda")
	GameAPI.decide({"id": PhaseReward.ACTION_PICK, "params": {"id": String(Run.phase.reward.choices[0])}})
	await _wait(1.2)
	GameAPI.decide({"id": PhaseSystem.ACTION_STAY})
	_mark("zamkniecie")
	await _wait(4.0)
	_mark("stop %s" % Run.phase.phase)


## Zabójstwa z premią: dymek nad stworem, licznik stoi; Dusze Separatora wchodzą do tej samej puli.
func _kills() -> void:
	Run.battle.bounty.start(DB.balance.get_value("battle_reels.spells.blood_rain.effect_bounty", {}), &"spell:blood_rain")
	_mark("zabojstwa")
	for i in 4:
		var list := Run.chute.waiting().filter(func(v: VictimSystem.VictimInst) -> bool: return v.boss == &"")
		if not list.is_empty():
			Run.traps.hurt(list[0], 1e6, null, &"probe")
			Run.phase.loot.add(&"souls", 4, &"trap:soul_separator")
			_mark("trup %s licznik %d" % [Run.phase.loot.totals(), Run.blood])
		await _wait(1.0)


func _pulls(list: Array[Dictionary]) -> void:
	_target = _lever().get_global_rect().get_center() + Vector2(0, 30)
	await _wait(0.8)
	for w in list:
		DB.balance.override("battle_reels.symbols", _symbols.map(func(s: Dictionary) -> Dictionary:
			return s.merged({"weight": 0 if int(s["weight"]) == 0 else int(w.get(s["id"], 1))}, true)))
		_click()
		_mark("pociagniecie")
		await _wait(PULL_S)
		_mark("komory %s" % [Run.battle.meters])


func _parts() -> void:
	for id: String in TRIGGER.parts():
		Run.effects.apply_effect({"type": "battle_manual_part", "part": id}, StringName("counter:" + id))


func _mark(n: String) -> void:
	print("MARK %s %d" % [n, Engine.get_process_frames()])
