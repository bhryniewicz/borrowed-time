# Boss 7 (triple_seven) w prawdziwej grze: przygotowanie z zapowiedzią, klik PLAY, wejście, marsz, kręcenia, śmierć.
# Ustawione na pokaz: plan piętra, boss, pułapki, życie bossa, Dusze i kolejność wyników (--results); skutki są z gry.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     res://tests/scenes/boss_r7_probe.tscn --write-movie <avi> --fixed-fps 30 -- [--hp=<n>] [--limit=<s>]
#     [--results=hammer,coins,...] [--raise=<nr kręcenia, które gracz przebija; 0 = żadne>] [--shots=<kat>]
#     [--every=<s między zrzutami>] [--rm]
extends "res://tests/scenes/nests_probe.gd"

const BOSS := "triple_seven"
const PLAN: Array[Dictionary] = [{"kind": "horde", "count": 3, "boss": "mini"}]
const TRAP_AT := {4: &"fear_condenser", 1: &"salt_pump", 8: &"exorcism_bell", 7: &"salt_pump"}
const PULL_AFTER_S := 1.6

var _spins := 0


## Kolejność wyników na pokaz zamiast losu.
class Order:
	extends RefCounted
	var left: Array = []

	func pick_weighted(list: Array, _w: Array) -> Variant:
		return left.pop_front() if not left.is_empty() else list[0]


func _run() -> void:
	_o.merge({"hp": "1500", "limit": "75", "results": "hammer,coins,hammer,jackpot", "raise": "3", "every": "2",
		"souls": "60", "coins": "190"})
	DB.floors = DB.floors.merged({"plans": [PLAN.duplicate(true)], "generator": false}, true)
	DB.bosses = DB.bosses.filter(func(b: Dictionary) -> bool: return b["pool"] != "random" or b["id"] == BOSS)
	GameAPI.start_life({"seed": 11, "overrides": {"phase.paths.layout": "ring", "phase.route.shop_every_floors": 0,
		"phase.route.event.enabled": false, "phase.boss_card.enabled": false, "phase.boss.mini_hp": int(_o["hp"]),
		"phase.boss.random_hp": int(_o["hp"])}})
	_panel = get_tree().root.find_children("*", "SidePanelJ4", true, false)[0]
	_nests = get_tree().root.find_child("Cellar", true, false).get_node(^"Nests")
	for at: int in TRAP_AT:
		Run.machines.build(TRAP_AT[at], true, at)
	Run.earn(&"blood", int(_o["coins"]), &"probe")
	Run.earn(&"souls", int(_o["souls"]), &"probe")
	GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": Run.schematics.new_ids.duplicate()}})
	for s: StringName in [&"boss_spawned", &"boss_killed", &"boss_ability_fired"]:
		EventBus.connect(s, func(p: Dictionary) -> void: _mark("%s %s" % [s, p.get("ability", "")], p))
	EventBus.boss_ability_fired.connect(_on_fired)
	GameAPI.decide({"id": "start_wave"})  # plan bez zwykłej fali: od razu przygotowanie do bossa
	await _wait(0.4)
	RenderingServer.render_loop_enabled = true
	_mouse(_at)
	while SceneTransition3D.covering(get_tree()) or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START) \
			or not _panel.play_button().ready_to_press():
		await get_tree().process_frame
	_mark("przygotowanie", {})
	await _wait(6.5)
	await _shot("0_przed_play")
	await _go((_panel.play_button().get_node(^"Hit") as Control).get_global_rect().get_center())
	await _click()
	_mark("play", {})
	await _wait(0.3)
	if Run.phase.phase == PhaseSystem.HORDE_READY:  # bez okna (--headless) mysz nie trafia w przycisk
		print("PLAY: klik nie zadziałał, start akcją")
		GameAPI.decide({"id": "start_horde"})
	var order := Order.new()
	order.left = Array((_o["results"] as String).split(","))
	Run.phase.ability.script_obj.ctx["rng"] = order
	var t := 0.0
	while t < 12.0 and Run.phase.boss_hp_max <= 0:
		await get_tree().process_frame
		t += get_process_delta_time()
	t = 0.0
	var next := 1.0
	while t < float(_o["limit"]) and Run.phase.boss_hp_max > 0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t >= next:
			next += float(_o["every"])
			await _shot("walka_%04.1f" % t)
	_mark("koniec", {})
	await _wait(2.4)
	await _shot("9_koniec")
	EventBus.emit(&"quit_requested", {})


## Gracz przebija: prawdziwe kręcenia automatem bojowym, aż wynik przepadnie.
func _on_fired(p: Dictionary) -> void:
	if str(p.get("ability", "")) != "spin":
		return
	_spins += 1
	if _spins != int(_o["raise"]):
		return
	await _wait(PULL_AFTER_S)
	while bool(Run.phase.ability.script_obj.snapshot()["raise"]["can"]):
		var got := GameAPI.decide({"id": "battle_pull"})
		_mark("kreci gracz", {"ok": got.get("ok", got), "dusze": Run.souls})
		await _wait(1.3)


func _mark(n: String, p: Dictionary) -> void:
	print("ZNAK %d %s %s boss=%s/%s" % [Engine.get_process_frames(), n, JSON.stringify(p).left(170), Run.phase.boss_hp,
		Run.phase.boss_hp_max])
