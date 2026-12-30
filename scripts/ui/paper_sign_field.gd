# Pole na pieczątkę ze znakiem zamiast napisu (autor 29.12.2026): z lewej moneta (hazard), z prawej dłoń z monetami
# (biorę / płacę). Znak (`form_sign_*`, art/v3/three/paper_signs/) i kreski są wyblakłym czarnym nadrukiem;
# najechanie i fokus przyciemniają je do pełnej czerni – to cała reakcja, bez karteczek (nazwę akcji ma `word`
# i czytnik ekranu). Po wyborze pole gaśnie (bez myszy i fokusu) i czeka na odcisk (`use` + `imprint`).
# Dłoń (zwykła decyzja) podbija wszędzie firmową pieczątkę UNDEVIL; własny odcisk, zależny od wyniku rzutu, ma tylko
# moneta (autor 28.12.2026).
# Używają: premia na raporcie (SummaryGambleDrum), Zakład, Dział umów i złe eventy (scripts/ui/encounter/).
extends "res://scripts/ui/paper_stamp_field.gd"

const SIGN := Vector2(200, 140)  # proporcje znaku
const FIELD_H := 142.0  # wysokość pola: raport i Zakład, znak wszędzie tej samej wielkości
const PAD_Y := 14.0
const STAMP_PAD := 13.0
const FADED_A := 0.42  # wyblakły nadruk
const BLOCKED_A := 0.2  # nie wolno (np. bez zaznaczonej kary)
const GONE_A := 0.24  # znak pod odciskiem (razy FADED_A / BLOCKED_A)
const COIN := &"form_sign_all_or_nothing"
const HAND := &"form_sign_take"
const FIRM := &"undevil_stamp"

## Wskazane skądinąd (strzałka w stopce prowadzi do tej samej decyzji).
var hint := false:
	set(v):
		hint = v
		_ink()
var icon: TextureRect
var _sign := &""


func _init(r: Rect2, sign_id: StringName, key: String, why_box := Rect2(), why_px := 22) -> void:
	super(r, Rect2(Vector2.ZERO, r.size), RULE_MIN_PX, why_box, why_px)
	_sign = sign_id
	word.text = String(TranslationServer.translate(key))
	word.visible = false
	accessibility_name = word.text
	icon = _make_icon()
	icon.name = "Sign"
	add_child(icon)
	focus_entered.connect(_ink)
	focus_exited.connect(_ink)
	_fit_sign()
	_refresh()


func _make_icon() -> TextureRect:
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## Wybór między polami jednego druku: znak wybranego zostaje czarny, pozostałe bledną.
static func choose(fields: Array, picked: Control) -> void:
	for f: Control in fields:
		f.close(false)
	picked.modulate.a = 1.0
	picked.icon.self_modulate = Pal.VOID


func say(text: String) -> void:
	super(text)
	_fit_sign()


func stamp_room() -> Rect2:
	return Rect2(Vector2.ZERO, size).grow(-STAMP_PAD)


## Odcisk na to pole; domyślnie zwykła pieczątka firmy.
func use(id := FIRM) -> void:
	set_imprint(LevelPaper.stamp(stamp_room(), TILT, id))


func lit() -> bool:
	return super() or (hint and available())


func close(chosen: bool) -> void:
	_spent_a = OFF_A if chosen else 1.0
	super(chosen)
	icon.modulate.a = GONE_A if chosen else 1.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	_hover = false
	_ink()


func reopen() -> void:
	_spent_a = 1.0
	super()
	icon.modulate.a = 1.0
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL


## Znak na środku tego, co nad powodem odmowy.
func _fit_sign() -> void:
	if icon == null:
		return
	var h := rule.position.y if rule.text != "" else size.y
	var px := (SIGN * minf((h - PAD_Y * 2.0) / SIGN.y, (size.x - PAD * 2.0) / SIGN.x)).round()
	icon.texture = LevelPaper.scaled(_sign, Vector2i(px))
	icon.size = px
	icon.position = ((Vector2(size.x, h) - px) * 0.5).round()


func tone() -> Color:
	if lit():
		return Pal.VOID
	return Color(Pal.VOID, FADED_A if enabled else BLOCKED_A)


func _refresh() -> void:
	super()
	_ink()


func _point(on: bool) -> void:
	super(on)
	_ink()


func _ink() -> void:
	if icon != null:
		icon.self_modulate = tone()
	queue_redraw()


func _draw() -> void:
	_outline(LINE_W, Color(tone(), tone().a * _spent_a))
