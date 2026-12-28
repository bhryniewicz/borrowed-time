# Boss triple_seven (nr 7) na tle dwóch sal: prawdziwy BossFigure (materiał, cień, skala) obok bossa głównego.
#   xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     res://tests/scenes/boss_triple_seven_probe.tscn --write-movie <avi|png> --fixed-fps 20 --quit-after <n>
#     -- [--state=walk|attack|hit|die|idle] [--rooms=a,b]
extends Control

const SPEED := 35.0

var _state := "walk"
var _rooms := ["room_floor_cellar", "room_floor_chapel"]
var _figs: Array[BossFigure] = []
var _x := 0.0
var _t := 0.0


func _ready() -> void:
	Settings.persist = false
	Settings.reduce_motion = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--state="):
			_state = a.get_slice("=", 1)
		elif a.begins_with("--rooms="):
			_rooms = Array(a.get_slice("=", 1).split(","))
	for i in 2:
		var clip := Control.new()
		clip.clip_contents = true
		clip.position = Vector2(960 * i, 0)
		clip.size = Vector2(960, 1080)
		add_child(clip)
		var bg := TextureRect.new()
		bg.texture = UiAssets.texture(_rooms[i])
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg.size = Vector2(1920, 1080)
		bg.position.x = -480
		clip.add_child(bg)
		for k in 2:
			var f := BossFigure.new()
			clip.add_child(f)
			f.enter({"kind": "main"} if k == 1 else {"figure": "boss_fig_triple_seven", "kind": "mini"})
			f.set_meta(&"home", Vector2(270 + 430 * k, 700))
			_figs.append(f)


func _process(delta: float) -> void:
	_t += delta
	var px := SPEED * delta if _state == "walk" else 0.0
	_x += px
	for f in _figs:
		f.walk_to(f.get_meta(&"home") + Vector2(_x, 0), px, 1.0)
		if _state == "attack":
			f.attack_to = 1.0
		elif _state == "hit" and f._hit_t > 1.0:
			f.strike(12)
		elif _state == "die" and _t > 0.6 and f._die_t < 0.0:
			f.die()
