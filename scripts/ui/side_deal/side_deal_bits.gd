# Wspólne klocki oferty obcej korporacji (scripts/ui/side_deal/): grafiki firmy po id, klatki taśm, kwestie
# przedstawiciela, zapis liczb. Tylko wygląd – nic nie liczy i nie losuje (kwestia wynika z numeru piętra i umów).
extends RefCounted

const ART := {"nimbus": "heaven", "sulphur": "hell"}
const ACCENT := {"nimbus": Pal.VOLT_DARK, "sulphur": Pal.SCAB}
const LINES := 3  # wersji każdej kwestii (SIDE_<FIRMA>_<RODZAJ>_1…3)
const POLITE := 0  # klatki portretu
const UPSET := 1

static var _frames: Dictionary = {}


## Id grafiki firmy: `booth` | `rep` | `paper` | `seal`.
static func art(firm: String, what: String) -> StringName:
	return StringName("deal_%s_%s" % [ART.get(firm, "heaven"), what])


static func accent(firm: String) -> Color:
	return ACCENT.get(firm, Pal.SCAB)


## Jedna klatka taśmy poziomej (rozmiar klatki z manifestu).
static func frame(id: StringName, i: int) -> Texture2D:
	var key := "%s#%d" % [id, i]
	if not _frames.has(key):
		var px := Vector2(UiAssets.frame_size(id, Vector2i(64, 64)))
		var a := AtlasTexture.new()
		a.atlas = UiAssets.texture(id, Vector2i(px))
		a.region = Rect2(Vector2(px.x * i, 0), px)
		_frames[key] = a
	return _frames[key]


static func line(firm: String, what: String, n: int) -> String:
	return text("SIDE_%s_%s_%d" % [firm.to_upper(), what, posmod(n, LINES) + 1])


static func text(key: String, args: Dictionary = {}) -> String:
	return String(TranslationServer.translate(key)).format(args)


## Szansa 0–1 jako procent z jednym miejscem po przecinku („1,4”).
static func chance(v: float) -> String:
	var s := "%.1f" % (v * 100.0)
	return s.replace(".", ",") if TranslationServer.get_locale().begins_with("pl") else s


static func risk(pct: float) -> String:
	return text("SIDE_UI_RISK_FMT", {"pct": roundi(pct)})


static func chance_change(d: Dictionary) -> String:
	return text("SIDE_UI_CHANCE_FMT", {"a": chance(float(d["chance_before"])), "b": chance(float(d["chance_after"]))})


## Pismo maszynowe w polu `r`: zawijane, zmniejszane do `low`, aż się zmieści.
static func typed(s: String, px: int, col: Color, r: Rect2, bold := false, low := 15) -> Label:
	var l := LevelPaper.ink("", px, col, r)  # tekst po zawijaniu, inaczej rozpycha pole
	l.uppercase = false
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override(&"line_spacing", 0)
	var f := DocFont.apply(l, px, bold)
	while px > low and f.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, r.size.x, px).y > r.size.y:
		px -= 1
	l.add_theme_font_size_override(&"font_size", px)
	l.text = s
	l.size = r.size
	return l
