# Czytelność walki z dowolnym losowym bossem (28.12.2026): zrzuty tabliczki przed PLAY, zapowiedzi umiejętności z bossem
# przytrzymanym w wybranym miejscu drogi i śmierci ze stemplem. Miejsce bossa i jego życie ustawia sonda, reszta z gry.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     --fixed-fps 30 res://tests/scenes/boss_view_probe.tscn -- --shots=<kat> --boss=<id z data/bosses.json>
#     [--layout=ring|eight|…] [--at=703,479;960,479] [--n=3] [--hp_pct=0.74] [--die] [--prep] [--seed=11]
#     [--end] [--cast=bolt,frenzy,overtime] [--deal=<id umowy>]
#   --end: zabicie kończy całe zlecenie (śmierć, stempel, raport); --cast: zaklęcia automatu tuż przed zapowiedzią.
#   --at: miejsca (px świata) po kolei dla kolejnych zapowiedzi, --n: ile zapowiedzi, --prep: tylko tabliczka.
extends "res://tests/scenes/boss_r1_probe.gd"

const LAYOUT := preload("res://scripts/systems/room_layout.gd")
const HOLD_PX := 24.0  # boss drepcze w miejscu, bo stojący zmienia działanie niektórych umiejętności
const LIMIT_S := 60.0

var _home := -1.0
var _spots: Array = []


func _run() -> void:
	_o.merge({"boss": BOSS, "layout": "ring", "at": "703,479;960,479;447,479", "n": "3", "hp_pct": "0.74", "seed": "11"})
	for p in str(_o["at"]).split(";"):
		_spots.append(Vector2(float(p.get_slice(",", 0)), float(p.get_slice(",", 1))))
	DB.floors = DB.floors.merged({"plans": [PLAN.duplicate(true)], "generator": false}, true)
	DB.bosses = DB.bosses.filter(func(b: Dictionary) -> bool: return b["pool"] != "random" or b["id"] == _o["boss"])
	for b: Dictionary in DB.bosses.duplicate():
		if b["id"] == _o["boss"] and b["pool"] != "random":  # main i mini też na końcu pierwszego piętra
			DB.bosses.append(b.merged({"pool": "random"}, true))
	GameAPI.start_life({"seed": int(_o["seed"]), "overrides": {"phase.paths.layout": str(_o["layout"]),
		"phase.route.shop_every_floors": 0, "phase.route.event.enabled": false, "phase.boss_card.enabled": false,
		"phase.boss.mini_hp": 90000,
		"phase.boss.random_hp": 90000, "phase.floor_time_s.min": 600, "phase.floor_time_s.max": 600}})
	_panel = get_tree().root.find_children("*", "SidePanelJ4", true, false)[0]
	_nests = get_tree().root.find_child("Cellar", true, false).get_node(^"Nests")
	for at: int in TRAP_AT:
		Run.machines.build(TRAP_AT[at], true, at)
	Run.earn(&"souls", 30, &"probe")
	GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": Run.schematics.new_ids.duplicate()}})
	GameAPI.decide({"id": "start_wave"})
	await _wait(0.4)
	_mouse(Vector2(1240, 1000))
	while SceneTransition3D.covering(get_tree()) or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START) \
			or not _panel.play_button().ready_to_press():
		await get_tree().process_frame
	await _wait(2.0)
	await _snap("przed_play")
	var sheet := get_tree().root.find_child("BossPreview", true, false) as Control
	if sheet != null and sheet.visible:
		await _go(sheet.get_global_rect().get_center())
		await _wait(0.4)
		await _snap("przed_play_rozwinieta")
	if _o.has("prep"):
		get_tree().quit()
		return
	GameAPI.decide({"id": "start_horde"})
	await _until(func() -> bool: return Run.phase.boss_hp_max > 0, 12.0)
	get_tree().process_frame.connect(_hold)
	await _until(func() -> bool: return _boss() != null, 5.0)
	await _fight()
	if _o.has("end"):
		EventBus.boss_killed.connect(func(_p: Dictionary) -> void: GameAPI.end_life(&"level_closed"))
	if _o.has("die") or _o.has("end"):
		await _die()
	get_tree().quit()


func _boss() -> VictimSystem.VictimInst:
	for v: VictimSystem.VictimInst in Run.chute.waiting():
		if v.boss != &"":
			return v
	return null


func _hold() -> void:
	var v := _boss()
	if v == null or _spots.is_empty():
		return
	if _home < 0.0 or v.dist > _home + HOLD_PX or v.dist < _home:
		_home = _dist_of(v.path_id, _spots[0])
		v.dist = _home


## Droga od wejścia do punktu obchodu najbliższego `at`.
func _dist_of(path_id: StringName, at: Vector2) -> float:
	var best := LAYOUT.entry_len(path_id)
	var near := INF
	for i in int(LAYOUT.loop_len() / 4.0):
		var d := LAYOUT.entry_len(path_id) + i * 4.0
		var far := LAYOUT.point_at(path_id, d).distance_to(at)
		if far < near:
			near = far
			best = d
	return best


func _fight() -> void:
	await _wait(2.0)
	for id in str(_o.get("deal", "")).split(",", false):  # znak firmy w HUD
		var firm := str(Run.side_deals.offer_def(id)["firm"])
		Run.side_deals.signed.append({"id": id, "firm": firm, "risk_pct": 10, "annullable": false, "depth": 1})
	var top := float(Run.phase.boss_hp_max)
	_boss().hp = roundf(top * float(_o["hp_pct"]))
	Run.phase.boss_hp = int(_boss().hp)
	Run.phase.ability.on_hurt()
	await _wait(0.6)
	await _snap("po_ciosie")
	for i in int(_o["n"]):
		var t := 0.0
		while t < LIMIT_S and _told().is_empty():
			await get_tree().process_frame
			t += get_process_delta_time()
		for id in str(_o.get("cast", "")).split(",", false):
			Run.battle._cast(id, 1)
		await _wait(1.2)
		var name_of := str(_told().get("ability", "brak"))
		await _snap("walka_%d_%s" % [i + 1, name_of])
		t = 0.0
		while t < 8.0 and not _told().is_empty():
			await get_tree().process_frame
			t += get_process_delta_time()
		if _spots.size() > 1:
			_spots.push_back(_spots.pop_front())
			_home = -1.0


func _told() -> Dictionary:
	return (Run.phase.ability.to_json() as Dictionary).get("announced", {})


func _die() -> void:
	_boss().hp = 1.0
	await _until(func() -> bool: return Run.phase.boss_hp_max == 0 or not Run.is_alive, 20.0)
	for i in int(_o.get("dead_shots", "8")):
		await _snap("smierc_%02d" % i)
		await _wait(0.33)


## Poza zrzutami nie rysuje: programowy OpenGL jest wolny.
func _snap(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 2:
		await get_tree().process_frame
	await _shot("%s_%s_%s" % [_o["boss"], _o["layout"], n])
	RenderingServer.render_loop_enabled = false
