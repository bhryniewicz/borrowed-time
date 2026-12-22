# LevelOrderForm – druk zlecenia jednego poziomu trudności (wybór poziomu, krok 2; uwagi autora 22.12.2026). Papier i
# bordowy pasek jak na pozostałych drukach UNDEVIL INC. (`level_order_sheet`, art/v3/gen_level_orders.py): firma,
# `ZLECENIE <Krąg>-<poziom>` i kropki poziomu (n z 3, puste = sam obrys). Pod paskiem zdjęcie na ponad połowę druku
# (kadr mini artu Kręgu – pole `crops` wpisu `circle_art_N`; na trudniejszych poziomach coraz mocniej czerwony), nazwa,
# jedno zdanie, najlepszy czas zamknięcia i – na zaliczonym poziomie – mały odcisk `undevil_stamp`.
# Klik = od razu start (`picked`); przycisku nie ma. Zablokowany: ściemniony, kłódka na środku, warunek w dymku po
# wskazaniu, klik szarpie kłódką. Wskazanie ustawia ekran (`point`), wygląd wg `hover_style`:
#   1 – druk unosi się w pełnym świetle, cień pod nim rośnie, pozostałe przygasają,
#   2 – druki leżą lekko krzywo; wskazany wysuwa się do góry, prostuje, a jego pasek zapala się jaśniejszym bordo.
# `paint` – pierwsze wejście w Krąg: zdjęcie maluje się pędzlem. Dane: wpis `levels.circles[].levels[]`.
class_name LevelOrderForm
extends Control

signal picked(level: int)
signal hovered(level: int, on: bool)

const SIZE := Vector2(540, 790)
const X := 60.0
const W := 450.0
const BAND := Rect2(52, 22, 466, 27)  # pasek nagłówka na papierze (gen_work_form.py: Form)
const PHOTO := Rect2(56, 66, 458, 404)
const TITLE_Y := 484.0
const DESC_Y := 546.0
const FOOT_Y := 640.0
const STAMP := Rect2(308, 636, 200, 126)
const STAMP_DEG := -6.0
const DOT := 14.0
const DOT_GAP := 6.0
const ACCENT: Array[float] = [0.0, 0.42, 0.85]  # zabarwienie zdjęcia na poziomach 1–3
const ACCENT_SHADER := preload("res://shaders/level_photo_accent.gdshader")
const ACCENT_S := 0.35  # po namalowaniu czerwień wsiąka w zdjęcie
const LOCK := 84.0
const TIP_W := 380.0
const DIM_LOCKED := 0.62
const SHADOW_A := 0.6
const MOVE_S := 0.14
## Warianty wskazania: uniesienie, cień (spoczynek / wskazany), przygaszenie (spoczynek / gdy wskazany inny), obroty.
const STYLES: Dictionary = {
	1: {"lift": 14.0, "shadow": Vector2(8, 10), "shadow_up": Vector2(14, 28), "idle": 0.1, "muted": 0.36,
		"tilt": [0.0, 0.0, 0.0], "band": 0.0},
	2: {"lift": 34.0, "shadow": Vector2(8, 10), "shadow_up": Vector2(8, 14), "idle": 0.14, "muted": 0.24,
		"tilt": [-1.0, 0.8, -0.7], "band": 0.85},
}

static var hover_style := 1

var level := 1
var locked := false
var closed := false
var _art_id: StringName = &""
var _body: Control
var _shadow: TextureRect
var _sheet: Control
var _band: ColorRect
var _photo: TextureRect
var _lock: TextureRect
var _tip: Control
var _lit := false
var _muted := false
var _tw: Tween


## `lv` – {level, name_key, desc_key, state, unlock_why, best_time_s}.
func setup(circle: int, art_id: StringName, lv: Dictionary) -> void:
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
	var paper := UiAssets.texture(&"level_order_sheet", Vector2i(SIZE))
	_shadow = LevelPaper.art(paper, Rect2(Vector2.ZERO, SIZE))
	_shadow.modulate = Color(Pal.VOID, SHADOW_A)
	_body.add_child(_shadow)
	_sheet = _layer(_body)
	if float((STYLES[hover_style]["tilt"] as Array)[0]) != 0.0:
		_sheet.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # przekrzywione napisy bez schodków
	_sheet.add_child(LevelPaper.art(paper, Rect2(Vector2.ZERO, SIZE)))
	_fill_head(circle)
	_fill_photo(art_id)
	_put(tr(str(lv.get("name_key", ""))), 48, Pal.INK, TITLE_Y)
	_sheet.add_child(LevelPaper.body(tr(str(lv.get("desc_key", ""))), Pal.SCAB_DEEP, Rect2(X, DESC_Y, W, 60)))
	if locked:
		_fill_lock(lv.get("unlock_why", {}))
	else:
		_fill_foot(float(lv.get("best_time_s", 0.0)))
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


## Zdjęcie maluje się pędzlem po `delay_s`; do tego czasu – pusty grunt. Potem wsiąka w nie czerwień poziomu.
func paint(delay_s: float) -> void:
	_photo.visible = false
	(_photo.material as ShaderMaterial).set_shader_parameter(&"amount", 0.0)
	var tw := create_tween()
	tw.tween_callback(_paint_now).set_delay(0.0 if Settings.reduce_motion else delay_s)


func _paint_now() -> void:
	var stage := LevelPhotoPaint.new()
	stage.name = "Paint"
	stage.position = PHOTO.position
	stage.size = PHOTO.size
	_photo.add_sibling(stage)
	stage.finished.connect(_painted.bind(stage))
	stage.paint_photo(_art_id, _photo.texture)


func _painted(stage: Control) -> void:
	stage.queue_free()
	_photo.visible = true
	create_tween().tween_property(_photo.material, "shader_parameter/amount", _accent(), ACCENT_S)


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


func _fill_photo(art_id: StringName) -> void:
	_art_id = art_id
	_sheet.add_child(LevelPaper.rect(PHOTO.grow(4), Pal.VOID))
	var crops: Array = UiAssets.entry(art_id).get("crops", [])
	var crop: Array = crops[level - 1] if level <= crops.size() else [0.5, 0.5, 1.0]
	_photo = LevelPaper.art(LevelPaper.cropped(art_id, crop, Vector2i(PHOTO.size)), PHOTO)
	_photo.name = "Photo"
	var mat := ShaderMaterial.new()
	mat.shader = ACCENT_SHADER
	mat.set_shader_parameter(&"amount", _accent())
	mat.set_shader_parameter(&"tint", Pal.BLOOD)
	_photo.material = mat
	_sheet.add_child(_photo)


## Najlepszy czas zamknięcia (0 – poziom jeszcze niezaliczony) i odcisk na zaliczonym poziomie.
func _fill_foot(best_s: float) -> void:
	_put(tr("UI_LEVEL_BEST"), 16, Pal.SCAB, FOOT_Y)
	_put(Hourglass.format_seconds(int(best_s)) if best_s > 0.0 else "—", 48, Pal.VOID, FOOT_Y + 24.0)
	if closed:
		var st := LevelPaper.stamp(STAMP, STAMP_DEG)
		st.name = "Stamp"
		_sheet.add_child(st)


## Kłódka i dymek z warunkiem – w pełnym świetle nad ściemnionym papierem.
func _fill_lock(why: Dictionary) -> void:
	_lock = LevelPaper.art(UiAssets.texture(&"level_glyph_locked", Vector2i(84, 84)),
		Rect2((SIZE - Vector2.ONE * LOCK) * 0.5, Vector2.ONE * LOCK))
	_lock.name = "Lock"
	_lock.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_body.add_child(_lock)
	_tip = LevelPaper.tip(LevelPaper.why(why), TIP_W)
	_tip.position = Vector2((SIZE.x - TIP_W) * 0.5, (SIZE.y + LOCK) * 0.5 + 16)
	_body.add_child(_tip)


func _put(text: String, px: int, col: Color, y: float) -> void:
	_sheet.add_child(LevelPaper.ink(text, px, col, Rect2(X, y, W, px * 1.25)))


# --- stany ---

func _apply(animate: bool) -> void:
	var st: Dictionary = STYLES[hover_style]
	var up := _lit and not locked
	var calm := Settings.reduce_motion
	var dim: float = DIM_LOCKED if locked else (0.0 if up else (st["muted"] if _muted else st["idle"]))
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
		LevelPaper.jolt(_lock)
	else:
		picked.emit(level)
