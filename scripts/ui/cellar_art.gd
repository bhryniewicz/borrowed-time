# v3 (09.11.2026, pakiet G5 Piwnica): geometria postaci i taśm Piwnicy dla ilustracji v3 – rozmiar i filtr grafiki
# daje UiAssets (display_scale / filter z data/assets.json). Postacie (ofiary, pomocnicy) stoją stopami w (0,0)
# węzła; sprite statyczny i taśma Animatora o innym kadrze mają tę samą wysokość postaci (skala z obrysu alfa
# klatki). Tylko geometria grafiki – żadnych reguł gry.
class_name CellarArt
extends RefCounted

static var _bbox: Dictionary = {}


## Obrys alfa (px pliku) tekstury lub klatki taśmy – cache po kluczu.
static func bbox(tex: Texture2D, key: String) -> Rect2:
	if _bbox.has(key):
		return _bbox[key]
	var r := Rect2(Vector2.ZERO, Vector2(tex.get_size()) if tex != null else Vector2.ONE)
	var img: Image = tex.get_image() if tex != null else null
	if img != null:
		if img.is_compressed():
			img = img.duplicate() as Image
			img.decompress()
		var used := img.get_used_rect()
		if used.size.x > 0 and used.size.y > 0:
			r = Rect2(used)
	_bbox[key] = r
	return r


## Klatka 0 taśmy (`anim` puste = pierwsza animacja wpisu) albo null.
static func frame0(anim_id: StringName, anim: StringName = &"") -> Texture2D:
	var sf := UiAssets.sprite_frames(anim_id)
	var name := anim if anim != &"" else UiAssets.anim_name(anim_id)
	if sf == null or not sf.has_animation(name) or sf.get_frame_count(name) == 0:
		return null
	return sf.get_frame_texture(name, 0)


## Długość taśmy w sekundach (suma `duration` klatek / fps) – czas pokazu w UI.
static func anim_seconds(anim_id: StringName, anim: StringName = &"") -> float:
	var sf := UiAssets.sprite_frames(anim_id)
	var name := anim if anim != &"" else UiAssets.anim_name(anim_id)
	if sf == null or not sf.has_animation(name) or sf.get_animation_speed(name) <= 0.0:
		return 0.0
	var t := 0.0
	for i in sf.get_frame_count(name):
		t += sf.get_frame_duration(name, i)
	return t / sf.get_animation_speed(name)


## Wysokość postaci na ekranie dla sprite'a statycznego `id` (obrys alfa × rozmiar ekranu / rozmiar pliku).
static func figure_h(id: StringName, px_scale := 0) -> float:
	var tex := UiAssets.texture(id)
	var k := UiAssets.screen_size(id, px_scale).y / maxf(1.0, float(tex.get_height()))
	return bbox(tex, String(id)).size.y * k


## Postać stopami w (0,0) rodzica: tekstura/klatka `tex` (klucz cache `key`) z postacią wysokości `fig_h` px ekranu.
static func place_figure(r: TextureRect, tex: Texture2D, key: String, fig_h: float, flip := false) -> void:
	var box := bbox(tex, key)
	var px := Vector2(tex.get_size())
	var f := fig_h / maxf(1.0, box.size.y)
	var feet := Vector2(box.position.x + box.size.x * 0.5, box.end.y)
	if flip:
		feet.x = px.x - feet.x
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.custom_minimum_size = (px * f).round()
	r.size = r.custom_minimum_size
	r.position = (-feet * f).round()
	r.flip_h = flip
	UiAssets.linear(r, absf(f - roundf(f)) > 0.01 or f < 1.0)
