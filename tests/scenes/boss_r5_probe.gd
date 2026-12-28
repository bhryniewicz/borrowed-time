# Boss 5 (distiller) w prawdziwej grze: przygotowanie z zapowiedzią, klik PLAY, wejście, marsz, łyki z komór,
# zakrztuszenie, pełna kolba, rozbicie albo leczenie, śmierć. Ustawione na pokaz: plan piętra, boss, pułapki, życie
# bossa, krótsze przerwy (--every), a w walce ładunki komór (--fill, jakby gracz kręcił) i zaklęcie w zapowiedzi
# (--choke); umiejętność, zdarzenia i skutki są z gry.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     res://tests/scenes/boss_r5_probe.tscn --write-movie <avi> --fixed-fps 30 -- [--hp=<n>] [--limit=<s>]
#     [--shots=<kat>] [--fill=<ładunki co łyk, po przecinku; 0 = Dusze>] [--choke=<nr łyku z zaklęciem>] [--every=<s>]
#     [--strike=<s okna, prawdziwe zaklęcie w pełną kolbę; 0 = bez>] [--traps=<n>] [--rm]
extends "res://tests/scenes/nests_probe.gd"

const BOSS := "distiller"
const PLAN: Array[Dictionary] = [{"kind": "horde", "count": 0}]
const TRAP_AT := {5: &"fear_condenser", 1: &"salt_pump", 8: &"fear_condenser", 11: &"salt_pump"}

var _sips := 0
var _fired := 0


func _run() -> void:
	_o.merge({"hp": "3600", "limit": "45", "traps": "4", "fill": "5,6,9", "choke": "2", "every": "3", "first": "4",
		"strike": "2", "bolts": "4", "seed": "11"})
	DB.floors = DB.floors.merged({"plans": [PLAN.duplicate(true)], "generator": false}, true)
	DB.bosses = DB.bosses.filter(func(b: Dictionary) -> bool: return b["pool"] != "random" or b["id"] == BOSS)
	GameAPI.start_life({"seed": int(_o["seed"]), "overrides": {"phase.route.shop_every_floors": 0,
		"phase.route.event.enabled": false, "phase.boss_card.enabled": false, "phase.boss.mini_hp": int(_o["hp"]),
		"phase.boss.random_hp": int(_o["hp"]),
		"phase.boss.main_hp": int(_o["hp"])}})
	_panel = get_tree().root.find_children("*", "SidePanelJ4", true, false)[0]
	_nests = get_tree().root.find_child("Cellar", true, false).get_node(^"Nests")
	Run.earn(&"souls", 60, &"probe")
	for at: int in TRAP_AT.keys().slice(0, int(_o["traps"])):
		Run.machines.build(TRAP_AT[at], true, at)
	GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": Run.schematics.new_ids.duplicate()}})
	for s: StringName in [&"boss_spawned", &"boss_killed", &"boss_ability_announced", &"boss_ability_fired"]:
		EventBus.connect(s, func(p: Dictionary) -> void: _mark("%s %s" % [s, p.get("ability", "")], p))
	EventBus.boss_ability_announced.connect(_on_told)
	EventBus.boss_ability_fired.connect(func(p: Dictionary) -> void:
		if str(p["ability"]) in ["sip", "choke"]:
			_fill.call_deferred())
	await _wait(0.4)
	RenderingServer.render_loop_enabled = true
	_mouse(_at)
	while SceneTransition3D.covering(get_tree()) or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START) \
			or not _panel.play_button().ready_to_press():
		await get_tree().process_frame
	_mark("przygotowanie", {})
	await _wait(4.0)
	await _shot("0_przed_play")
	for i in 2:  # pierwszy PLAY bywa domknięciem przygotowania, drugi wpuszcza hordę
		if Run.phase.phase == PhaseSystem.HORDE:
			break
		await _go((_panel.play_button().get_node(^"Hit") as Control).get_global_rect().get_center())
		await _click()
		await _wait(1.0)
		_mark("play", {"faza": Run.phase.phase})
		while Run.phase.phase != PhaseSystem.HORDE and not _panel.play_button().ready_to_press():
			await get_tree().process_frame
	await _go(Vector2(700, 1040))
	_hand.visible = false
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
	var ab := Run.phase.ability.script_obj  # krótsze przerwy na film; zapowiedź (lead_s) i skutki bez zmian
	ab.cfg = (ab.cfg as Dictionary).merged({"every_s": float(_o["every"])}, true)
	ab.left_s = float(_o["first"])
	_fill()
	var t := 0.0
	var next := 0.5
	while t < float(_o["limit"]) and Run.phase.boss_hp_max > 0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t >= next:
			next += 0.5
			await _shot("walka_%04.1f" % t)


## Ładunki, które zebrałyby bębny: jedna komora najpełniejsza, druga trochę.
func _fill() -> void:
	var plan := str(_o["fill"]).split(",")
	if _sips >= plan.size():
		return
	var list := Run.battle.meters_json()
	var i := [0, 2, 4, 5][_sips % 4] as int
	Run.battle.meters[str(list[i]["id"])] = mini(int(plan[_sips]), int(list[i]["need"]) - 1)
	Run.battle.meters[str(list[i + 1]["id"])] = mini(1, int(plan[_sips]))  # 0 = komory puste, pije Dusze
	_mark("ladunki", {"komora": list[i]["id"], "ile": plan[_sips], "prog": list[i]["need"]})
	_sips += 1


func _on_told(p: Dictionary) -> void:
	var what := str(p["ability"])
	if what == "sip":
		_fired += 1
		if _fired == int(_o["choke"]) and p["args"].has("spell"):
			await _wait(3.2)
			_mark("zaklecie", p["args"])
			Run.battle._cast(str(p["args"]["spell"]), 1)
	elif what == "brew" and float(_o["strike"]) > 0.0:
		await _wait(float(_o["strike"]))
		_mark("cios", {})
		Run.battle._cast("bolt", int(_o["bolts"]))


func _mark(n: String, p: Dictionary) -> void:
	print("ZNAK %d %s %s boss=%s/%s" % [Engine.get_process_frames(), n, JSON.stringify(p).left(220), Run.phase.boss_hp,
		Run.phase.boss_hp_max])
