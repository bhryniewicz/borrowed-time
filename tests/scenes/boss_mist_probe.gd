# Porównanie dymu bossów (2.01.2027): ten sam marsz (3 s) i postój (3 s), lewa połowa okna – poprzednia mgła
# z art/v3/archiwum_mgla_bossow/, prawa – dym z gry. Figury to BossFigure z gry; tłem jest kadr sali zrobiony raz
# w prawdziwej grze. Poprzednia mgła żyje tylko w pamięci sondy; boss bez niej (lucifer, most_wanted) ma lewą pustą.
#   1. kadr pustej sali:  xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3
#      --audio-driver Dummy --path . --fixed-fps 10 res://tests/scenes/boss_mist_probe.tscn -- --hall=<png>
#   2. klatki: jak wyżej, -- --bg=<png z 1.> --out=<kat> [--boss=<id,id>] [--limit=<s>] [--every=<n>]
#      [--solo] (sama prawa strona, szybciej)
#      Zapis <kat>/<boss>_<nnn>.jpg, 30 kl./s; gotowe klatki pomija, więc po `limit` sekundach można wznowić.
extends "res://tests/scenes/boss_r1_probe.gd"

const ARCHIVE := "res://art/v3/archiwum_mgla_bossow/"
const ALL := "bell_bailiff,boiler_warden,distiller,overtime,the_clog,triple_seven,turned_back,iron_stoker," \
	+ "angel_sulphur,angel_nimbus,main,mini,lucifer,most_wanted"
const FPS := 30
const WALK_S := 3.0
const ALL_S := 6.0
const WARM_S := 4.0
const SPEED := 45.0  # jak phase.paths.boss_speed_px_s
const HALF := Vector2(960, 1080)
const CUT_X := 220.0  # lewa krawędź wycinka sali
const FEET := Vector2(632, 590)  # stopy na początku filmu, układ sali

var _figs: Array[BossFigure] = []
var _old: Control  # poprzednia mgła na lewej figurze
var _step_n := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		_o[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	if _o.has("hall"):
		super()
		return
	Save.enabled = false
	Settings.persist = false
	Settings.reduce_motion = false
	_frames.call_deferred()


func _frames() -> void:
	_o.merge({"boss": ALL, "limit": "270", "every": "1"})
	var hall := ImageTexture.create_from_image(Image.load_from_file(str(_o["bg"])))
	var from := Time.get_ticks_msec()
	for id in str(_o["boss"]).split(","):
		var halves: Array[Control] = []
		for i in int(ALL_S * FPS):
			var path := "%s/%s_%03d.jpg" % [_o["out"], id, i]
			if i % int(_o["every"]) != 0 or FileAccess.file_exists(path):
				continue
			if Time.get_ticks_msec() - from > float(_o["limit"]) * 1000.0:
				print("CZAS ", path)
				get_tree().quit()
				return
			if halves.is_empty():
				for side in [1] if _o.has("solo") else [0, 1]:
					halves.append(_half(hall, side, id))
			_advance(i + int(WARM_S * FPS))
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(path, 0.95)
			await get_tree().process_frame
		for h in halves:
			h.free()
		_figs.clear()
		_old = null
		_step_n = 0
	print("KONIEC")
	get_tree().quit()


## Połowa okna z wycinkiem sali; `side` 0 – poprzednia mgła, 1 – z gry.
func _half(hall: Texture2D, side: int, id: String) -> Control:
	var clip := Control.new()
	clip.clip_contents = true
	clip.position.x = HALF.x * side
	clip.size = HALF
	add_child(clip)
	var bg := TextureRect.new()
	bg.texture = hall
	bg.position.x = -CUT_X
	clip.add_child(bg)
	var fig := BossFigure.new()
	clip.add_child(fig)
	fig.set_process(false)
	for b: Dictionary in DB.bosses:
		if b["id"] == id:
			fig.enter(b.merged({"kind": id if id == "main" else "mini"}))
	print("%s px=%s" % [id, fig._px])
	if side == 0:
		if fig.mist != null:
			fig.mist.free()
			fig.mist = null
		_old = _old_mist(id, fig)
	_figs.append(fig)
	return clip


## Stan dokładnie w kroku `to` (1/30 s), niezależnie od tego, ile trwało rysowanie.
func _advance(to: int) -> void:
	while _step_n < to:
		_step_n += 1
		var t := float(_step_n) / FPS - WARM_S
		var px := SPEED / FPS if t <= WALK_S else 0.0
		for f in _figs:
			f.walk_to(FEET + Vector2(SPEED * minf(t, WALK_S) - CUT_X, 0), px, 1.0)
			f._process(1.0 / FPS)
		if _old != null:
			_old.call("step", 1.0 / FPS, _figs[0].position)


func _old_mist(id: String, fig: BossFigure) -> Control:
	var path := ARCHIVE + "boss_fx/%s.json" % id
	if not FileAccess.file_exists(path):
		return null
	var code := GDScript.new()
	code.source_code = FileAccess.get_file_as_string(ARCHIVE + "boss_mist.gd.txt").replace("res://shaders/", ARCHIVE)
	code.reload()
	var m: Control = code.new()
	fig.add_child(m)
	var cfg: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(path)) as Dictionary)["mist"]
	if cfg.has("shader"):
		cfg["shader"] = str(cfg["shader"]).replace("res://shaders/", ARCHIVE)
	m.call("setup", cfg, fig._px)
	return m


## Kadr sali: prawdziwa walka z bossem mini, figura schowana.
func _run() -> void:
	DB.floors = DB.floors.merged({"plans": [PLAN.duplicate(true)], "generator": false}, true)
	DB.bosses = DB.bosses.filter(func(b: Dictionary) -> bool: return b["pool"] != "random")
	GameAPI.start_life({"seed": 11, "overrides": {"phase.paths.layout": "ring", "phase.route.shop_every_floors": 0,
		"phase.route.event.enabled": false, "phase.boss_card.enabled": false, "phase.boss.mini_hp": 90000}})
	GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": Run.schematics.new_ids.duplicate()}})
	GameAPI.decide({"id": "start_wave"})
	while SceneTransition3D.covering(get_tree()) or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START) \
			or not StartButton.of(self).ready_to_press():
		await get_tree().process_frame
	GameAPI.decide({"id": "start_horde"})
	var fig := get_tree().get_first_node_in_group(BossFigure.GROUP) as BossFigure
	await _until(func() -> bool: return fig.on_road, 15.0)
	_hand.visible = false
	await _wait(3.0)
	RenderingServer.render_loop_enabled = true
	fig.modulate.a = 0.0
	fig.process_mode = Node.PROCESS_MODE_DISABLED
	await _wait(0.2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(str(_o["hall"]))
	get_tree().quit()
