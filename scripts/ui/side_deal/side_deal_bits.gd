# Wspólne klocki oferty obcej korporacji (scripts/ui/side_deal/): grafiki firmy po id, klatki taśm, kwestie
# przedstawiciela, zapis liczb. Tylko wygląd – nic nie liczy i nie losuje (kwestia wynika z numeru piętra i umów).
extends RefCounted

const ART := {"nimbus": "heaven", "sulphur": "hell"}
## Ilustracja świata firmy na cały ekran (autor 1.01.2027: niebo NIMB-u); przed nią stoi wycinana postać.
const SKY := {"nimbus": &"floor_sky_nimbus"}
## Ilustracja autora z postacią firmy (Bractwo: rogata postać za biurkiem) – bez wycinanej postaci na wierzchu.
## Kadr ekranu powiększony tak, żeby głowa i ręce stały w wolnej lewej części, a blat kończył się nad stopką.
const SCENE := {"sulphur": &"deal_hell_bg"}
const SCENE_AT := {"sulphur": Rect2(-237, -106, 2157, 1214)}
const ACCENT := {"nimbus": Pal.VOLT_DARK, "sulphur": Pal.SCAB}
const LINES := 3  # wersji każdej kwestii (SIDE_<FIRMA>_<RODZAJ>_1…3)
const POLITE := 0  # klatki portretu
const UPSET := 1
const HEAD_PX := 16  # nagłówek pola i pasek druku
const HEAD_H := 20.0
const TEXT_PX := 21
const BANDS := {"nimbus": Rect2(28, 16, 362, 20), "sulphur": Rect2(44, 18, 344, 20)}  # pasek na papierze firmy
const SIGN_CUT := {"nimbus": Rect2i(27, 8, 196, 222), "sulphur": Rect2i(41, 112, 198, 184)}  # odcisk bez pary
const SIGN_FRAME := 2

static var _frames: Dictionary = {}
static var _signs: Dictionary = {}


## Id grafiki firmy: `booth` | `rep` (tylko firma bez SCENE) | `paper` | `seal` | `door_leaf` | `door_frame`.
static func art(firm: String, what: String) -> StringName:
	return StringName("deal_%s_%s" % [ART.get(firm, "heaven"), what])


## Ilustracja firmy zakrywająca `r` bez zniekształcenia; null = firma jej nie ma.
static func sky(firm: String, r: Rect2) -> TextureRect:
	if not SKY.has(firm):
		return null
	var t := LevelPaper.art(UiAssets.texture(SKY[firm]), r)
	t.name = "Sky"
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	return t


## Ilustracja firmy z postacią w kadrze `r` (domyślnie kadr ekranu); null = firma jej nie ma.
static func scene(firm: String, r := Rect2()) -> TextureRect:
	if not SCENE.has(firm):
		return null
	var t := LevelPaper.art(UiAssets.texture(SCENE[firm]), r if r.has_area() else SCENE_AT[firm])
	t.name = "SceneBg"
	return t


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


## Znak firmy (gotowy odcisk pieczęci) wpisany w `box`, pomniejszony bez migotania.
static func sign_art(firm: String, box: Vector2i) -> Texture2D:
	var key := "%s@%s" % [firm, box]
	if not _signs.has(key):
		var cut: Rect2i = SIGN_CUT[firm]
		var id := art(firm, "seal")
		var img := UiAssets.texture(id).get_image()
		if img.is_compressed():
			img.decompress()
		cut.position.x += UiAssets.frame_size(id, Vector2i(64, 64)).x * SIGN_FRAME
		img = img.get_region(cut)
		img.convert(Image.FORMAT_RGBA8)
		var k := minf(float(box.x) / cut.size.x, float(box.y) / cut.size.y)
		img.resize(roundi(cut.size.x * k), roundi(cut.size.y * k), Image.INTERPOLATE_LANCZOS)
		_signs[key] = ImageTexture.create_from_image(img)
	return _signs[key]


## Pasek druku: z lewej wystawca, z prawej sam kod – nic więcej (jeden wzór dla wszystkich druków).
static func band(to: Control, who: String, code: String, r: Rect2) -> void:
	for h: Array in [[who, HORIZONTAL_ALIGNMENT_LEFT], [code, HORIZONTAL_ALIGNMENT_RIGHT]]:
		var l := LevelPaper.ink(h[0], HEAD_PX, Pal.BONE, r, h[1])
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		to.add_child(l)


## Pasek na papierze firmy; `no` – numer druku (0 = ulotka).
static func paper_head(to: Control, firm: String, no: int) -> void:
	var up := firm.to_upper()
	band(to, text("SIDE_%s_SHORT" % up), text("SIDE_%s_CODE_FMT" % up, {"n": no}), BANDS[firm])


## Pole druku: nagłówek w kolorze firmy i pod nim treść.
static func field(to: Control, r: Rect2, key: String, value: String, firm: String) -> void:
	to.add_child(LevelPaper.ink(text(key), HEAD_PX, accent(firm), Rect2(r.position, Vector2(r.size.x, HEAD_H))))
	to.add_child(typed(value, TEXT_PX, Pal.INK, Rect2(r.position + Vector2(0, HEAD_H + 1),
		r.size - Vector2(0, HEAD_H + 1))))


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
