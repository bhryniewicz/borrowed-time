# Sonda skutków dojścia stwora do Maszyny i układów gniazd (27.12.2026): prawdziwa Piwnica.
# godot --path . res://tests/scenes/reach_states_probe.tscn --write-movie X.avi --fixed-fps 20 -- --shots=<katalog>
#   [--part=layouts,states,salt] [--rm] [--lang=pl|en]
# layouts: każdy układ w swojej sali, przed falą, ze wskazywaniem gniazda dla Maszyny wspierającej;
# states: fala z ciosami każdego rodzaju (gest, znak na Maszynie, lot czasu do licznika); salt: Solny odrzut.
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const WAVES := preload("res://scripts/systems/wave_paths.gd")
const HUB := preload("res://scripts/ui/nests/_hub.gd")
const TRAPS: Array[StringName] = [&"salt_pump", &"fear_condenser", &"horn_crusher", &"exorcism_bell", &"sacred_light",
	&"penance_clock"]
const ROOMS: Array[String] = ["cellar", "archive", "boiler", "crypt", "chapel", "abyss"]
const KINDS: Array[String] = ["light", "medium", "heavy", "contrite", "hardened", "timebomb"]
const COUNT := 14
const LIMIT_S := 60.0

var _o := {"shots": "", "part": "layouts,states,salt", "lang": "pl"}
var _panel: SidePanelJ4
var _hits := {}  # nazwa zrzutu → ile razy


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		_o[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	Save.enabled = false
	Settings.persist = false
	Settings.reduce_motion = _o.has("rm")
	TranslationServer.set_locale(str(_o["lang"]))
	var main := MAIN.instantiate()
	(main.get_node("Debug") as CanvasLayer).visible = false
	add_child(main)
	_run.call_deferred()


func _run() -> void:
	RenderingServer.render_loop_enabled = false
	for part: String in str(_o["part"]).split(","):
		await call("_part_" + part)
	get_tree().quit()


func _part_layouts() -> void:
	await _start(6, {})
	var nests := get_tree().root.find_child("Cellar", true, false).get_node(^"Nests") as HUB
	var layouts: Array = DB.rooms["layouts"]
	for i in layouts.size():
		_enter(ROOMS[i], str(layouts[i]["id"]))
		await _wait(0.6)
		await _shot("uklad_%d_%s" % [i + 1, layouts[i]["id"]])
		nests.mode.build(&"relic_mill")
		await _wait(0.2)
		nests.mode._point(6)
		await _wait(0.9)
		await _shot("uklad_%d_%s_zasieg" % [i + 1, layouts[i]["id"]])
		nests.mode.cancel()
		await _wait(0.2)


func _part_states() -> void:
	await _start(6, {"phase.traps.abilities": false})
	_enter("cellar", "ring")
	EventBus.machine_disrupted.connect(func(p: Dictionary) -> void: _burst(str(p["effect"]), [3, 7, 12, 24]))
	EventBus.time_stolen.connect(func(_p: Dictionary) -> void: _burst("czas", [3, 7, 10, 13, 16, 21]))
	await _fight(["light", "timebomb", "medium"])
	await _until(func() -> bool: return _hits.get("slow", 0) > 0 and _hits.get("disable", 0) > 0 \
		and _hits.get("czas", 0) > 0)
	await _wait(2.0)
	for i in 40:  # oba stany naraz w kadrze
		await _wait(0.25)
		var ms: Array = Run.snapshot()["machines"]
		if ms.any(func(m: Dictionary) -> bool: return m["disabled_s"] > 1.0) \
				and ms.any(func(m: Dictionary) -> bool: return m["slowed_s"] > 0.0 and m["disabled_s"] <= 0.0):
			await _shot("stany_razem")
			break


func _part_salt() -> void:
	await _start(3, {"phase.traps.abilities": true, "phase.traps.abilities_only": ["salt_pump"]})
	_enter("cellar", "ring")
	EventBus.trap_ability_cast.connect(func(_p: Dictionary) -> void: _burst("sol", [4, 7, 9, 11, 14, 30]))
	await _fight(["medium", "light", "heavy"])
	await _until(func() -> bool: return _hits.get("sol", 0) > 0)
	await _wait(2.0)


## Życie z Maszynami na pierwszych gniazdach; dużo życia, żeby walka trwała.
func _start(machines: int, over: Dictionary) -> void:
	GameAPI.start_life({"seed": 5, "overrides": {"phase.enabled": true, "phase.transitions.start_title": false,
		"phase.boss_card.enabled": false, "phase.route.event.enabled": false}.merged(over)})
	Run.slots_total = 99
	for m in Run.machines.instances.duplicate():
		Run.machines.dismantle(m.id, &"debug")
	for i in machines:
		var m := Run.machines.build(TRAPS[i], true)
		m.hp_max *= 20.0
		m.hp = m.hp_max
	Run.schematics.grant(&"relic_mill", &"debug")
	Run.earn(&"blood", 900, &"probe")
	Run.earn(&"souls", 900, &"probe")
	GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": Run.schematics.new_ids.duplicate()}})
	var hud := get_tree().root.find_child("PhaseHud", true, false) as PhaseHud
	_panel = get_tree().root.find_children("*", "SidePanelJ4", true, false)[0]
	while not hud.visible or SceneTransition3D.covering(get_tree()) \
			or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START) or not _panel.play_button().ready_to_press():
		await get_tree().process_frame
	hud.sign_view.clear()
	RenderingServer.render_loop_enabled = true


## Sala i układ na bieżącym piętrze, świeża zapowiedź wszystkimi wejściami.
func _enter(room: String, layout: String) -> void:
	Run.phase.layout = layout
	for key: String in DB.rooms["by_floor_name"]:
		DB.rooms["by_floor_name"][key] = room
	for t: String in ["floor", "wall"]:
		get_tree().root.find_child(t.capitalize(), true, false).call("set_art", StringName("room_%s_%s" % [t, room]))
	_plan(KINDS)


func _plan(kinds: Array) -> void:
	var e := Run.phase.entry()
	e["count"] = COUNT
	for k in ["spawns", "paths", "boss_path"]:
		e.erase(k)
	WAVES.ensure(e, "main", false)
	for i in COUNT:
		e["spawns"][i] = {"weight": kinds[i % kinds.size()], "path_id": e["paths"][(i + i / 3) % 3]}


func _fight(kinds: Array) -> void:
	_plan(kinds)
	await _wait(0.4)
	if not bool(GameAPI.decide({"id": PhaseSystem.ACTION_START_WAVE}).get("ok", false)):
		push_error("sonda: fala nie ruszyła")


func _process(_delta: float) -> void:
	if Run.is_alive and Run.phase.is_fighting():
		for v: VictimSystem.VictimInst in Run.chute.waiting():
			if not v.has_meta(&"probe"):
				v.set_meta(&"probe", true)
				TrapSystem.set_hp(v, v.hp_max * 40.0)
				v.attack = maxf(v.attack, 1.0)


## Zrzuty `n` klatek po pierwszym zdarzeniu.
func _burst(id: String, frames: Array) -> void:
	_hits[id] = int(_hits.get(id, 0)) + 1
	if _hits[id] > 1:
		return
	var at := 0
	for f: int in frames:
		while at < f:
			await get_tree().process_frame
			at += 1
		await _shot("%s_%02d" % [id, f])


func _until(done: Callable) -> void:
	var t := 0.0
	while t < LIMIT_S and not done.call():
		await get_tree().process_frame
		t += get_process_delta_time()
	if t >= LIMIT_S:
		push_error("sonda: nic się nie stało (%s)" % _hits)


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_o["shots"], n])


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
