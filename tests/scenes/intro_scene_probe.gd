# Sonda intra gry (scripts/ui/intro/intro_film.gd), bez main.tscn i bez zapisu; kończy się razem z intrem.
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path . \
#   res://tests/scenes/intro_scene_probe.tscn --write-movie <out>.avi --fixed-fps 30 -- \
#   --stills=<katalog> [--at=suction:2.6,capture:5] – zamiast filmu PNG z podanych chwil (bez --at: kadry `still`)
#   [--locale=pl] [--motion=reduced] [--from=suction] [--to=capture] [--skip=<s>] [--audio=1]
extends Node

const FILM := preload("res://scripts/ui/intro/intro_film.gd")

var _skip := -1.0
var _from := ""
var _to := ""
var _dir := ""
var _at: Array = []  # ["ujęcie:sekunda"]
var _film: FILM


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--locale="):
			TranslationServer.set_locale(v)
		elif a == "--motion=reduced":
			Settings.reduce_motion = true
		elif a == "--audio=1":
			add_child(AudioHub.new())
		elif a.begins_with("--from="):
			_from = v
		elif a.begins_with("--to="):
			_to = v
		elif a.begins_with("--stills="):
			_dir = v
		elif a.begins_with("--at="):
			_at = Array(v.split(","))
		elif a.begins_with("--skip="):
			_skip = float(v)
	Settings.persist = false
	Save.enabled = false
	_film = FILM.new()
	_film.finished.connect(func() -> void: get_tree().quit())
	add_child(_film)
	if _dir != "":
		_film.set_process(false)
		_stills.call_deferred()
		return
	if _from != "":
		while _film.shot_id() != _from:
			_film._next()
		_film._age = 9.0


func _process(delta: float) -> void:
	if _to != "" and _film._i > 0 and str(_film._list[_film._i - 1][0]) == _to:
		get_tree().quit()
	if _skip > 0.0:
		_skip -= delta
		if _skip <= 0.0:
			_film.skip()


func _stills() -> void:
	var ids: Array = _film._list.map(func(s: Array) -> String: return str(s[0]))
	if _at.is_empty():
		_at = ids.map(func(id: String) -> String: return id + ":-1")
	for q: String in _at:
		_film._i = ids.find(q.get_slice(":", 0)) - 1
		_film._next()
		var t := float(q.get_slice(":", 1))
		t = t if t >= 0.0 else _film._shot.still()
		if _film._shot.has_node(^"Logo"):  # znak ma własny zegar
			for i in int(t * 15.0):
				(_film._shot.get_node(^"Logo") as MenuTitle)._process(1.0 / 15.0)
		_film._t = t
		_film._age = 9.0
		_film._apply()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%.2f.png" % [_dir, q.get_slice(":", 0), t])
	get_tree().quit()
