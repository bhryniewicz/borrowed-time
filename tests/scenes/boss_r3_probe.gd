# Boss 3 (overtime) w prawdziwej grze: przygotowanie z zapowiedzią, klik PLAY, wejście, marsz, wahadło, bicie, śmierć.
# Ustawione na pokaz: plan piętra, boss, pułapki, życie bossa i postój (--hold); walka, umiejętność i ciosy są z gry.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     res://tests/scenes/boss_r3_probe.tscn --write-movie <avi> --fixed-fps 30 -- [--hp=<n>]
#     [--limit=<s>] [--shots=<kat>]
#     [--hold=<s walki, prawdziwe ogłuszenie bossa>] [--rm]
extends "res://tests/scenes/nests_probe.gd"

const BOSS := "overtime"
const PLAN: Array[Dictionary] = [{"kind": "horde", "count": 3, "boss": "mini"}]
const TRAP_AT := {5: &"fear_condenser", 1: &"salt_pump", 8: &"fear_condenser", 11: &"salt_pump", 2: &"resonance_cage"}


func _run() -> void:
	_o.merge({"hp": "900", "limit": "40", "hold": "0", "traps": "5"})
	DB.floors = DB.floors.merged({"plans": [PLAN.duplicate(true)], "generator": false}, true)
	DB.bosses = DB.bosses.filter(func(b: Dictionary) -> bool: return b["pool"] != "random" or b["id"] == BOSS)
	GameAPI.start_life({"seed": 11, "overrides": {"phase.route.shop_every_floors": 0,
		"phase.route.event.enabled": false, "phase.boss_card.enabled": false, "phase.boss.mini_hp": int(_o["hp"]),
		"phase.boss.random_hp": int(_o["hp"]),
		"phase.boss.main_hp": int(_o["hp"])}})
	_panel = get_tree().root.find_children("*", "SidePanelJ4", true, false)[0]
	_nests = get_tree().root.find_child("Cellar", true, false).get_node(^"Nests")
	for at: int in TRAP_AT.keys().slice(0, int(_o["traps"])):
		Run.machines.build(TRAP_AT[at], true, at)
	GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": Run.schematics.new_ids.duplicate()}})
	for s: StringName in [&"boss_spawned", &"boss_killed", &"boss_ability_announced", &"boss_ability_fired"]:
		EventBus.connect(s, func(p: Dictionary) -> void: _mark("%s %s" % [s, p.get("ability", "")], p))
	GameAPI.decide({"id": "start_wave"})  # plan bez zwykłej fali: od razu przygotowanie do bossa
	await _wait(0.4)
	RenderingServer.render_loop_enabled = true
	_mouse(_at)
	while SceneTransition3D.covering(get_tree()) or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START) \
			or not _panel.play_button().ready_to_press():
		await get_tree().process_frame
	_mark("przygotowanie", {})
	await _wait(4.0)
	await _shot("0_przed_play")
	await _go((_panel.play_button().get_node(^"Hit") as Control).get_global_rect().get_center())
	await _click()
	_mark("play", {})
	var t := 0.0
	while t < 12.0 and Run.phase.boss_hp_max <= 0:
		await get_tree().process_frame
		t += get_process_delta_time()
	await _fight()
	_mark("koniec", {})
	await _wait(2.6)
	await _shot("9_koniec")
	EventBus.emit(&"quit_requested", {})


func _fight() -> void:
	var t := 0.0
	var next := 1.0
	var hold := float(_o["hold"])
	while t < float(_o["limit"]) and Run.phase.boss_hp_max > 0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if hold > 0.0 and t >= hold:
			hold = 0.0
			_stun()
		if t >= next:
			next += 1.0
			await _shot("walka_%02d" % int(t))


## Prawdziwe ogłuszenie ofiary-bossa na 3 s.
func _stun() -> void:
	var v: Variant = Run.phase.ability.ctx.victim()
	_mark("ogluszenie", {"ma": v != null})
	if v != null:
		v.held_until = Run.life_time_ticks + DB.balance.s_to_ticks(3.0)


func _mark(n: String, p: Dictionary) -> void:
	print("ZNAK %d %s %s boss=%s/%s" % [Engine.get_process_frames(), n, JSON.stringify(p).left(200), Run.phase.boss_hp,
		Run.phase.boss_hp_max])
