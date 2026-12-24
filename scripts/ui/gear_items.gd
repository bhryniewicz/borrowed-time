# GearItems – co gracz ma przy sobie ze Sklepu, gotowe do pokazania (teczka, druk „Wykaz wyposażenia”, kafelki
# w Sklepie). Tylko czyta stan, nic nie liczy. Wpis: {id, icon_id, name, desc, count, limit, scope}.
# Przedmiot = towar z data/counter_items.json, który zostaje i działa:
#   - stały mod (`stat_mod`, Puszczanie Krwi): sztuki z `Run.counter.uses`, działa do końca zlecenia;
#   - Szał i Łaska: logika trzyma je jeszcze na czas – widać je, dopóki działa żeton (`chips`), bez pokazywania czasu;
#   - pole efektu `"scope": "floor"` (dziś nikt go nie ma) → dopisek „na to piętro”.
# Lista jest tylko do czytania: przedmiotów użytkowych na razie nie ma, wszystkie działają same (decyzja autora 24.12).
# Towary zużywane od razu (piasek, Dusze, pierścień) i kryształy (mają swoje miejsce w Alembiku) tu nie trafiają.
class_name GearItems
extends RefCounted

const LIFE_TYPES: Array[String] = ["stat_mod"]
const SCOPE_KEYS := {"floor": "UI_GEAR_SCOPE_FLOOR", "life": "UI_GEAR_SCOPE_LIFE"}

const EDGE_DARK := 0.25  # brzeg ikony ciemniejszy niż tyle = ma już kontur

## Dane przykładowe (sondy, testy); puste – stan gry.
static var sample: Array[Dictionary] = []
static var _rimmed := {}  # ikona z obrysem: id, rozmiar, kolor → Texture2D


static func list() -> Array[Dictionary]:
	if not sample.is_empty():
		return sample
	var out: Array[Dictionary] = []
	if not Run.is_alive or Run.counter == null or Run.effects == null:
		return out
	var active := {}  # źródło żetonu → ile działa
	for c: Dictionary in Run.effects.active_chips():
		active[str(c["source"])] = int(active.get(str(c["source"]), 0)) + 1
	for it: Dictionary in DB.counter_items:
		var id := StringName(str(it.get("id", "")))
		var life := LIFE_TYPES.has(str((it.get("effect", {}) as Dictionary).get("type", "")))
		var n := int(Run.counter.uses.get(id, 0)) if life \
			else int(active.get(CounterSystem.SOURCE_PREFIX + String(id), 0))
		if n > 0:
			out.append(entry(it, n))
	return out


## Wpis towaru `it` w liczbie `n` sztuk (opis bez ceny: UI_GEAR_D_<ID>, a gdy go nie ma – opis ze Sklepu).
static func entry(it: Dictionary, n: int) -> Dictionary:
	var id := str(it.get("id", ""))
	var effect: Dictionary = it.get("effect", {})
	var key := "UI_GEAR_D_%s" % id.to_upper()
	if String(TranslationServer.translate(key)) == key:
		key = str(it.get("desc_key", ""))
	var scope := str(effect.get("scope", "life" if LIFE_TYPES.has(str(effect.get("type", ""))) else ""))
	return {"id": id, "icon_id": str(it.get("icon_id", "")),
		"name": String(TranslationServer.translate(str(it.get("name_key", "")))),
		"desc": TextFmt.desc(key, it.get("desc_args", {}), it), "count": n,
		"limit": Run.counter.limit_of(StringName(id)) if Run.counter != null else 0, "scope": scope}


## „Na to piętro” / „do końca zlecenia”; "" – bez dopisku.
static func scope_text(it: Dictionary) -> String:
	var key := str(SCOPE_KEYS.get(str(it.get("scope", "")), ""))
	return String(TranslationServer.translate(key)) if key != "" else ""


## Dymek kafelka w Sklepie: nazwa, opis, zasięg działania, a przy towarze z limitem – ile z ilu.
static func tip(it: Dictionary, w: float) -> PanelContainer:
	var p := UiTip.panel()
	p.name = "Tip"
	var box := UiBits.vbox(6)
	box.add_child(UiTip.head(str(it["name"])))
	box.add_child(UiTip.text(str(it["desc"]), w))
	for t: String in [scope_text(it), _owned(it)]:
		if t != "":
			var l := UiTip.text(t)
			l.add_theme_color_override(&"font_color", Pal.SCAB)
			box.add_child(l)
	p.add_child(box)
	return p


static func _owned(it: Dictionary) -> String:
	if int(it.get("limit", 0)) <= 0:
		return ""
	return String(TranslationServer.translate("UI_GEAR_OWNED_FMT")).format({"n": it["count"], "max": it["limit"]})


## Sama ikona (bez płytki i tła) przycięta do treści i wpisana w `box`, z obrysem `w` px wokół kształtu – czyta się
## i na papierze, i na ciemnym tle Sklepu.
static func icon(id: StringName, box: Rect2, rim: Color, w: int) -> TextureRect:
	var full := UiAssets.texture(id, Vector2i(box.size))
	var src := PerkStrip.icon_src(id, full)
	var room := box.size - Vector2.ONE * w * 2.0
	var k := minf(1.0, minf(room.x / src.size.x, room.y / src.size.y))
	var px := Vector2i((full.get_size() * k).round())
	var key := "%s@%dx%d:%s:%d" % [id, px.x, px.y, rim.to_html(), w]
	if not _rimmed.has(key):
		var part := Rect2i(Rect2((src.position * k).floor(), (src.size * k).ceil()))
		_rimmed[key] = _rim_art(LevelPaper.scaled(id, px).get_image(), part, rim, w)
	var tex: Texture2D = _rimmed[key]
	return LevelPaper.art(tex, Rect2((box.get_center() - tex.get_size() * 0.5).round(), tex.get_size()))


## Wycinek `part` z obrysem `w` px w kolorze `rim`; ikona z własnym ciemnym konturem nie dostaje drugiego.
static func _rim_art(img: Image, part: Rect2i, rim: Color, w: int) -> Texture2D:
	var art := img.get_region(part)
	art.convert(Image.FORMAT_RGBA8)
	var whole := Rect2i(Vector2i.ZERO, art.get_size())
	if _dark_edge(art):
		return ImageTexture.create_from_image(art)
	var shape := art.duplicate() as Image
	for y in whole.size.y:
		for x in whole.size.x:
			shape.set_pixel(x, y, Color(rim, art.get_pixel(x, y).a))
	var out := Image.create_empty(whole.size.x + w * 2, whole.size.y + w * 2, false, Image.FORMAT_RGBA8)
	for dy in range(-w, w + 1):
		for dx in range(-w, w + 1):
			if absi(dx) + absi(dy) <= w:
				out.blend_rect(shape, whole, Vector2i(w + dx, w + dy))
	out.blend_rect(art, whole, Vector2i(w, w))
	return ImageTexture.create_from_image(out)


## Czy brzeg kształtu jest już ciemny (średnia jasność pikseli przy przezroczystości).
static func _dark_edge(art: Image) -> bool:
	var sum := 0.0
	var n := 0
	var whole := Rect2i(Vector2i.ZERO, art.get_size())
	for y in whole.size.y:
		for x in whole.size.x:
			var c := art.get_pixel(x, y)
			if c.a < 0.6:
				continue
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var q := Vector2i(x, y) + d
				if not whole.has_point(q) or art.get_pixelv(q).a < 0.3:
					sum += c.get_luminance()
					n += 1
					break
	return n > 0 and sum / n < EDGE_DARK
