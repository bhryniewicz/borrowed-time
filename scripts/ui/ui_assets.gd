# Tekstury UI po stałym `id` z data/assets.json (kontrakt: kod nie zna ścieżek plików – podmiana grafiki
# w tym samym rozmiarze nie rusza kodu). Brak wpisu/pliku → placeholder w kolorach Pal (panel + obrys void).
# v3 (09.11.2026, jeden mechanizm dla całej gry): wpis ilustracji v3 ma `scale` 1, `display_scale` (ułamek: rozmiar
# pliku × display_scale = rozmiar na ekranie 1920×1080) i `filter: "linear"` (węzeł LINEAR, a gdy import pliku ma
# mipmapy – LINEAR_WITH_MIPMAPS). Pixel art bez tych pól: skala całkowita, Nearest z projektu. Wywołanie ze skalą
# całkowitą pixel artu (`scale_override` > 0, np. UiBits.icon(id, 2)) dla wpisu v3 przelicza skalę względem dawnej
# skali pixel artu `_old_scale`: plik × display_scale × skala / `_old_scale` (= dawny `_old_size × skala`, proporcje
# v3 zachowane); bez `_old_scale` – grafika dopasowana do kadru `_old_size × skala`; bez obu – rozmiar domyślny.
class_name UiAssets
extends RefCounted

const MANIFEST := "res://data/assets.json"

static var _by_id: Dictionary = {}
static var _cache: Dictionary = {}
static var _mips: Dictionary = {}
static var _boxed: Dictionary = {}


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
	return maxi(1, int(entry(id).get("scale", 1)))


## Wpis manifestu (tylko do odczytu); brak → {}.
static func entry(id: StringName) -> Dictionary:
	_load_manifest()
	return _by_id.get(String(id), {})


## Kolor z pola wpisu podanego nazwą tokena palety (np. `"accent": "blood"` → `Pal.BLOOD`);
## brak pola / zła nazwa → `fallback`.
static func token_color(id: StringName, key := "accent", fallback := Pal.BONE) -> Color:
	var tok := String(entry(id).get(key, ""))
	if tok == "":
		return fallback
	var v: Variant = Pal.get(StringName(tok.to_upper().replace("-", "_")))
	return v if v is Color else fallback


## Ilustracja v3 (`filter: "linear"` – wygładzana; `filter: "nearest"` – ilustracja z ostrymi pikselami, np. tło
## Piwnicy od 15.11, rozmiar z `display_scale` jak v3); pixel art (brak pola) – Nearest z projektu.
static func is_art(id: StringName) -> bool:
	var f := String(entry(id).get("filter", ""))
	return f == "linear" or f == "nearest"


## Ułamek rozmiaru na ekranie: `display_scale` (v3) albo skala całkowita (pixel art).
static func display_scale(id: StringName) -> float:
	var e := entry(id)
	return float(e["display_scale"]) if e.has("display_scale") else float(scale_of(id))


## Filtr węzła dla grafiki `id`: LINEAR / LINEAR_WITH_MIPMAPS (import z mipmapami) dla v3, dziedziczony (Nearest) dla
## pixel artu.
static func texture_filter(id: StringName) -> CanvasItem.TextureFilter:
	if not is_art(id):
		return CanvasItem.TEXTURE_FILTER_PARENT_NODE
	if String(entry(id).get("filter", "")) == "nearest":
		return CanvasItem.TEXTURE_FILTER_NEAREST
	return CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if _has_mipmaps(String(entry(id).get("file", ""))) \
		else CanvasItem.TEXTURE_FILTER_LINEAR


static func apply_filter(c: CanvasItem, id: StringName) -> void:
	c.texture_filter = texture_filter(id)


## Filtr liniowy na węźle, gdy `on` (rozmiar ekranu ustalony w kodzie – np. klatka taśmy v3 w kadrze); inaczej
## dziedziczony (Nearest z projektu).
static func linear(c: CanvasItem, on := true) -> void:
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if on else CanvasItem.TEXTURE_FILTER_PARENT_NODE


## Rozmiar klatki z manifestu (`size`, px grafiki) – np. kadr taśmy Animatora; brak → `fallback`.
static func frame_size(id: StringName, fallback := Vector2i(16, 16)) -> Vector2i:
	var sz: Variant = entry(id).get("size", null)
	if sz is Array and (sz as Array).size() >= 2:
		return Vector2i(int(sz[0]), int(sz[1]))
	return fallback


## Rozmiar na ekranie (px 1920×1080). Pixel art: plik × skala (`scale_override` > 0 albo z manifestu). v3: plik ×
## `display_scale`; ze `scale_override` > 0 – dawny rozmiar pixel artu × skala (reguła w nagłówku).
static func screen_size(id: StringName, scale_override := 0) -> Vector2:
	var ts := Vector2(texture(id).get_size())
	var e := entry(id)
	if not e.has("display_scale"):
		return ts * (scale_override if scale_override > 0 else scale_of(id))
	var base := (ts * float(e["display_scale"])).round()
	if scale_override <= 0:
		return base
	if e.has("_old_scale"):
		return (base * float(scale_override) / maxf(1.0, float(e["_old_scale"]))).round()
	var old: Variant = e.get("_old_size", null)
	if old is Array and (old as Array).size() >= 2 and ts.x > 0.0 and ts.y > 0.0:
		var box := Vector2(float(old[0]), float(old[1])) * scale_override
		return (ts * minf(box.x / ts.x, box.y / ts.y)).round()
	return base


## TextureRect z grafiką w rozmiarze ekranu `screen_size(id, scale_override)` i filtrem z manifestu.
static func sprite(id: StringName, scale_override := 0) -> TextureRect:
	var r := TextureRect.new()
	set_sprite(r, id, scale_override)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func set_sprite(r: TextureRect, id: StringName, scale_override := 0) -> void:
	var px := screen_size(id, scale_override)
	if has_small(id, px):
		var cell := frame_size(_small_id(id, px)).y
		fit_small(r, id, Vector2.ONE * cell * maxi(1, roundi(px.y / cell)))
		return
	r.texture = texture(id)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.custom_minimum_size = px
	r.size = r.custom_minimum_size
	apply_filter(r, id)


## TextureRect z grafiką w stałym kadrze ekranu `box` (px) – rozmiar nie zależy od rozdzielczości pliku (pixel art
## czy v3); `keep_aspect` – wyśrodkowana z zachowaniem proporcji, inaczej rozciągnięta na cały kadr.
static func boxed(id: StringName, box: Vector2, keep_aspect := true) -> TextureRect:
	var r := TextureRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fit(r, id, box, keep_aspect)
	return r


static func fit(r: TextureRect, id: StringName, box: Vector2, keep_aspect := true) -> void:
	if is_pixel(id) and keep_aspect:
		_fit_pixel(r, id, box)
		return
	if keep_aspect and has_small(id, box):
		fit_small(r, id, box)
		return
	r.texture = texture(id, Vector2i(maxi(2, int(box.x / 2.0)), maxi(2, int(box.y / 2.0))))
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if keep_aspect else TextureRect.STRETCH_SCALE
	r.custom_minimum_size = box
	r.size = box
	apply_filter(r, id)


## Ikona z osobnym rysunkiem na małe kadry (pole `small` wpisu: Krew, Dusze, Złom): poniżej SMALL_BELOW px duży
## rysunek dawałby ułamek piksela.
const SMALL_BELOW := 40.0
const TINY_BELOW := 0.75


static func has_small(id: StringName, px: Vector2) -> bool:
	return entry(id).has("small") and minf(px.x, px.y) < SMALL_BELOW


## Rysunek do kadru `px`: `small` (24 px), a gdy kadr jest wyraźnie mniejszy – jego odmiana `tiny` (12–16 px).
static func _small_id(id: StringName, px: Vector2) -> StringName:
	var sid := StringName(str(entry(id)["small"]))
	if entry(sid).has("tiny") and minf(px.x, px.y) < frame_size(sid).y * TINY_BELOW:
		return StringName(str(entry(sid)["tiny"]))
	return sid


## Mały rysunek w największej skali całkowitej mieszczącej się w kadrze, wyśrodkowany na całych pikselach.
static func fit_small(r: TextureRect, id: StringName, box: Vector2) -> void:
	var sid := _small_id(id, box)
	var key := "%s@%dx%d" % [sid, int(box.x), int(box.y)]
	if not _boxed.has(key):
		var src := texture(sid, Vector2i(12, 12)).get_image()
		if src.is_compressed():
			src.decompress()
		src.convert(Image.FORMAT_RGBA8)
		var k := maxi(1, floori(minf(box.x / src.get_width(), box.y / src.get_height())))
		src.resize(src.get_width() * k, src.get_height() * k, Image.INTERPOLATE_NEAREST)
		var img := Image.create(maxi(int(box.x), src.get_width()), maxi(int(box.y), src.get_height()), false,
			Image.FORMAT_RGBA8)
		img.blit_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), (img.get_size() - src.get_size()) / 2)
		_boxed[key] = ImageTexture.create_from_image(img)
	r.texture = _boxed[key]
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	r.custom_minimum_size = box
	r.size = box
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Sprite, który dla grafiki v3 mieści się w `fit` (px ekranu, proporcje zachowane); pixel art – skala całkowita
## `pixel_scale` (jak `sprite`).
static func sprite_fit(id: StringName, pixel_scale: int, fit_box: Vector2) -> TextureRect:
	var r := sprite(id, pixel_scale)
	if is_art(id):
		var ts := Vector2(r.texture.get_size())
		r.custom_minimum_size = (ts * minf(fit_box.x / ts.x, fit_box.y / ts.y)).round()
		r.size = r.custom_minimum_size
	return r


## Grafika obiektu w kadrze `frame_px` × skala: taśma Animatora (wpis z `spriteframes`) przez UiAnim albo sprite
## statyczny. Filtr z manifestu (taśma v3 – liniowo). Zwraca true, gdy gra animacja.
static func show_art(r: TextureRect, anim: UiAnim, id: StringName, scale: int, frame_px: Vector2i) -> bool:
	return show_in(r, anim, id, Vector2(frame_px) * scale, scale)


## Jak show_art, w stałym kadrze ekranu `box` (px). Sprite statyczny (brak taśmy): kadr `box`, a gdy `pixel_scale` > 0 –
## rozmiar `screen_size(id, pixel_scale)`.
static func show_in(r: TextureRect, anim: UiAnim, id: StringName, box: Vector2, pixel_scale := 0) -> bool:
	if sprite_frames(id) != null and anim.play(id):
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.custom_minimum_size = box
		r.size = box
		apply_filter(r, id)
		return true
	anim.stop()
	set_sprite(r, id, pixel_scale)
	if pixel_scale <= 0:
		r.custom_minimum_size = box
		r.size = box
	return false


## Kadr taśmy na ekranie: taśma v3 (`filter: linear`) – klatka × `v3_scale`, pixel art – klatka × `pixel_scale`.
## Rozmiar klatki z SpriteFrames (pierwsza klatka), a gdy brak – z manifestu.
static func anim_box(id: StringName, pixel_scale: int, v3_scale: float) -> Vector2:
	var fs := Vector2(frame_size(id))
	var sf := sprite_frames(id)
	var a := anim_name(id)
	if sf != null and sf.has_animation(a) and sf.get_frame_count(a) > 0:
		fs = sf.get_frame_texture(a, 0).get_size()
	return (fs * v3_scale).round() if is_art(id) else fs * pixel_scale


## Czy import pliku generuje mipmapy (`mipmaps/generate` w `<plik>.import`) – cache po ścieżce.
static func _has_mipmaps(file: String) -> bool:
	if file == "":
		return false
	if not _mips.has(file):
		var cfg := ConfigFile.new()
		_mips[file] = cfg.load("res://%s.import" % file) == OK and bool(cfg.get_value("params", "mipmaps/generate", false))
	return _mips[file]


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


# --- v5 (Maszyny pixel art, 19.11.2026; przełącznik tools/art/machines_v5.py) ------------------------------------
## Wpis w stylu v5: pixel art z ostrymi pikselami (filter nearest), w Piwnicy `file` (96×96 ×1), w UI `file_hd`
## albo `file` – zawsze w skali całkowitej (fit), bez taśm v3.
static func is_v5(id: StringName) -> bool:
	return String(entry(id).get("style", "")) == "v5"


## Maszyna pixel art (v5 albo v6, tools/art/machines_v6.py): w UI zawsze skala całkowita (`_fit_pixel`); v6 ma
## `ui_max_scale` (instrukcja paczki: idle ×2–×3), żeby duże kadry nie robiły z 48 px klocków ×6.
static func is_pixel(id: StringName) -> bool:
	return (is_v5(id) or is_v6(id)) and String(entry(id).get("filter", "")) != "linear"


## Maszyna v6 (taśmy idle/work w SpriteFrames wpisu, płótno ×`floor_scale` w Piwnicy).
static func is_v6(id: StringName) -> bool:
	return String(entry(id).get("style", "")) == "v6"


## Skala pliku Maszyny, gdy ekran liczy w płótnie 128 px powiększonym `k` razy. Gęstsze płótno (`display_scale`, pułapki
## 25.12.2026) – przeliczone; przy filtrze nearest zaokrąglone do połówek (piksel rysunku = 2 px pliku).
static func canvas_scale(id: StringName, k: float) -> float:
	var e := entry(id)
	if not is_v6(id) or not e.has("display_scale"):
		return k
	var out := k * float(e["display_scale"])
	return maxf(0.5, roundf(out * 2.0) * 0.5) if String(e.get("filter", "")) == "nearest" else out


## Prostokąt grafiki Maszyny w płótnie ×`k`, której podstawa (`foot` w płótnie 128) stoi w punkcie `at`.
static func canvas_rect(id: StringName, at: Vector2, foot: Vector2, k: float) -> Rect2:
	var f := canvas_scale(id, k)
	var unit := float(entry(id).get("display_scale", 1.0)) if is_v6(id) else 1.0
	return Rect2((at - foot / unit * f).round(), Vector2(texture(id, Vector2i(128, 128)).get_size()) * f)


static func _tex_file(file: String) -> Texture2D:
	if file == "" or not ResourceLoader.exists("res://" + file):
		return null
	return load("res://" + file) as Texture2D


## Kadr `box` z grafiką v5 w największej skali całkowitej, która się mieści (najpierw `file_hd`, potem `file`),
## wyśrodkowaną na całych pikselach (gotowa tekstura w rozmiarze kadru – bez skalowania ułamkowego). Gdy nic nie
## mieści się ×1 – `file` dopasowany Nearest (ostateczność, małe kadry).
static func _fit_pixel(r: TextureRect, id: StringName, box: Vector2) -> void:
	var bw := maxi(2, int(box.x))
	var bh := maxi(2, int(box.y))
	var key := "%s@%dx%d" % [id, bw, bh]
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.custom_minimum_size = box
	r.size = box
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _boxed.has(key):
		r.texture = _boxed[key]
		r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED if _boxed[key] is ImageTexture \
			else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		return
	var e := entry(id)
	var src: Image = null
	var k := 0
	for f: String in [String(e.get("file_hd", "")), String(e.get("file", ""))]:
		var t := _tex_file(f)
		if t == null:
			continue
		var im := t.get_image()
		if im.is_compressed():
			im = im.duplicate() as Image
			im.decompress()
		im.convert(Image.FORMAT_RGBA8)
		var used := im.get_used_rect()  # puste marginesy pliku nie zajmują kadru
		if used.size.x <= 0 or used.size.y <= 0:
			continue
		var kk := mini(floori(float(bw) / used.size.x), floori(float(bh) / used.size.y))
		if e.has("ui_max_scale"):
			kk = mini(kk, int(e["ui_max_scale"]))
		if kk >= 1:
			src = im.get_region(used)
			k = kk
			break
	if src == null:
		var t0 := texture(id)
		_boxed[key] = t0
		r.texture = t0
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		return
	if k > 1:
		src.resize(src.get_width() * k, src.get_height() * k, Image.INTERPOLATE_NEAREST)
	var img := Image.create(bw, bh, false, Image.FORMAT_RGBA8)
	img.blit_rect(src, Rect2i(Vector2i.ZERO, src.get_size()),
		Vector2i((bw - src.get_width()) / 2, (bh - src.get_height()) / 2))
	var tex := ImageTexture.create_from_image(img)
	_boxed[key] = tex
	r.texture = tex
	r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
