# LevelOrderForm – druk zlecenia jednego poziomu trudności (wybór poziomu, krok 2; uwagi autora 23.12.2026). Papier,
# bordowy pasek i przerywane pole pieczątki jak na pozostałych drukach UNDEVIL INC. (`level_order_sheet`,
# art/v3/gen_level_orders.py): firma, `ZLECENIE <Krąg>-<poziom>` i kropki poziomu (n z 3, puste = sam obrys). Pod
# paskiem zdjęcie na ponad połowę druku (kadr mini artu Kręgu – pole `crops` wpisu `circle_art_N`; na trudniejszych
# poziomach coraz mocniej czerwony) o obszarpanych brzegach: `level_photo_edge_N` leży na zdjęciu i zakrywa je
# papierem druku aż do linii rozdarcia. Niżej nazwa, jedno zdanie, najlepszy czas zamknięcia i pole pieczątki –
# odcisk `undevil_stamp` tylko na zaliczonym poziomie. Pismo: krój dokumentów (DocFont).
# Klik = od razu start (`picked`); przycisku nie ma. Zablokowany: sam pusty formularz (LevelOrderBlank), przyciemniony
# – bez rekordu i pola pieczątki, bez zdjęcia, nazwy i opisu; kłódka na środku druku, warunek w dymku po wskazaniu,
# klik szarpie kłódką. Góra i dół papieru są wyrwane, na każdym poziomie inaczej (SHEETS).
# Wskazanie ustawia ekran (`point`), wygląd wg `hover_style`:
#   1 – druk unosi się, cień pod nim rośnie, pozostałe otwarte przygasają,
#   2 – druki leżą lekko krzywo; wskazany wysuwa się do góry, prostuje, a jego pasek zapala się jaśniejszym bordo.
# `reveal` – pierwszy raz po odblokowaniu: druk wypełnia się na oczach gracza (LevelOrderReveal).
# Dane: wpis `levels.circles[].levels[]`.
class_name LevelOrderForm
extends Control

signal picked(level: int)
signal hovered(level: int, on: bool)

const SIZE := Vector2(540, 812)
const SHEETS: Array[StringName] = [&"level_order_sheet", &"level_order_sheet_2", &"level_order_sheet_3"]
const X := 36.0
const W := 474.0
const BAND := Rect2(28, 22, 490, 27)  # pasek nagłówka na papierze (gen_level_orders.py: sheet)
const PHOTO := Rect2(28, 64, 490, 404)
const EDGE_M := 8.0  # margines grafiki brzegu wokół zdjęcia
const TITLE_Y := 476.0
const TITLE_MIN_PX := 32
const DESC_Y := 536.0
const DESC_H := 62.0
const FOOT := Rect2(0, 606, 540, 206)  # kreska i pole pieczątki (gen_level_orders.py)
const FOOT_Y := 638.0  # kreska stopki na papierze: y = 612
const STAMP := Rect2(278, 636, 208, 118)  # przerywane pole na papierze (gen_level_orders.py)
const STAMP_PAD := 7.0
const STAMP_DEG := -6.0
const DOT := 14.0
const DOT_GAP := 6.0
const ACCENT: Array[float] = [0.0, 0.42, 0.85]  # zabarwienie zdjęcia na poziomach 1–3
const ACCENT_SHADER := preload("res://shaders/level_photo_accent.gdshader")
const ACCENT_S := 0.35  # po namalowaniu czerwień wsiąka w zdjęcie
const LOCKED_DIM := 0.45  # zablokowany druk przyciemniony, na nim ciemna kłódka (autor 22.12.2026)
const LOCK_DIM := 0.74
const LOCK := 168.0  # `level_glyph_locked` ×LOCK_K – spina cały druk, nie samo zdjęcie
const LOCK_K := 2.0
const TIP_W := 380.0
const SHADOW_A := 0.6
const MOVE_S := 0.14
## Warianty wskazania: uniesienie, cień (spoczynek / wskazany), przygaszenie (spoczynek / gdy wskazany inny), obroty.
const STYLES: Dictionary = {
	1: {"lift": 14.0, "shadow": Vector2(8, 10), "shadow_up": Vector2(14, 28), "idle": 0.0, "muted": 0.22,
		"tilt": [0.0, 0.0, 0.0], "band": 0.0},
	2: {"lift": 34.0, "shadow": Vector2(8, 10), "shadow_up": Vector2(8, 14), "idle": 0.0, "muted": 0.24,
		"tilt": [-1.0, 0.8, -0.7], "band": 0.85},
}
## Pismo pod zdjęciem: rozmiar, krój gruby, korekta wiersza w pionie.
const TYPE: Dictionary = {
	"title": {"px": 50, "bold": false, "dy": 7.0},
	"text": {"px": 23, "bold": false, "dy": 1.0},
	"note": {"px": 26, "bold": true, "dy": 0.0},
	"time": {"px": 58, "bold": true, "dy": 7.0},
}
const TEXT_LEAD := 2

static var hover_style := 1

var level := 1
var locked := false
var closed := false
var art_id: StringName = &""
var photo: TextureRect
var ground: ColorRect  # ciemne podłoże zdjęcia
var lock: TextureRect
var texts: Array[Label] = []  # to, co wypisuje maszyna: nazwa, opis, rekord
var blank_photo: LevelOrderBlank
var blank_lines: LevelOrderBlank
var _body: Control
var _shadow: TextureRect
var _sheet: Control
var _edge: TextureRect  # obszarpany brzeg zdjęcia – nad zdjęciem, malowaniem i pustym polem
var _band: ColorRect
var _tip: Control
var _filling := false  # wypełnia się – bez przygaszania, choć wskazany jest inny druk
var _lit := false
var _muted := false
var _tw: Tween


## `lv` – {level, name_key, desc_key, state, unlock_why, best_time_s}.
func setup(circle: int, p_art_id: StringName, lv: Dictionary) -> void:
	level = int(lv.get("level", 1))
	var state := str(lv.get("state", "locked"))
	locked = state == "locked"
	closed = state == "closed"
	name = "Order_%d" % level
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_ARROW if locked else Control.CURSOR_POINTING_HAND
	_body = _layer(self)
	_body.pivot_offset = SIZE * 0.5
	var paper := UiAssets.texture(SHEETS[clampi(level, 1, SHEETS.size()) - 1], Vector2i(SIZE))
	_shadow = LevelPaper.art(paper, Rect2(Vector2.ZERO, SIZE))
	_shadow.modulate = Color(Pal.VOID, SHADOW_A)
	_body.add_child(_shadow)
	_sheet = _layer(_body)
	if float((STYLES[hover_style]["tilt"] as Array)[0]) != 0.0:
		_sheet.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # przekrzywione napisy bez schodków
	_sheet.add_child(LevelPaper.art(paper, Rect2(Vector2.ZERO, SIZE)))
	_fill_head(circle)
	if not locked:
		_sheet.add_child(LevelPaper.art(UiAssets.texture(&"level_order_foot", Vector2i(FOOT.size)), FOOT))
		_put(tr("UI_LEVEL_BEST"), "note", Pal.VOID, Rect2(X, FOOT_Y, STAMP.position.x - X - 8.0, 30))
	var edge_r := PHOTO.grow(EDGE_M)
	_edge = LevelPaper.art(UiAssets.texture(StringName("level_photo_edge_%d" % level), Vector2i(edge_r.size)), edge_r)
	_edge.name = "PhotoEdge"
	_sheet.add_child(_edge)
	if locked:
		_add_blanks()
		_add_lock()
		_tip = LevelPaper.tip(LevelPaper.why(lv.get("unlock_why", {})), TIP_W)
		_tip.position = Vector2((SIZE.x - TIP_W) * 0.5, (SIZE.y + LOCK) * 0.5 + 16)
		_body.add_child(_tip)
	else:
		_fill_photo(p_art_id)
		_fill_text(lv)
	mouse_entered.connect(func() -> void: hovered.emit(level, true))
	mouse_exited.connect(func() -> void: hovered.emit(level, false))
	_apply(false)


## Wskazanie: `lit` – ten druk, `muted` – inny (ten przygasa).
func point(lit: bool, muted: bool) -> void:
	if lit == _lit and muted == _muted:
		return
	if lit and not _lit and not locked:
		AudioHub.play("ui_hover")
	_lit = lit
	_muted = muted
	if _tip != null:
		_tip.visible = lit
	_apply(true)


## Pierwszy raz odblokowany: po `delay_s` druk wypełnia się z pustego formularza; `with_lock` – najpierw spada kłódka.
func reveal(delay_s: float, with_lock: bool) -> void:
	_filling = true
	_apply(false)
	_add_blanks()
	photo.visible = false
	if with_lock:
		_add_lock()
	var r := LevelOrderReveal.new(self)
	add_child(r)
	r.start(delay_s, with_lock)


func revealing() -> bool:
	return _reveal() != null


## Od razu gotowy druk.
func skip_reveal() -> void:
	if revealing():
		_reveal().skip()


func _reveal() -> LevelOrderReveal:
	for c in get_children():
		if c is LevelOrderReveal and not c.is_queued_for_deletion():
			return c
	return null


## Czerwień poziomu wsiąka w namalowane zdjęcie.
func soak() -> void:
	create_tween().tween_property(photo.material, "shader_parameter/amount", _accent(), ACCENT_S)


## Stan po odsłonięciu (też pominiętym): bez pustych pól i kłódki.
func settle() -> void:
	for c: CanvasItem in [blank_photo, blank_lines, lock]:
		if c != null:
			c.queue_free()
	blank_photo = null
	blank_lines = null
	lock = null
	photo.visible = true
	photo.modulate.a = 1.0
	ground.modulate.a = 1.0
	soak()
	_filling = false
	_apply(true)


func _accent() -> float:
	return ACCENT[clampi(level - 1, 0, ACCENT.size() - 1)]


func _layer(parent: Node) -> Control:
	var c := Control.new()
	c.size = SIZE
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


# --- treść druku ---

func _fill_head(circle: int) -> void:
	_band = LevelPaper.rect(BAND, Color(Pal.BLOOD, 0.0))
	_sheet.add_child(_band)
	var dots_w := 3.0 * DOT + 2.0 * DOT_GAP
	_head(tr("UI_FORM_COMPANY"), Pal.BONE, W, HORIZONTAL_ALIGNMENT_LEFT)
	_head(tr("UI_LEVEL_ORDER_FMT").format({"circle": circle, "level": level}), Pal.BONE, W - dots_w - 14.0,
		HORIZONTAL_ALIGNMENT_RIGHT)
	var dots := _layer(_sheet)
	dots.name = "Dots"
	dots.draw.connect(func() -> void:
		for k in 3:
			var at := Vector2(X + W - dots_w + k * (DOT + DOT_GAP), BAND.get_center().y - DOT * 0.5).floor()
			_draw_dot(dots, at, k < level))


func _head(text: String, col: Color, w: float, align: HorizontalAlignment) -> void:
	var l := LevelPaper.ink(text, 16, col, Rect2(X, 23, w, 24), align)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sheet.add_child(l)


## Pikselowa kropka na siatce 2 px: obrys zawsze, środek tylko pełnej.
static func _draw_dot(ci: CanvasItem, at: Vector2, full: bool) -> void:
	var s := DOT - 4.0
	for r: Rect2 in [Rect2(2, 0, s, 2), Rect2(2, DOT - 2, s, 2), Rect2(0, 2, 2, s), Rect2(DOT - 2, 2, 2, s)]:
		ci.draw_rect(Rect2(at + r.position, r.size), Pal.BONE)
	if full:
		ci.draw_rect(Rect2(at + Vector2(2, 2), Vector2(s, s)), Pal.BONE)


func _fill_photo(p_art_id: StringName) -> void:
	art_id = p_art_id
	ground = LevelPaper.rect(PHOTO, Pal.VOID)
	_under_edge(ground)
	var crops: Array = UiAssets.entry(art_id).get("crops", [])
	var crop: Array = crops[level - 1] if level <= crops.size() else [0.5, 0.5, 1.0]
	photo = LevelPaper.art(LevelPaper.cropped(art_id, crop, Vector2i(PHOTO.size)), PHOTO)
	photo.name = "Photo"
	var mat := ShaderMaterial.new()
	mat.shader = ACCENT_SHADER
	mat.set_shader_parameter(&"amount", _accent())
	mat.set_shader_parameter(&"tint", Pal.BLOOD)
	photo.material = mat
	_under_edge(photo)


## Dokłada węzeł pod obszarpany brzeg zdjęcia.
func _under_edge(c: Control) -> void:
	_sheet.add_child(c)
	_sheet.move_child(c, _edge.get_index())


## Nazwa, zdanie, najlepszy czas zamknięcia (0 – poziom jeszcze niezaliczony) i odcisk w polu pieczątki.
func _fill_text(lv: Dictionary) -> void:
	texts = [
		_put(tr(str(lv.get("name_key", ""))), "title", Pal.INK, Rect2(X, TITLE_Y, W, 58)),
		_put(tr(str(lv.get("desc_key", ""))), "text", Pal.SCAB_DEEP, Rect2(X, DESC_Y, W, DESC_H)),
		_put(_best_text(float(lv.get("best_time_s", 0.0))), "time", Pal.INK, Rect2(X, FOOT_Y + 36.0, 236, 66)),
	]
	if closed:
		var st := LevelPaper.stamp(STAMP.grow(-STAMP_PAD), STAMP_DEG)
		st.name = "Stamp"
		_sheet.add_child(st)


## Pieczęć zaliczonego poziomu; brak – null.
func done_stamp() -> CanvasItem:
	return _sheet.get_node_or_null(^"Stamp") as CanvasItem


## Świeży odcisk w polu pieczęci, przesunięty o `off` i przekręcony (LevelEnterStamp przy starcie poziomu).
func add_imprint(off: Vector2, deg: float) -> TextureRect:
	var box := STAMP.grow(-STAMP_PAD)
	var t := LevelPaper.stamp(Rect2(box.position + off, box.size), deg)
	t.name = "Imprint"
	_sheet.add_child(t)
	return t


## Przesunięcie druku względem jego miejsca (uniesienie po wskazaniu).
func lift() -> Vector2:
	return _body.position


static func _best_text(best_s: float) -> String:
	return Hourglass.format_seconds(int(best_s)) if best_s > 0.0 else "—"


## Pusty formularz: miejsce na zdjęcie, linia na nazwę, dwie na opis i (gdy druk nie jest zablokowany) jedna na rekord.
func _add_blanks() -> void:
	blank_photo = LevelOrderBlank.photo(PHOTO)
	_under_edge(blank_photo)
	var rows: Array[Rect2] = [Rect2(X, TITLE_Y + 46, W, 0), Rect2(X, DESC_Y + 24, W, 0), Rect2(X, DESC_Y + 52, W, 0)]
	if not locked:
		rows.append(Rect2(X, FOOT_Y + 90, 208, 0))
	blank_lines = LevelOrderBlank.lines(rows)
	_sheet.add_child(blank_lines)


## Kłódka na środku całego druku.
func _add_lock() -> void:
	lock = LevelPaper.art(UiAssets.texture(&"level_glyph_locked", Vector2i(84, 84)),
		Rect2((SIZE - Vector2.ONE * LOCK) * 0.5, Vector2.ONE * LOCK))
	lock.name = "Lock"
	lock.modulate = LevelPaper.shade(LOCK_DIM)
	lock.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lock.pivot_offset = lock.size * 0.5
	_body.add_child(lock)


## Napis krojem dokumentów; `role` – wpis TYPE. Zdanie (text) się zawija, reszta to jeden wiersz zwężany do pola.
func _put(text: String, role: String, col: Color, r: Rect2) -> Label:
	var st: Dictionary = TYPE[role]
	var px := int(st["px"])
	r.position.y += float(st["dy"])
	var l := LevelPaper.body(text, col, r) if role == "text" else LevelPaper.ink(text, px, col, r)
	var f := DocFont.apply(l, px, bool(st["bold"]))
	l.add_theme_constant_override(&"line_spacing", TEXT_LEAD)
	if role != "text":
		while px > TITLE_MIN_PX and f.get_string_size(text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > r.size.x:
			px -= 2
		l.add_theme_font_size_override(&"font_size", px)
	_sheet.add_child(l)
	return l


# --- stany ---

func _apply(animate: bool) -> void:
	var st: Dictionary = STYLES[hover_style]
	var up := _lit and not locked
	var calm := Settings.reduce_motion
	var dim: float = 0.0 if up or _filling else (st["muted"] if _muted else st["idle"])
	if locked and not _filling:
		dim = LOCKED_DIM
	var goal := {
		"_body:position:y": -float(st["lift"]) if up and not calm else 0.0,
		"_body:rotation": 0.0 if up or calm else deg_to_rad(float(st["tilt"][(level - 1) % 3])),
		"_shadow:position": st["shadow_up"] if up and not calm else st["shadow"],
		"_sheet:modulate": LevelPaper.shade(dim),
		"_band:color:a": float(st["band"]) if up else 0.0,
	}
	if _tw != null:
		_tw.kill()
	var tween := animate and not calm and is_inside_tree()
	if tween:
		_tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for key: String in goal:
		var node: Control = get(key.get_slice(":", 0))
		var prop := key.substr(key.find(":") + 1)
		if tween:
			_tw.tween_property(node, prop, goal[key], MOVE_S)
		else:
			node.set_indexed(prop, goal[key])


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if not mb.double_click:  # drugi klik po otwarciu teczki nie startuje poziomu
		activate()


## Wybór druku; zablokowany – odmowa.
func activate() -> void:
	if locked:
		LevelPaper.jolt(lock)
	else:
		picked.emit(level)
