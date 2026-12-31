# Sonda HUD-u faz (PhaseHud) w prawdziwej grze: włącza `phase.enabled` nadpisaniem i dochodzi do wskazanej fazy.
# Gra ręczna: godot --path . res://tests/scenes/phase_hud_probe.tscn   (zwykłe piętro od przygotowania)
# Opcje: [--phase=prep_start|wave|break|horde_ready|horde|reward|offer] [--wave=<n>] – od której fali planu szukać fazy;
#   [--depth=<n>] albo [--floor=<n>] – piętro; [--machines=<n>] [--perks=<n>] [--lang=pl|en] [--rm]
#   [--hover] – kursor na pasku fal
#   [--real] – plan i życie bossa z danych; bez tego krótkie fale (szybkie zrzuty) i boss na 5 trafień
#   [--spin] – w hordzie od razu kręci automatem bitewnym (wagi podkręcone, żeby trafiła się linia)
#   [--cast=mark,frenzy] – w hordzie rzuca same zaklęcia (trwające); [--limit=<s>] – limit zegara w ostatniej hordzie
#   [--horda] – film: horda z kilkoma kręceniami, każde z linią innego zaklęcia (HORDA_SPELLS)
#   [--boss=mini|main] – sama walka z bossem kończącym piętro (mini) albo zlecenie (main): zapowiedź → walka → stempel;
#     [--boss-clock=limit|keep] – osobny czas na bossa (domyślnie) albo walka z tym, co zostało na zegarze;
#     [--boss-hp=<n>] [--lose] – życie bossa; za mało czasu → raport; [--watch=1] – próba zegarka-tarczy (BossWatch);
#     [--quit=<s>] – koniec po s od wejścia bossa
#   [--victims=contrite,light,…] – po wejściu w fazę dostawia pod pierścienie te typy stworów
#   [--variant=old|a|b] – prawy panel w walce (`ui.battle_panel.variant`)
#   [--film] – start fali → przerwa → horda z kręceniem → perk → „Co dalej?” → zejście
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const TRAPS: Array[StringName] = [&"horn_crusher", &"fear_condenser", &"salt_pump", &"sacred_light", &"exorcism_bell",
	&"penance_clock"]
const PLAN: Array[Dictionary] = [{"kind": "wave", "count": 4}, {"kind": "wave", "count": 4},
	{"kind": "wave", "count": 3}, {"kind": "horde", "count": 4}, {"kind": "wave", "count": 4},
	{"kind": "wave", "count": 4}, {"kind": "horde", "count": 5}]
const FILM_PLAN: Array[Dictionary] = [{"kind": "wave", "count": 1}, {"kind": "wave", "count": 1},
	{"kind": "horde", "count": 1}, {"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}]
## Wagi do pokazu (bez --real): linia trafia się szybko.
const SYMBOLS: Array[Dictionary] = [{"id": "bolt", "weight": 14, "spell": "bolt"},
	{"id": "mark", "weight": 1, "spell": "mark"}, {"id": "frenzy", "weight": 1, "spell": "frenzy"},
	{"id": "blood_rain", "weight": 4, "spell": "blood_rain"}, {"id": "overtime", "weight": 1, "spell": "overtime"}]
const HORDA_SPELLS: Array[String] = ["bolt", "mark", "frenzy", "bolt"]
const BOSS_PLAN: Array[Dictionary] = [{"kind": "wave", "count": 1}, {"kind": "horde", "count": 4}]
const BOSS_LIMIT_S := 120.0  # wersja `limit` (tylko boss główny; mini walczy na zegarze piętra)
const LOSE_S := 5.0
const MAX_TICKS := 60000
const REST := Vector2(1180, 700)
const CURSOR_K := 7.0

var _arg := {"phase": "prep_start", "wave": "1", "depth": "1", "machines": "4", "perks": "0", "lang": "pl", "cast": "",
	"limit": "0", "boss": "", "boss-clock": "limit", "boss-hp": "6", "watch": "0", "quit": "0", "victims": "",
	"variant": ""}
var _flags: Array[String] = []
var _hud: PhaseHud
var _cursor: ProbeCursor
var _target := REST


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			_arg[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
		else:
			_flags.append(a)
	if _arg.has("floor"):
		_arg["depth"] = _arg["floor"]
	Save.enabled = false
	Settings.persist = false
	Settings.reduce_motion = "--rm" in _flags
	TranslationServer.set_locale(str(_arg["lang"]))
	add_child(MAIN.instantiate())
	if "--film" in _flags or "--horda" in _flags:
		_cursor = ProbeCursor.add_to(self, REST)
	_setup.call_deferred()


func _setup() -> void:
	var over := {"phase.enabled": true, "phase.transitions.start_title": false}
	if _arg["variant"] != "":
		over["ui.battle_panel.variant"] = _arg["variant"]
	var film := "--film" in _flags
	if not "--real" in _flags:
		DB.floors = DB.floors.merged({"plans": [FILM_PLAN if film else PLAN], "generator": false}, true)
		over["phase.boss.mini_hp"] = 7 if film else 5
		over["phase.boss.random_hp"] = 7 if film else 5
		over["battle_reels.symbols"] = SYMBOLS
	if float(_arg["limit"]) > 0.0:
		over["phase.boss.limit_s.main"] = float(_arg["limit"])
	if "--horda" in _flags:
		over["phase.boss.mini_hp"] = 12
		over["phase.boss.random_hp"] = 12
		over["battle_reels.charge_every_s"] = 3
	if _arg["boss"] != "":
		_boss_setup(over)
	GameAPI.start_life({"seed": 5, "overrides": over})
	Run.earn(&"blood", 4000, &"probe")
	Run.earn(&"souls", 4000, &"probe")
	_build_traps()
	for l: Node in get_tree().root.find_children("*", "Label", true, false):
		if l.get_script() != null and str((l.get_script() as Script).resource_path).ends_with("debug_overlay.gd"):
			(l as Label).hide()
	_hud = get_tree().root.find_child("PhaseHud", true, false) as PhaseHud
	for id: StringName in PhaseReward.candidates().slice(0, int(_arg["perks"])):
		Run.perks.append(id)
	if _arg["watch"] == "1":
		BossWatch.attach(_hud)
	if _arg["boss"] != "":
		_boss()
	elif film:
		_film()
	elif "--horda" in _flags:
		_horda()
	else:
		_skip_to(StringName(str(_arg["phase"])), int(_arg["wave"]), int(_arg["depth"]))
		await _show_victims()
		if float(_arg["limit"]) > 0.0 and Run.phase.phase == PhaseSystem.HORDE_READY:  # start na oczach: +N Krwi
			_hud.sign_view.clear()
			while not _hud.visible:
				await get_tree().process_frame
			await _wait(0.6)
			_hud.start()
		if "--spin" in _flags:
			while not _hud.visible:  # sztandar piętra
				await get_tree().process_frame
			await _wait(0.6)
			_lever().pull()
		for id: String in str(_arg["cast"]).split(",", false):
			Run.battle._cast(id, 1)
		if "--hover" in _flags:
			_target = _hud.plaque.get_global_rect().get_center()


## Tylko pułapki sondy (bez startowej), w kolejności TRAPS.
func _build_traps() -> void:
	Run.slots_total = 99
	for m in Run.machines.instances.duplicate():
		Run.machines.dismantle(m.id, &"debug")
	for i in int(_arg["machines"]):
		if Run.machines.build(TRAPS[i % TRAPS.size()], true) == null:
			push_warning("phase_hud_probe: nie zbudowano %s" % TRAPS[i % TRAPS.size()])


func _show_victims() -> void:
	var list := str(_arg["victims"]).split(",", false)
	if list.is_empty():
		return
	while Run.chute.rings.size() < list.size():
		Run.chute.rings.append(null)
	for i in 2:  # pierwsze stwory zajmują wolne Maszyny, drugi komplet zostaje pod pierścieniami
		for w: String in list:
			Run.chute.summon(StringName(w), 1.0, &"probe")
		Run.chute.shuffle_rings(&"probe")
		for v: VictimSystem.VictimInst in Run.chute.waiting():
			v.summoned = false  # zwykła ramka wyceny
		await _wait(1.0)


func _boss_setup(over: Dictionary) -> void:
	var main := str(_arg["boss"]) == "main"
	DB.floors = DB.floors.merged({"plans": [BOSS_PLAN], "generator": false}, true)
	over["phase.floors.base"] = 1 if main else 2
	var lose := "--lose" in _flags
	for k: String in ["phase.boss.mini_hp", "phase.boss.random_hp", "phase.boss.main_hp"]:
		over[k] = 99 if lose else int(_arg["boss-hp"])
	var s := 0.0
	if _arg["boss-clock"] == "limit":
		s = LOSE_S if lose else BOSS_LIMIT_S
	over["phase.boss.limit_s.main"] = s
	if lose:
		over["phase.boss.limit_max_s"] = s


func _boss() -> void:
	_skip_to(PhaseSystem.HORDE_READY, 2, 1)
	while not _hud.visible:
		await get_tree().process_frame
	await _wait(0.6)
	GameAPI.decide({"id": PhaseSystem.ACTION_START_HORDE})
	if float(_arg["quit"]) > 0.0:
		await _wait(float(_arg["quit"]))
		get_tree().quit()


## Przeskakuje fazy akcją debug (fale puste) aż do wskazanej; `wave` – numer wpisu planu, od którego się liczy.
func _skip_to(phase: StringName, wave: int, depth: int) -> void:
	for i in MAX_TICKS:
		var p := Run.phase
		if p.phase == phase and p.wave_idx + 1 >= wave and p.depth >= depth:
			return
		match p.phase:
			PhaseSystem.REWARD:
				GameAPI.decide({"id": PhaseReward.ACTION_PICK, "params": {"id": String(p.reward.choices[0])}})
			PhaseSystem.OFFER:
				var stay := not p.is_last_entry() and p.depth >= depth
				GameAPI.decide({"id": PhaseSystem.ACTION_STAY if stay else PhaseSystem.ACTION_DESCEND})
			PhaseSystem.EVENT:
				GameAPI.decide({"id": "side_deal_decline"})
			PhaseSystem.ENCOUNTER:
				GameAPI.decide({"id": "leave_encounter"})
			PhaseSystem.CHOICE:
				GameAPI.decide({"id": "choice_pick", "params": {"index": 0}})
			PhaseSystem.SHOP:
				GameAPI.decide({"id": PhaseSystem.ACTION_LEAVE_SHOP})
			_:
				GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})
		GameAPI.advance(1)
	push_warning("phase_hud_probe: nie doszło do fazy %s" % phase)


func _film() -> void:
	await _wait(3.9)
	await _click_start()  # przygotowanie → fala 1
	await _phase(PhaseSystem.BREAK)
	await _wait(1.2)
	await _click_start()
	await _phase(PhaseSystem.HORDE_READY)
	await _wait(1.4)
	await _click_start()
	_target = _lever().get_global_rect().get_center()
	await _wait(1.2)
	for i in 2:
		_click()
		await _wait(3.6)
	_target = REST
	await _phase(PhaseSystem.REWARD)
	await _wait(0.9)
	_target = _hud.offer.reward.forms()[1].get_global_rect().get_center() + Vector2(0, 250)
	await _wait(0.7)
	_click()
	await _phase(PhaseSystem.OFFER)
	await _wait(1.0)
	_target = _hud.offer.screen.forms()[1].get_global_rect().get_center() + Vector2(0, 250)
	await _wait(0.9)
	_click()
	await _wait(5.0)
	get_tree().quit()


func _horda() -> void:
	_skip_to(PhaseSystem.HORDE_READY, 4, 1)
	_hud.sign_view.clear()  # film zaczyna się od paska fal
	while not _hud.visible:
		await get_tree().process_frame
	await _wait(0.6)
	await _click_start()
	_target = _lever().get_global_rect().get_center()
	await _wait(1.6)
	for id in HORDA_SPELLS:
		var list: Array = []
		for s: Dictionary in SYMBOLS:
			list.append(s.merged({"weight": 12 if s["id"] == id else 2}, true))
		DB.balance.override("battle_reels.symbols", list)
		_click()
		await _wait(3.2)
	get_tree().quit()


func _lever() -> ReelLever:
	return get_tree().root.find_child("Lever", true, false) as ReelLever


func _click_start() -> void:
	_target = _hud.plaque.get_global_rect().get_center()
	await _wait(0.8)
	_click()
	await _wait(0.4)
	_target = REST


func _phase(phase: StringName) -> void:
	while Run.is_alive and Run.phase.phase != phase:
		await get_tree().process_frame


func _click() -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = _cursor.at()
		e.global_position = e.position
		e.pressed = down
		Input.parse_input_event(e)


func _process(delta: float) -> void:
	if _cursor == null and not "--hover" in _flags:
		return
	var m := InputEventMouseMotion.new()
	m.position = _cursor.toward(_target, CURSOR_K, delta) if _cursor != null else _target
	m.global_position = m.position
	Input.parse_input_event(m)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
