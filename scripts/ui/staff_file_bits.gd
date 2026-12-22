# StaffFileBits – wspólne klocki ekranu AKTA PRACOWNIKA (scar_tree_screen.gd): etykiety na papierze, nazwy gałęzi
# i teksty wiersza ze snapshotu `scar_tree` (opis z liczbami, warunek „NAJPIERW: …”). Tylko formatowanie – nic nie
# liczy zasad.
class_name StaffFileBits
extends RefCounted

## Najwyżej tyle utajnionych wpisów naraz w jednym dziale.
const MAX_VEILED := 2
const SHADOW_A := 0.6  # cień jak pod drukami poziomów
const BODY_PX := 26
const BODY_LEAD := 2
const BODY_WEIGHT := 0.32  # opisy odbite mocniej niż w DocFont – czytelne z daleka

static var _body_font: FontVariation


static func silk(text: String, px: int, col: Color) -> Label:
	var l := UiBits.label(text, &"LabelPlaque", col)
	l.add_theme_font_size_override(&"font_size", px)
	l.uppercase = true
	return l


## Pismo maszynowe druków firmy (DocFont); `bold` – nazwy i liczby.
static func typed(text: String, px: int, col: Color, bold := false) -> Label:
	var l := UiBits.label(text, &"LabelBody", col)
	typeset(l, px, bold)
	return l


## Krój i rozmiar etykiety: `bold` – tytuły i liczby, inaczej opis.
static func typeset(l: Label, px: int, bold := false) -> void:
	DocFont.apply(l, px, bold)
	if not bold:
		l.add_theme_font_override(&"font", body_font())


static func body_font() -> Font:
	if _body_font == null:
		_body_font = DocFont.REGULAR.duplicate() as FontVariation
		_body_font.variation_embolden = BODY_WEIGHT
	return _body_font


## Duża liczba jak na raporcie podsumowania.
static func number(col: Color) -> Label:
	var l := typed("", 58, col, true)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


## Napis w polu druku, wyśrodkowany w pionie.
static func put(parent: Control, l: Label, r: Rect2, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	l.position = r.position
	l.size = r.size
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


## Papier druku: ilustracja `id` z miękkim cieniem jak pod innymi drukami firmy.
static func paper(id: StringName, px: Vector2, shadow := true) -> Control:
	var c := Control.new()
	c.name = "Paper"
	c.size = px
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	c.draw.connect(func() -> void:
		var tex := UiAssets.texture(id, Vector2i(px))
		if shadow:
			c.draw_texture_rect(tex, Rect2(WorkForm.SHADOW, px), false, Color(Pal.VOID, SHADOW_A))
		c.draw_texture_rect(tex, Rect2(Vector2.ZERO, px), false))
	return c


## Bordowy pasek druku o szerokości `w`: firma po lewej (od `x`), symbol dokumentu po prawej.
static func band(parent: Control, w: float, form_no: String, x := WorkForm.TEXT_X) -> void:
	var r := Rect2(x, 23, w - x - WorkForm.TEXT_PAD_R, 24)
	put(parent, silk(TranslationServer.translate("UI_FORM_COMPANY"), 16, Pal.BONE), r)
	put(parent, silk(form_no, 16, Pal.BONE), r, HORIZONTAL_ALIGNMENT_RIGHT).name = "FormNo"


static func body(text: String, col: Color, w: float) -> Label:
	var l := typed(text, BODY_PX, col)
	l.add_theme_constant_override(&"line_spacing", BODY_LEAD)
	wrap_to(l, w)
	return l


## Dymek ekranu: tytuł, opis, drobna linia.
static func tip(title_text: String, text: String, foot: String, w: float) -> PanelContainer:
	var p := CharBits.box(Pal.VOID, Pal.INK, 3, 16)
	p.z_index = 25
	var col := UiBits.vbox(8)
	col.add_child(typed(title_text.to_upper(), 27, Pal.BONE, true))
	col.add_child(body(text, Pal.BONE_SHADE, w - 38.0))
	if foot != "":
		col.add_child(typed(foot, 21, Pal.FLESH))
	p.add_child(col)
	return p


static func wrap_to(l: Label, w: float) -> void:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.custom_minimum_size = Vector2(w, 0)


static func branch_name(branch: String) -> String:
	return TranslationServer.translate("UI_BRANCH_" + branch.to_upper())


static func title(n: Dictionary) -> String:
	return TranslationServer.translate(str(n.get("name_key", "")))


## Opis skutku z liczbami; Pakt – razem ze swoją stałą ceną.
static func effect(n: Dictionary) -> String:
	var args: Dictionary = n.get("desc_args", {})
	var t := CharBits.tr_key(str(n.get("desc_key", "")), args)
	if str(n.get("branch", "")) == "pact":
		var key := str(n.get("name_key", "")).trim_suffix("_NAME") + "_PRICE"
		var price := CharBits.tr_key(key, args)
		if price != key:
			t += " %s %s" % [TranslationServer.translate("UI_FILE_PACT_PRICE"), price]
	return t


static func locked(n: Dictionary) -> bool:
	return str(n.get("state", "locked")) == "locked"


## Co z działu widać (tajemnica): odsłonięte wpisy + najbliższe utajnione. Utajniony jest tylko wpis, którego
## poprzednik w dziale już widać – najwyżej MAX_VEILED naraz. Zwraca utajnione do pokazania.
static func veiled(ids: Array[String], nodes: Dictionary) -> Array[String]:
	var next: Array[String] = []
	for id in ids:
		if not locked(nodes[id]):
			continue
		if not _missing(nodes[id]).any(func(r: String) -> bool: return ids.has(r) and locked(nodes[r])):
			next.append(id)
	next.sort_custom(func(x: String, y: String) -> bool:
		return [_missing(nodes[x]).size(), ids.find(x)] < [_missing(nodes[y]).size(), ids.find(y)])
	return next.slice(0, MAX_VEILED)


static func _missing(n: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for r: Dictionary in n.get("requires", []):
		if not bool(r.get("carved", false)):
			out.append(str(r["perk"]))
	return out


## Brakujące wymagania (`nodes`: id → węzeł): {count, text `NAJPIERW: …`, list – to samo
## bez „NAJPIERW” (pod ramą BRAK UPRAWNIEŃ mówi to już pole pieczątki)}; {} gdy nic nie brakuje. Utajniony
## poprzednik nie zdradza nazwy – tylko swój dział (`OFIARY [?]`).
static func requirement(n: Dictionary, nodes: Dictionary) -> Dictionary:
	var miss: PackedStringArray = []
	for id in _missing(n):
		var r: Dictionary = nodes.get(id, {})
		var t := title(r)
		if locked(r):
			t = CharBits.tr_key("UI_FILE_HIDDEN_REQ_FMT", {"branch": branch_name(str(r.get("branch", "")))})
		if not miss.has(t):
			miss.append(t)
	if miss.is_empty():
		return {}
	var any := int(n.get("requires_any", 0))
	var text := CharBits.tr_key("UI_FILE_REQ_FMT", {"list": " + ".join(miss)}) if any <= 0 \
		else CharBits.tr_key("UI_FILE_REQ_ANY_FMT", {"n": any, "list": " / ".join(miss)})
	return {"count": miss.size() if any <= 0 else maxi(miss.size(), any), "text": text,
		"list": " + ".join(miss) if any <= 0 else text}


## Firmowe słowo zgody w pustym polu pieczątki – zależy od działu (`UI_FILE_ACT_<DZIAŁ>`), domyślnie `APPROVE`.
static func action_word(branch: String) -> String:
	var key := "UI_FILE_ACT_" + branch.to_upper()
	var t := str(TranslationServer.translate(key))
	return t if t != key else str(TranslationServer.translate("UI_FILE_ACT"))


## Opcja kupionego perka (dziś tylko Pakt Trzody: `HELPER · {class}`) z podpowiedzią klikania; "" – bez wyboru.
static func option_text(options: Array) -> String:
	for o: Dictionary in options:
		var cur := str((o.get("preview", {}) as Dictionary).get("current", ""))
		if cur == "":
			continue
		var fmt := "PERK_%s_OPTION_FMT" % str((o["params"] as Dictionary)["perk"]).to_upper()
		var who := str(TranslationServer.translate("HELPER_%s_NAME" % cur.to_upper()))
		return CharBits.tr_key(fmt, {"class": who}) + " · " + TranslationServer.translate("UI_PERK_OPTION_CHANGE")
	return TranslationServer.translate("UI_FILE_OPTION_PICK") if not options.is_empty() else ""
