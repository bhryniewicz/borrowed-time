# Sonda makiety CharEnter3D (24.12.2026): dwie prawdziwe ilustracje postaci i przejście między nimi, bez ekranu wyboru.
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/char_enter_3d_probe.tscn --write-movie <out>.avi --fixed-fps 60 -- \
#   --to=<id> [--from=<id>] | --tour=1   [--speed=0.25] [--wait=0.5] [--motion=reduced]
extends Control

const ORDER: Array[String] = ["condemned", "butcher", "penitent", "gambler", "clockmaker"]
const ART := "char_screen_"

var _fx: CharEnter3D


func _ready() -> void:
	var opt := {"to": "condemned", "from": "clockmaker", "tour": "", "speed": "1", "wait": "0.5", "motion": ""}
	for a in OS.get_cmdline_user_args():
		var k := a.get_slice("=", 0).trim_prefix("--")
		if opt.has(k):
			opt[k] = a.get_slice("=", 1)
	Settings.persist = false
	Save.enabled = false
	Settings.reduce_motion = opt["motion"] == "reduced"
	var tour: bool = opt["tour"] != ""
	var list: Array[String] = ORDER if tour else [String(opt["to"])] as Array[String]
	var prev := String(ORDER[-1] if tour else opt["from"])
	_fx = CharEnter3D.new()
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx.speed = float(opt["speed"])
	_fx.texture = _art(prev)
	add_child(_fx)
	for id in list:
		_fx.prepare(id)
		await get_tree().create_timer(float(opt["wait"])).timeout
		var f0 := Engine.get_process_frames()
		_fx.play(id, _art(prev), _art(id))
		await _fx.finished
		print("probe: %s -> %s, klatki gry %d..%d" % [prev, id, f0, Engine.get_process_frames()])
		prev = id
	await get_tree().create_timer(float(opt["wait"])).timeout
	get_tree().quit()


func _art(id: String) -> Texture2D:
	return UiAssets.texture(StringName(ART + id), Vector2i(1920, 1080))
