# Sonda intra gry (scripts/ui/intro/intro_film.gd), bez main.tscn i bez zapisu; kończy się razem z intrem.
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path . \
#   res://tests/scenes/intro_scene_probe.tscn --write-movie <out>.avi --fixed-fps 30 -- \
#   [--locale=pl] [--motion=reduced] [--only=suction] [--skip=<s>] [--audio=1]
extends Node

const FILM := preload("res://scripts/ui/intro/intro_film.gd")

var _skip := -1.0
var _only := ""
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
		elif a.begins_with("--only="):
			_only = v
		elif a.begins_with("--skip="):
			_skip = float(v)
	Settings.persist = false
	Save.enabled = false
	_film = FILM.new()
	_film.finished.connect(func() -> void: get_tree().quit())
	add_child(_film)
	if _only != "":
		_film._list = _film._list.filter(func(s: Array) -> bool: return str(s[0]) == _only)
		_film._i = -1
		_film._next()


func _process(delta: float) -> void:
	if _skip > 0.0:
		_skip -= delta
		if _skip <= 0.0:
			_film.skip()
