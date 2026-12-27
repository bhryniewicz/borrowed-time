# Sonda walki na piętrze ze stworami bijącymi Maszyny (25.12.2026): stawki kręcenia, życie i naprawa Maszyn, zapłata
# za falę, pasek bossa bez limitu.
# Film (ok. 25 s): godot --path . res://tests/scenes/phase_fight_probe.tscn --write-movie X.avi --fixed-fps 60
#   fala ze stworami bijącymi Maszyny → zapłata → horda → stawka III → przeładowany Piorun → Maszyna pada → przerwa
#   z naprawą. Opcje: [--floor=<n>] (domyślnie 2), [--lang=pl|en], [--rm].
# Kadry: --shot=bounty (Deszcz monet: komora, płytka ×N i „+N” nad zabitym; „ZNAK zabicie <klatka>”)
#   | stakes [--stake=1|2|3] | health | repair [--scrap=<n>] | cast | chamber | pay | boss | report
# --petla: kręci się cała pętla (fala → 2 obite pułapki → zapłata → przerwa → fala → horda → zapłata po hordzie),
#   wypisuje „ZNAK <co> <klatka>”.
#   --petla --alarm: po przerwie zostaje 28 s piętra (czerwony, tykający licznik) i koniec.
# Gra ręczna: --play (piętro z planem sondy, bez scenariusza).
extends "res://tests/scenes/phase_hud_probe.gd"

const FIGHT_PLAN: Array[Dictionary] = [{"kind": "wave", "count": 5, "attack": 5},
	{"kind": "horde", "count": 14, "attack": 3, "boss_attack": 5}, {"kind": "wave", "count": 6, "attack": 2},
	{"kind": "horde", "count": 6}]
const LOOP_PLAN: Array[Dictionary] = [{"kind": "wave", "count": 4}, {"kind": "wave", "count": 4},
	{"kind": "horde", "count": 4}, {"kind": "wave", "count": 4}]  # bez ataku: obite są tylko te z _hurt
const LOOP_BREAK_S := 6
const HP := 100
const FILM_REPAIRS := 3

var _symbols: Array


func _ready() -> void:
	_symbols = DB.balance.get_value("battle_reels.symbols", []).duplicate(true)
	_arg["floor"] = "2"
	_arg["shot"] = ""
	_arg["stake"] = "1"
	_arg["scrap"] = "9"
	super._ready()
	if _arg["shot"] == "" and not "--play" in _flags and not "--petla" in _flags:
		_cursor = ProbeCursor.add_to(self, REST)


func _setup() -> void:
	var loop := "--petla" in _flags
	var film: bool = _arg["shot"] == "" and not "--play" in _flags and not loop
	var main: bool = _arg["shot"] == "boss"
	var plan := FIGHT_PLAN.duplicate(true)
	if not film:  # kadry: słabsze ciosy, żeby stan się nie zmieniał
		for w: Dictionary in plan:
			w["attack"] = 1
			w["boss_attack"] = 1
	DB.floors = DB.floors.merged({"plans": [LOOP_PLAN if loop else plan], "generator": false}, true)
	GameAPI.start_life({"seed": 5, "overrides": {"phase.enabled": true, "phase.descend_offers_max": 0,
		"phase.boss.mini_hp": 40, "phase.boss.main_hp": 12, "phase.floors.base": 2 if main else 3,
		"phase.machine_hp.base": HP, "phase.spawn_every_s": 1}})
	Run.earn(&"blood", 900, &"probe")
	Run.earn(&"scrap", int(_arg["scrap"]) - Run.scrap, &"probe")
	_build_traps()
	for l: Node in get_tree().root.find_children("*", "Label", true, false):
		if l.get_script() != null and str((l.get_script() as Script).resource_path).ends_with("debug_overlay.gd"):
			(l as Label).hide()
	_hud = get_tree().root.find_child("PhaseHud", true, false) as PhaseHud
	if "--play" in _flags:
		return
	if loop:
		_petla()
	elif film:
		_walka()
	else:
		_shot(str(_arg["shot"]))


func _shot(what: String) -> void:
	var wave := {"health": 1, "pay": 1, "boss": 4, "report": 1}
	var ready := PhaseSystem.HORDE_READY if what != "health" and what != "pay" and what != "report" \
		else PhaseSystem.PREP_START
	_skip_to(ready, int(wave.get(what, 2)), int(_arg["depth"]))
	await _calm()
	if what == "repair":
		_hurt([1.0, 0.62, 0.0, 0.2, 0.9])
		return
	await _wait(0.4)
	GameAPI.decide({"id": _hud.action()})
	match what:
		"health":
			await _wait(1.6)
			_hurt([1.0, 0.7, 0.0, 0.3, 0.9])
			while Run.chute.rings.size() < 6:
				Run.chute.rings.append(null)
			for w: StringName in [&"light", &"heavy", &"medium", &"light", &"hardened"]:
				Run.chute.summon(w, 1.0, &"probe")
			Run.chute.shuffle_rings(&"probe")
			for v: VictimSystem.VictimInst in Run.chute.waiting():
				v.summoned = false
				v.attack = 1.0
		"pay":
			await _wait(0.4)
			while Run.is_alive and Run.phase.phase == PhaseSystem.WAVE:
				GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})
				GameAPI.advance(1)
		"report":
			await _wait(0.4)
			_hurt([0.0, 0.0, 0.0, 0.0, 0.0])
		"bounty":
			await _wait(3.2)
			Run.battle._cast("blood_rain", 1)
			for w: StringName in [&"light", &"medium", &"light", &"heavy"]:
				Run.chute.summon(w, 1.0, &"probe")
			await _wait(1.0)
			EventBus.enemy_killed.connect(func(p: Dictionary) -> void:
				if int(p.get("bounty", 0)) > 0:
					_mark("zabicie"))
		"stakes", "cast", "chamber":
			await _wait(3.2)
			GameAPI.decide({"id": BattleReelSystem.ACTION_STAKE, "params": {"level": int(_arg["stake"])}})
			if what == "cast":
				await _spin("bolt")
			elif what == "chamber":
				_hurt([0.5, 0.7, 0.0, 0.3, 0.9])
				await _spin("repair")


func _mark(what: String) -> void:
	print("ZNAK %s %d" % [what, Engine.get_process_frames()])


func _petla() -> void:
	DB.balance.override("phase.break_seconds_min", LOOP_BREAK_S)
	DB.balance.override("phase.break_seconds_max", LOOP_BREAK_S)
	_skip_to(PhaseSystem.PREP_START, 1, int(_arg["depth"]))
	await _calm()
	await _wait(0.4)
	_mark("przygotowanie")
	GameAPI.decide({"id": PhaseSystem.ACTION_START_WAVE})
	await _wait(0.4)
	_mark("start_fali")
	await _wait(2.4)
	_mark("nieobite")
	_hurt([1.0, 0.6, 1.0, 0.3])
	await _wait(0.8)
	_mark("dwie_obite")
	await _end_entry(PhaseSystem.WAVE)
	await _wait(0.6)
	_mark("zaplata")
	await _wait(2.8)
	_mark("przerwa")
	await _phase(PhaseSystem.WAVE)
	await _wait(0.4)
	_mark("po_przerwie")
	if "--alarm" in _flags:
		Run.sand_ticks = DB.balance.s_to_ticks(28.0)
		await _wait(0.2)
		_mark("alarm")
		await _wait(3.0)
		get_tree().quit()
		return
	await _end_entry(PhaseSystem.WAVE)
	await _wait(0.4)
	GameAPI.decide({"id": PhaseSystem.ACTION_START_WAVE})
	GameAPI.decide({"id": PhaseSystem.ACTION_START_HORDE})
	await _wait(0.6)
	_mark("start_hordy")
	await _wait(3.0)
	await _end_entry(PhaseSystem.HORDE)
	await _wait(0.8)
	_mark("zaplata_hordy")
	await _wait(3.0)
	_mark("nagroda")
	await _wait(0.6)
	get_tree().quit()


func _end_entry(phase: StringName) -> void:
	while Run.is_alive and Run.phase.phase == phase:
		GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})
		GameAPI.advance(1)
	await get_tree().process_frame


## Po przeskokach faz: bez sztandaru, zapowiedzi, zaległej zapłaty i promieni przywołania.
func _calm() -> void:
	_hud.sign_view.clear()
	(_hud.find_child("BossIntro", true, false) as BossIntro).clear()
	(get_tree().root.find_child("PaySlip", true, false) as PhasePaySlip).clear()
	Run.phase.health.repair_all()  # przeskok przez pierwsze piętro też bije Maszyny
	await _wait(2.2)


## Życie Maszyn wprost (tylko sonda): części pełnego, 0 – zepsuta.
func _hurt(parts: Array) -> void:
	for i in mini(parts.size(), Run.machines.instances.size()):
		var m: MachineSystem.MachineInst = Run.machines.instances[i]
		m.hp = m.hp_max
		Run.phase.health._hurt(m, m.hp_max * (1.0 - float(parts[i])))


func _spin(id: String) -> void:
	var list: Array = []
	for s: Dictionary in _symbols:
		if float(s["weight"]) > 0.0:
			list.append(s.merged({"weight": 5 if s["id"] == id else 1}, true))
	DB.balance.override("battle_reels.symbols", list)
	_lever().pull()
	await _wait(0.2)


func _walka() -> void:
	_skip_to(PhaseSystem.PREP_START, 1, int(_arg["depth"]))
	await _calm()
	await _wait(0.8)
	GameAPI.decide({"id": PhaseSystem.ACTION_START_WAVE})
	await _wait(3.6)
	while Run.is_alive and Run.phase.phase == PhaseSystem.WAVE:
		GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})
		GameAPI.advance(1)
	await _wait(2.0)
	_hurt([0.9, 0.8, 0.45, 0.85, 0.7])  # film skrócony: środkowa Maszyna padnie w tej hordzie
	GameAPI.decide({"id": PhaseSystem.ACTION_START_HORDE})
	await _wait(2.6)
	_target = _lever().get_global_rect().get_center()
	await _wait(0.7)
	await _spin("mark")
	await _wait(2.0)
	var stakes := get_tree().root.find_child("Stakes", true, false) as Control
	_target = stakes.global_position + BattleStakes.CELL * Vector2(0.5, 0.5) + Vector2(BattleStakes.STEP * 2.0, 0)
	await _wait(0.9)
	_click()
	await _wait(0.8)
	_target = _lever().get_global_rect().get_center()
	await _wait(0.7)
	await _spin("bolt")
	await _wait(3.4)
	while Run.is_alive and Run.machines.instances.all(func(m: MachineSystem.MachineInst) -> bool:
			return not MachineHealth.is_broken(m)):
		await get_tree().process_frame
	_target = REST
	await _wait(1.4)
	while Run.is_alive and Run.phase.mode() == PhaseSystem.MODE_BATTLE:
		GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})
		GameAPI.advance(1)
	while _hud.offer.reward.state != ChoiceFullscreen.St.OPEN:
		await get_tree().process_frame
	_target = _hud.offer.reward.forms()[1].get_global_rect().get_center() + Vector2(0, 250)
	await _wait(0.7)
	_click()
	await _phase(PhaseSystem.BREAK)
	await _wait(1.0)
	var left := FILM_REPAIRS
	for v: Node in get_tree().root.find_children("Repair", "Control", true, false):
		var b := v as Control
		if b.is_visible_in_tree() and left > 0:
			left -= 1
			_target = b.get_global_rect().get_center()
			await _wait(0.8)
			_click()
			await _wait(0.4)
	_target = REST
	await _wait(1.0)
	get_tree().quit()
