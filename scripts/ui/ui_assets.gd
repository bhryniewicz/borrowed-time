# Tekstury UI po stałym `id` z data/assets.json (kontrakt: kod nie zna ścieżek plików – podmiana grafiki
# w tym samym rozmiarze nie rusza kodu). Brak wpisu/pliku → placeholder w kolorach Pal (panel + obrys void).
class_name UiAssets
extends RefCounted

const MANIFEST := "res://data/assets.json"

static var _by_id: Dictionary = {}
static var _cache: Dictionary = {}


## Tekstura po id; `fallback_size` – rozmiar placeholdera, gdy brak grafiki.
static func texture(id: StringName, fallback_size := Vector2i(16, 16)) -> Texture2D:
	if _cache.has(id):
		return _cache[id]
	_load_manifest()
	var tex: Texture2D = null
	var entry: Dictionary = _by_id.get(String(id), {})
	var file := String(entry.get("file", ""))
	if file != "" and ResourceLoader.exists("res://" + file):
		tex = load("res://" + file) as Texture2D
	# M8: wpis z `region` [x, y, w, h] = wycinek atlasu (karty, Koperty – assets/sprites/cards/atlas.json)
	var reg: Variant = entry.get("region", null)
	if tex != null and reg is Array and (reg as Array).size() == 4:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(float(reg[0]), float(reg[1]), float(reg[2]), float(reg[3]))
		tex = at
	if tex == null:
		push_warning("UiAssets: brak grafiki '%s' – placeholder" % id)
		tex = _placeholder(fallback_size)
	_cache[id] = tex
	return tex


## SpriteFrames animacji po id wpisu „Animacje” (pole `spriteframes`); brak → null.
static func sprite_frames(id: StringName) -> SpriteFrames:
	_load_manifest()
	var path := String((_by_id.get(String(id), {}) as Dictionary).get("spriteframes", ""))
	if path == "" or not ResourceLoader.exists("res://" + path):
		return null
	return load("res://" + path) as SpriteFrames


## Nazwa animacji w SpriteFrames dla id wpisu (pierwsza z `animations`).
static func anim_name(id: StringName) -> StringName:
	_load_manifest()
	var names: Array = (_by_id.get(String(id), {}) as Dictionary).get("animations", [])
	return StringName(names[0]) if not names.is_empty() else &""


## Id bazowej grafiki: wpis z `alias_of` (np. `victim_contrite` → `victim_light`, Q-043) wskazuje grafikę i taśmy
## innego wpisu. Animacje szukamy po id bazowym: `<base>_<anim>`.
static func base_of(id: StringName) -> StringName:
	_load_manifest()
	var a := String((_by_id.get(String(id), {}) as Dictionary).get("alias_of", ""))
	return StringName(a) if a != "" else id


## Czy w manifeście jest wpis o tym id.
static func has(id: StringName) -> bool:
	_load_manifest()
	return _by_id.has(String(id))


## Skala całkowita z manifestu (domyślnie 1).
static func scale_of(id: StringName) -> int:
	_load_manifest()
	var entry: Dictionary = _by_id.get(String(id), {})
	return maxi(1, int(entry.get("scale", 1)))


## Rozmiar klatki z manifestu (`size`, px grafiki) – np. kadr taśmy Animatora; brak → `fallback`.
static func frame_size(id: StringName, fallback := Vector2i(16, 16)) -> Vector2i:
	_load_manifest()
	var sz: Variant = (_by_id.get(String(id), {}) as Dictionary).get("size", null)
	if sz is Array and (sz as Array).size() >= 2:
		return Vector2i(int(sz[0]), int(sz[1]))
	return fallback


## Rozmiar na ekranie = rozmiar grafiki × skala z manifestu.
static func screen_size(id: StringName) -> Vector2:
	var tex := texture(id)
	return Vector2(tex.get_size()) * scale_of(id)


## TextureRect z grafiką w skali całkowitej (z manifestu albo `scale_override` > 0), filtr Nearest z projektu.
static func sprite(id: StringName, scale_override := 0) -> TextureRect:
	var r := TextureRect.new()
	set_sprite(r, id, scale_override)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func set_sprite(r: TextureRect, id: StringName, scale_override := 0) -> void:
	var tex := texture(id)
	var s := scale_override if scale_override > 0 else scale_of(id)
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.custom_minimum_size = Vector2(tex.get_size()) * s
	r.size = r.custom_minimum_size


## Wariant krwi (F4): `<id>_reduced`, gdy Settings.blood_mode == reduced i taki wpis jest w manifeście.
static func blood_variant(id: StringName) -> StringName:
	var r := StringName("%s_reduced" % id)
	return r if Settings.blood_mode == &"reduced" and has(r) else id


## Grafika obiektu w kadrze `frame_px` × skala: taśma Animatora (wpis z `spriteframes`) przez UiAnim albo sprite
## statyczny. Zwraca true, gdy gra animacja.
static func show_art(r: TextureRect, anim: UiAnim, id: StringName, scale: int, frame_px: Vector2i) -> bool:
	if sprite_frames(id) != null and anim.play(id):
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.custom_minimum_size = Vector2(frame_px) * scale
		r.size = r.custom_minimum_size
		return true
	anim.stop()
	set_sprite(r, id, scale)
	return false


static func _load_manifest() -> void:
	if not _by_id.is_empty():
		return
	var f := FileAccess.open(MANIFEST, FileAccess.READ)
	if f == null:
		return
	var data: Variant = JSON.parse_string(f.get_as_text())
	if data is Dictionary:
		for a in (data as Dictionary).get("assets", []):
			if a is Dictionary and a.has("id"):
				_by_id[String(a["id"])] = a


static func _placeholder(size: Vector2i) -> Texture2D:
	var img := Image.create(maxi(size.x, 2), maxi(size.y, 2), false, Image.FORMAT_RGBA8)
	img.fill(Pal.PANEL)
	for x in img.get_width():
		img.set_pixel(x, 0, Pal.VOID)
		img.set_pixel(x, img.get_height() - 1, Pal.VOID)
	for y in img.get_height():
		img.set_pixel(0, y, Pal.VOID)
		img.set_pixel(img.get_width() - 1, y, Pal.VOID)
	return ImageTexture.create_from_image(img)


## Czy wpis ma plik grafiki (status `missing` = wpis bez pliku – np. ilustracja karty DO NARYSOWANIA).
static func has_file(id: StringName) -> bool:
	_load_manifest()
	var file := String((_by_id.get(String(id), {}) as Dictionary).get("file", ""))
	return file != "" and ResourceLoader.exists("res://" + file)


## Placeholder w kolorach Pal (panel + obrys void) bez ostrzeżenia – dla wpisów `missing` z założenia (np. ilustracje
## kart DO NARYSOWANIA – `card_art_missing`).
static func missing(id: StringName, size: Vector2i) -> Texture2D:
	var key := StringName("%s@missing" % id)
	if not _cache.has(key):
		_cache[key] = _placeholder(size)
	return _cache[key]
