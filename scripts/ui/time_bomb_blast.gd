# Tykacz: śmierć (27.12.2026) – taśma `victim_timebomb_death` w miejscu figury: tarcza pęka od żaru, ciało pada
# i rozpada się w popiół, godziny ulatują. Figura znika od razu. „Ogranicz ruch” → jedna klatka (`hit_frame`).
extends TextureRect

const ANIM := &"victim_timebomb_death"
const LOOK := preload("res://scripts/ui/creature_look.gd")

var _frames: SpriteFrames
var _name := &""
var _f := 0
var _t := 0.0


static func play(host: Control, fig: Damned) -> void:
	var frames := UiAssets.sprite_frames(ANIM)
	var anim := UiAssets.anim_name(ANIM)
	if frames == null or not frames.has_animation(anim):
		return
	var b: TextureRect = new()
	b._start(frames, anim, fig)
	host.add_child(b)
	fig.visible = false


func _start(frames: SpriteFrames, anim: StringName, fig: Damned) -> void:
	_frames = frames
	_name = anim
	if Settings.reduce_motion:
		_f = int(UiAssets.entry(ANIM).get("hit_frame", 0))
	texture = frames.get_frame_texture(anim, _f)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	UiAssets.apply_filter(self, ANIM)
	z_index = 1
	material = LOOK.material()
	LOOK.no_outline(material)
	var e := UiAssets.entry(ANIM)
	var k := fig.fig_h() / float(e["figure_h"])
	var feet := Vector2(float(e["anchor"][0]), float(e["anchor"][1]))
	size = Vector2(texture.get_size()) * k
	pivot_offset = feet * k
	scale.x = fig.face
	position = fig.position - feet * k


func _process(delta: float) -> void:
	_t += delta
	var step := _frames.get_frame_duration(_name, _f) / maxf(1.0, _frames.get_animation_speed(_name))
	if Settings.reduce_motion:
		if _t >= step * 2.0:
			queue_free()
		return
	while _t >= step:
		_t -= step
		_f += 1
		if _f >= _frames.get_frame_count(_name):
			queue_free()
			return
	texture = _frames.get_frame_texture(_name, _f)
