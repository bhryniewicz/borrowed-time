# Tykacz: śmierć (26.12.2026, wersja wstępna) – taśma `victim_timebomb_death` w miejscu figury: tarcza błyska, wybuch,
# kreski godzin ulatują. Figura znika od razu, taśma zaczyna się tym samym obrazem. „Ogranicz ruch” → jedna klatka
# wybuchu (`hit_frame`) zamiast ruchu.
extends TextureRect

const ART := &"victim_timebomb"
const ANIM := &"victim_timebomb_death"
const FRAME_OFF := Vector2(60, 78)  # lewy górny róg sprite'a w kadrze taśmy (art/v3/gen_creature_timebomb.py)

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
	var box := CellarArt.bbox(UiAssets.texture(ART), String(ART))
	var k := fig.fig_h() / maxf(1.0, box.size.y)
	size = Vector2(texture.get_size()) * k
	position = fig.position - (FRAME_OFF + Vector2(box.position.x + box.size.x * 0.5, box.end.y)) * k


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
