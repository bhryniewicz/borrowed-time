# Film kontrolny poprawki dróg (27.12.2026, runda 12): prawdziwa gra i prawdziwa mysz przez trzy piętra. Budowa z kołem
# zasięgu → fala z dwóch stron, stwory wyłączają, spowalniają i kradną czas → przeniesienie → mini-boss → nagroda →
# „Schodzę” → drugi układ → boss główny → trzeci układ. Ustawione na pokaz: plan pięter, liczba wejść, rodzaje stworów
# i zapas życia Maszyn. `ZNAK` = klatka do cięcia filmu, `BLAD` = obraz albo dane się nie zgadzają.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     res://tests/scenes/roads_control_probe.tscn --write-movie <avi> --fixed-fps 24 -- [--boss_s=<s>] [--life=<n>]
extends "res://tests/scenes/roads_full_probe.gd"

const RoomLayout := preload("res://scripts/systems/room_layout.gd")
const FLOORS: Array[Array] = [
	[{"kind": "wave", "count": 10, "attack": 2.0}, {"kind": "horde", "count": 4, "attack": 2.0, "boss_attack": 4.0}],
	[{"kind": "wave", "count": 5, "attack": 40.0},
		{"kind": "horde", "count": 6, "attack": 3.0, "boss": "main", "boss_attack": 12.0}],
	[{"kind": "wave", "count": 6, "attack": 2.0}, {"kind": "horde", "count": 5}]]
const KINDS: Array[String] = ["light", "medium", "timebomb", "heavy", "contrite"]
const EXTRA: Array[StringName] = [&"horn_crusher", &"fear_condenser", &"salt_pump", &"horn_crusher"]
const SETTLE_S := 60.0

var _seen := {}  # skutek → ile razy
var _layouts: Array[String] = []


func _run() -> void:
	_o.merge({"boss_s": "24", "life": "4"})
	DB.floors = DB.floors.merged({"plans": FLOORS.duplicate(true), "generator": false}, true)
	EventBus.machine_disrupted.connect(func(p: Dictionary) -> void: _note(str(p["effect"]), p))
	EventBus.time_stolen.connect(func(p: Dictionary) -> void: _note("steal_time", p))
	EventBus.machine_broken.connect(func(p: Dictionary) -> void: _note("break", p))
	GameAPI.start_life({"seed": int(_o.get("seed", "23")), "overrides": {"phase.paths.first_wave_paths": 2,
		"phase.paths.home_share": 0.5, "phase.route.shop_every_floors": 0, "phase.route.event.enabled": false,
		"phase.boss_card.enabled": false}})
	_panel = get_tree().root.find_children("*", "SidePanelJ4", true, false)[0]
	_nests = get_tree().root.find_child("Cellar", true, false).get_node(^"Nests")
	Run.earn(&"blood", 500, &"probe")
	Run.earn(&"souls", 60, &"probe")
	for id: StringName in [&"salt_pump", &"relic_mill"]:
		Run.schematics.grant(id, &"debug")
	for m in Run.machines.instances.duplicate():
		Run.machines.dismantle(m.id, &"debug")
	Run.machines.build(&"fear_condenser", true, 4)
	GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": Run.schematics.new_ids.duplicate()}})
	await _ready_floor()
	await _first_floor()
	await _down("pietro2")
	await _boss_floor()
	await _down("pietro3")
	await _wait(2.0)
	_mark("koniec")
	print("SKUTKI ", _seen, " UKLADY ", _layouts)
	get_tree().quit()


func _first_floor() -> void:
	_kinds()
	await _wait(1.2)
	await _open_permit(&"salt_pump", "")
	await _go(_nest(4))
	await _wait(0.4)
	await _go(_nest(1))
	await _wait(0.9)
	_mark("wskazanie")
	await _click()
	await _wait(1.0)
	await _open_permit(&"relic_mill", "")
	await _go(_nest(3))
	await _wait(1.2)
	_mark("wsparcie")
	await _click()
	await _wait(1.0)
	_support()
	_toughen()
	await _play()
	_mark("fala")
	await _until(func() -> bool: return Run.phase.phase != PhaseSystem.WAVE, WAVE_MAX_S)
	if Run.phase.phase == PhaseSystem.WAVE:
		_mark("skrot_fali")
		GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})
	_mark("przerwa")
	await _until(func() -> bool: return StartButton.of(self).ready_to_press(), 20.0)
	await _wait(0.6)
	await _move(1, 8)
	_check("po przeniesieniu")
	_mark("przeniesiona")
	await _fight_boss("mini", 9.0)


## Ciężkie niszczą Maszynę, potem przerwa z dostawionymi pułapkami i boss.
func _boss_floor() -> void:
	for s: Dictionary in Run.phase.entry()["spawns"]:
		s["weight"] = "heavy"
	_toughen(1.0 / float(_o["life"]))
	await _wait(2.0)
	await _play()
	_mark("fala2")
	await _until(func() -> bool: return Run.phase.phase != PhaseSystem.WAVE or _seen.has("break"), WAVE_MAX_S)
	await _wait(2.5)
	if Run.phase.phase == PhaseSystem.WAVE:
		GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})
	RenderingServer.render_loop_enabled = false
	for m in Run.machines.instances.duplicate():
		if MachineHealth.is_broken(m):
			Run.machines.dismantle(m.id, &"debug")
	for id in EXTRA:
		Run.machines.build(id, true)
	_toughen()
	await _until(func() -> bool: return StartButton.of(self).ready_to_press(), 20.0)
	RenderingServer.render_loop_enabled = true
	_kinds()
	await _wait(1.2)
	await _fight_boss("glowny", float(_o["boss_s"]))


func _fight_boss(who: String, limit: float) -> void:
	await _play()
	await _until(func() -> bool: return Run.phase.boss_hp_max > 0, 12.0)
	_mark("boss_" + who)
	await _until(func() -> bool: return Run.phase.phase != PhaseSystem.HORDE, limit)
	_check("horda")
	if Run.phase.phase == PhaseSystem.HORDE:
		_mark("skrot_hordy")
		GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})
	_mark("po_bossie_" + who)


## Nagroda i „Co dalej?” prawdziwym klikiem, potem zejście aż do PLAY na nowym piętrze.
func _down(mark: String) -> void:
	var flow := get_tree().root.find_child("PhaseOfferFlow", true, false) as PhaseOfferFlow
	var depth := Run.phase.depth
	var t := 0.0
	while Run.phase.depth == depth and t < SETTLE_S:
		await get_tree().process_frame
		t += get_process_delta_time()
		if flow.reward.state == ChoiceFullscreen.St.OPEN:
			await _wait(1.2)
			await _go(flow.reward.forms()[0].get_global_rect().get_center())
			await _click()
			await _wait(1.0)
		elif flow.screen.state == ChoiceFullscreen.St.OPEN:
			await _wait(1.0)
			_mark("co_dalej")
			await _go(flow.screen.forms()[flow.screen.options().find(&"descend")].get_global_rect().get_center())
			await _click()
			await _wait(1.0)
	if t >= SETTLE_S:
		print("BLAD nie zeszlo: faza=", Run.phase.phase, " nakladka=", GameAPI.overlay())
	await _ready_floor()
	_mark(mark)


func _ready_floor() -> void:
	RenderingServer.render_loop_enabled = true
	await _until(func() -> bool: return not SceneTransition3D.covering(get_tree()) \
		and not Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START) and StartButton.of(self).ready_to_press(), SETTLE_S)
	_mouse(_at)
	var id := str(Run.snapshot()["room"]["layout"])
	if not _layouts.is_empty() and _layouts[-1] == id:
		print("BLAD ten sam uklad co wyzej: ", id)
	_layouts.append(id)
	_check("wejscie")
	await _wait(0.6)


## Gniazda na ekranie i podstawy Maszyn tam, gdzie mówi snapshot; wejścia zapowiedzi należą do sali.
func _check(when: String) -> void:
	var snap := Run.snapshot()
	var cells: Array = snap["floor"]["cells"]
	var room: Dictionary = snap["room"]
	print("STAN %s pietro=%d sala=%s uklad=%s %s zegar=%.0f" % [
		when, Run.phase.depth, room["id"], room["layout"], _slots(),
		Hourglass.sand_s()])
	for c: Dictionary in cells:
		var want := Vector2(c["base_x"], c["base_y"]) * 0.9937 + Vector2(6, -56)
		var off := want - _nest(int(c["index"]))  # środek pola klikania leży nad podstawą
		if absf(off.x) > 3.0 or off.y < 0.0 or off.y > 60.0:
			print("BLAD gniazdo %s: ekran %s, dane %s" % [c["index"], _nest(int(c["index"])), want])
	var ids: Array = (room["paths"] as Array).map(func(p: Dictionary) -> String: return str(p["path_id"]))
	for p: Dictionary in snap["phase"]["incoming"].get("paths", []):
		if not ids.has(str(p["path_id"])):
			print("BLAD wejscie spoza sali: ", p["path_id"])


## Kogo wspierająca obejmuje według logiki, a kto stoi w jej kole.
func _support() -> void:
	for m in Run.machines.instances:
		if not TrapSystem.NEIGHBOR_EFFECTS.has(TrapSystem.def_of(m).effect):
			continue
		var far := TrapSystem.range_of(m)
		var at := RoomLayout.nest_pos(m.cells[0])
		var circle := Run.machines.instances.filter(func(o: MachineSystem.MachineInst) -> bool:
			return o != m and at.distance_to(RoomLayout.nest_pos(o.cells[0])) <= far)
		print("WSPARCIE %s zasieg=%d obejmuje=%s kolo_zgodne=%s" % [m.def_id, far,
			TrapSystem.neighbors(m).map(func(o: MachineSystem.MachineInst) -> StringName: return o.def_id),
			circle == TrapSystem.neighbors(m)])


## Każdy skutek w fali: rodzaje po kolei, wejścia zostają te wylosowane.
func _kinds() -> void:
	var spawns: Array = Run.phase.entry().get("spawns", [])
	for i in spawns.size():
		spawns[i]["weight"] = KINDS[i % KINDS.size()]


func _toughen(mult := float(_o["life"])) -> void:
	for m in Run.machines.instances:
		m.hp_max *= mult
		m.hp = m.hp_max


func _note(id: String, p: Dictionary) -> void:
	_seen[id] = int(_seen.get(id, 0)) + 1
	if _seen[id] <= 3:
		_mark("%s_%d" % [id, _seen[id]])
		print("  ", p)
