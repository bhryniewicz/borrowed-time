# Porównanie mgły bossa (1.01.2027): ten sam marsz i postój w sali z mgłą z gry i z poprzednią, z archiwum. Obie liczą się
# naraz, a klatki idą na przemian (parzyste: nowa, nieparzyste: stara), więc z filmu 60 kl./s wychodzą dwa po 30.
# Stara mgła żyje tylko w pamięci sondy. Boss bez starej sekcji (main, mini): oba filmy takie same.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     --write-movie <avi> --fixed-fps 60 res://tests/scenes/boss_mist_probe.tscn
#     -- --boss=<id z data/bosses.json> [--at=560,479] [--walk=3] [--stand=3] [--warm=3]
#   --hall=<png>: zamiast filmu jeden kadr pustej sali z gry (boss schowany), --bg=<png>: tryb lekki, bez całej gry –
#   ta sama figura i mgła (BossFigure) na takim kadrze; kilkanaście razy szybciej.
#   Wypisuje `OKNO <pierwsza klatka> <liczba klatek>` i `STOPY <x> <y> <szer.> <wys.>` (początek, koniec marszu).
extends "res://tests/scenes/boss_view_probe.gd"

const ARCHIVE := "res://art/v3/archiwum_bossy_przed_matem/"
const COMMON := ARCHIVE + "wspolne/fx/mgla_przed_odbiorem_1_01.json"
const OWN := ARCHIVE + "%s/fx/%s.json"  # bossowie pilotażowi: sekcja sprzed całego matu

var _old: BossFigure.MIST
var _fig: BossFigure
var _even := false
var _film_on := false
var _stand := false
var _hold_at := -1.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		_o[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	if not _o.has("bg"):
		super()
		return
	process_priority = 1000
	Save.enabled = false
	Settings.persist = false
	Settings.reduce_motion = false
	_light.call_deferred()


## Tryb lekki: kadr sali i figura prowadzona w prawo tempem bossa z gry.
func _light() -> void:
	_o.merge({"boss": BOSS, "at": "560,479", "walk": "3", "stand": "3", "warm": "4", "speed": "45"})
	var bg := TextureRect.new()
	bg.texture = ImageTexture.create_from_image(Image.load_from_file(str(_o["bg"])))
	add_child(bg)
	_fig = BossFigure.new()
	add_child(_fig)
	var id := str(_o["boss"])
	for b: Dictionary in DB.bosses:
		if b["id"] == id:
			_fig.enter(b.merged({"kind": id if id == "main" else "mini"}))
	_add_old(id)
	RenderingServer.render_loop_enabled = false
	var at := Vector2(float(str(_o["at"]).get_slice(",", 0)), float(str(_o["at"]).get_slice(",", 1)))
	var px := float(_o["speed"])
	at.x -= px * float(_o["warm"])
	var t := -float(_o["warm"])
	while t < float(_o["walk"]) + float(_o["stand"]):
		await get_tree().process_frame
		var dt := get_process_delta_time()
		if t < 0.0 and t + dt >= 0.0:
			RenderingServer.render_loop_enabled = true
			print("OKNO_OD proc=%d" % Engine.get_process_frames())
			_feet()
		t += dt
		var go := px * dt if t <= float(_o["walk"]) else 0.0
		at.x += go
		_fig.walk_to(at, go, 1.0)
	_feet()
	print("OKNO_DO proc=%d nowa=%s" % [Engine.get_process_frames(), _even])
	get_tree().quit()


func _run() -> void:
	process_priority = 1000  # po figurze: obie mgły z tej samej klatki
	_o.merge({"boss": BOSS, "at": "560,479", "walk": "3", "stand": "3", "warm": "3"})
	var id := str(_o["boss"])
	DB.floors = DB.floors.merged({"plans": [PLAN.duplicate(true)], "generator": false}, true)
	DB.bosses = DB.bosses.filter(func(b: Dictionary) -> bool: return b["id"] == id or b["pool"] != "random")
	for b: Dictionary in DB.bosses.duplicate():
		if b["id"] == id and b["pool"] != "random":
			DB.bosses.append(b.merged({"pool": "random"}, true))
	GameAPI.start_life({"seed": 11, "overrides": {"phase.paths.layout": "ring", "phase.route.shop_every_floors": 0,
		"phase.route.event.enabled": false, "phase.boss_card.enabled": false, "phase.boss.mini_hp": 90000,
		"phase.boss.random_hp": 90000, "phase.floor_time_s.min": 600, "phase.floor_time_s.max": 600}})
	GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": Run.schematics.new_ids.duplicate()}})
	GameAPI.decide({"id": "start_wave"})
	while SceneTransition3D.covering(get_tree()) or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START) \
			or not StartButton.of(self).ready_to_press():
		await get_tree().process_frame
	GameAPI.decide({"id": "start_horde"})
	await _until(func() -> bool: return Run.phase.boss_hp_max > 0 and _boss() != null, 15.0)
	_fig = get_tree().get_first_node_in_group(BossFigure.GROUP) as BossFigure
	await _until(func() -> bool: return _fig.on_road, 5.0)
	var v := _boss()
	_home = _dist_of(v.path_id, Vector2(float(str(_o["at"]).get_slice(",", 0)), float(str(_o["at"]).get_slice(",", 1))))
	v.dist = _home
	_add_old(id)
	_hand.visible = false
	await _wait(float(_o["warm"]))
	v.dist = _home
	await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	await _wait(0.2)
	if _o.has("hall"):
		_fig.modulate.a = 0.0
		_fig.process_mode = Node.PROCESS_MODE_DISABLED
		await _wait(0.1)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(str(_o["hall"]))
		get_tree().quit()
		return
	_film_on = true
	_even = false
	var from := Engine.get_frames_drawn()
	print("OKNO_OD %d proc=%d" % [from, Engine.get_process_frames()])
	_feet()
	await _wait(float(_o["walk"]))
	_hold_at = v.dist
	_stand = true
	_feet()
	await _wait(float(_o["stand"]))
	print("OKNO_DO %d proc=%d" % [Engine.get_frames_drawn(), Engine.get_process_frames()])
	get_tree().quit()


func _feet() -> void:
	var at := _fig.global_position
	print("STOPY %d %d %d %d" % [at.x, at.y, _fig._px.x, _fig._px.y])


func _add_old(id: String) -> void:
	var cfg := _section(OWN % [id, id], "mist")
	if cfg.is_empty():
		cfg = _section(COMMON, id)
	print("STARA ", JSON.stringify(cfg))
	if cfg.is_empty() or _fig.mist == null:
		return
	_old = BossFigure.MIST.new()
	_fig.add_child(_old)
	_old.setup(cfg, _fig._px)
	_old.name = "BossMistOld"
	_fig.move_child(_old, _fig.mist.get_index())
	_fig.move_child(_old._layers[1], _fig.mist._layers[1].get_index())


func _section(path: String, key: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	return (JSON.parse_string(FileAccess.get_file_as_string(path)) as Dictionary).get(key, {})


func _process(delta: float) -> void:
	if _stand and _boss() != null:
		_boss().dist = _hold_at
	if _old == null or not is_instance_valid(_fig) or _fig.mist == null:
		return
	_old._want = _fig.mist._want
	_old.step(delta, _fig.position)
	_even = not _even
	for i in 2:
		_old._layers[i].modulate = _fig.mist._layers[i].modulate
		_old._layers[i].visible = not _even
		_fig.mist._layers[i].visible = _even
	if _film_on and Engine.get_process_frames() % 60 == 0:
		print("TAKT proc=%d nowa=%s" % [Engine.get_process_frames(), _even])
