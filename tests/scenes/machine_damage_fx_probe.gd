# Sonda nakładki uszkodzeń (29.12.2026): na tle sali trzy pułapki × stopnie none/light/heavy/broken
# i naprawa co FIX_EVERY_S.
# godot --path . res://tests/scenes/machine_damage_fx_probe.tscn --write-movie X.avi --fixed-fps 30 --quit-after 240
#   [-- --k=2 --rm --bg=<png z posadzką sali>]
extends Control

const FX := preload("res://scripts/ui/machine_damage_fx.gd")
const TRAPS: Array[StringName] = [&"machine_salt_pump", &"machine_exorcism_bell", &"machine_fear_condenser"]
const LEVELS: Array[StringName] = [&"none", &"light", &"heavy", &"broken", &"repair"]
const FIX_EVERY_S := 2.4
const FIX_AT_S := 1.0

var _arts: Array[TextureRect] = []
var _fxs: Array[Control] = []
var _t := 0.0
var _fixed := false


func _ready() -> void:
	Settings.persist = false
	Settings.reduce_motion = "--rm" in OS.get_cmdline_user_args()
	var k := 2.0
	var floor_tex := UiAssets.texture(&"cellar_floor_v4")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--k="):
			k = float(a.get_slice("=", 1))
		elif a.begins_with("--bg="):
			floor_tex = ImageTexture.create_from_image(Image.load_from_file(a.get_slice("=", 1)))
	var bg := TextureRect.new()
	bg.texture = floor_tex
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.size = Vector2(1920, 1080)
	add_child(bg)
	for y in TRAPS.size():
		for x in LEVELS.size():
			_add(TRAPS[y], LEVELS[x], Vector2(200 + x * 330, 130 + y * 320), k, y * 5 + x)


func _add(id: StringName, level: StringName, at: Vector2, k: float, i: int) -> void:
	var cell := Control.new()
	cell.position = at
	add_child(cell)
	var art := TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.texture = UiAssets.texture(id)
	art.size = Vector2(120, 120) * k
	art.pivot_offset = Vector2(60, 120) * k
	cell.add_child(art)
	var anim := UiAnim.new(art)
	cell.add_child(anim)
	anim.play(id, &"idle")
	anim.paused = level == &"broken"
	var fx := FX.new()
	fx.bind(art, i)
	cell.add_child(fx)
	fx.set_level(&"broken" if level == &"repair" else level)
	_arts.append(art)
	_fxs.append(fx)


func _process(delta: float) -> void:
	_t += delta
	if _t >= FIX_EVERY_S:
		_t = 0.0
		_fixed = false
	for i in _fxs.size():
		_arts[i].rotation_degrees = _fxs[i].tremble()
		if i % LEVELS.size() != LEVELS.size() - 1:
			continue
		if _t < FIX_AT_S:
			_fxs[i].set_level(&"broken")
		elif not _fixed:
			_fxs[i].repair()
			_fxs[i].set_level(&"none")
	_fixed = _t >= FIX_AT_S
