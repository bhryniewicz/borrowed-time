# GearItems – co gracz ma przy sobie ze Sklepu, gotowe do pokazania (teczka, druk „Wykaz wyposażenia”, kafelki
# w Sklepie). Tylko czyta stan, nic nie liczy. Wpis: {id, icon_id, name, desc, count, limit, scope}.
# Przedmiot = towar z data/counter_items.json, który zostaje i działa:
#   - stały mod (`stat_mod`, Puszczanie Krwi): sztuki z `Run.counter.uses`, działa do końca zlecenia;
#   - Szał i Łaska: logika trzyma je jeszcze na czas – widać je, dopóki działa żeton (`chips`), bez pokazywania czasu;
#   - pole efektu `"scope": "floor"` (dziś nikt go nie ma) → dopisek „na to piętro”.
# Towary zużywane od razu (piasek, Dusze, pierścień) i kryształy (mają swoje miejsce w Alembiku) tu nie trafiają.
class_name GearItems
extends RefCounted

const LIFE_TYPES: Array[String] = ["stat_mod"]
const SCOPE_KEYS := {"floor": "UI_GEAR_SCOPE_FLOOR", "life": "UI_GEAR_SCOPE_LIFE"}

## Dane przykładowe (sondy, testy); puste – stan gry.
static var sample: Array[Dictionary] = []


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


## Dymek przedmiotu: nazwa, opis, zasięg działania, a przy towarze z limitem – ile z ilu.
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


## Ikona przycięta do treści i wpisana w `box` (bez migotania przy pomniejszeniu).
static func icon(id: StringName, box: Rect2) -> TextureRect:
	var full := UiAssets.texture(id, Vector2i(box.size))
	var src := PerkStrip.icon_src(id, full)
	var k := minf(1.0, minf(box.size.x / src.size.x, box.size.y / src.size.y))
	var tex := AtlasTexture.new()
	tex.atlas = LevelPaper.scaled(id, Vector2i((full.get_size() * k).round()))
	tex.region = Rect2((src.position * k).floor(), (src.size * k).ceil())
	var sz := tex.region.size
	return LevelPaper.art(tex, Rect2((box.get_center() - sz * 0.5).round(), sz))
