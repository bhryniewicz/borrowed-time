# Zapowiedź bossa przed startem (28.12.2026, dla każdego bossa z umiejętnością): wąski pasek pod przyciskiem startu
# (StartButton) – nazwa i ikony umiejętności – więc nie zasłania pułapek, wejść ani dzwonów. Najechanie otwiera
# kartkę ze zdaniami
# `run.phase.boss.ability.preview` (ikona + zdanie), zjechanie zamyka, klik ją przypina do następnego kliknięcia
# gdziekolwiek. Kartka wisi nad automatem w prawym panelu, powyżej zegara (28.12.2026: w sali zawsze coś zasłaniała).
# Znika w walce, w innych fazach i podczas wskazywania miejsca pod Maszynę. Tworzy ją _hub.gd, dziecko PhaseHud.
extends PanelContainer

const PHASES: Array[String] = ["prep_start", "break", "horde_ready"]
const TOP_GAP := 6.0  # pod przyciskiem startu
const SHEET_X := 24.0  # kartka od brzegów panelu
const SHEET_Y := 66.0  # pod przyciskiem menu
const SHEET_END := 596.0  # nad tabliczką czasu
const SHEET_PAD := Vector4(16, 10, 16, 12)
const ICON := 28.0
const PAD := Vector4(14, 5, 14, 5)
const NAME_FMT := "UI_BOSS_%s_NAME"

var _hub: Control
var _sig := ""
var _pinned := false
var _open := false
var _slim := Rect2()
var _sheet := PanelContainer.new()
var _name := UiBits.label("", &"LabelTitle", Pal.ALARM)
var _body := UiBits.vbox(7)
var _icons := UiBits.hbox(8)
var _title := UiBits.label("", &"LabelTitle", Pal.ALARM)
var _sign := UiBits.label("", &"LabelTitle", Pal.BONE_SHADE)


func setup(hub: Control) -> void:
	_hub = hub
	name = "BossPreview"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_theme_stylebox_override(&"panel", SchemBits.flat(Pal.VOID_2, 3, PAD, Pal.SCAB))
	_title.uppercase = true
	var head := UiBits.hbox(14)
	head.alignment = BoxContainer.ALIGNMENT_BEGIN
	head.add_child(_sign)
	head.add_child(_title)
	head.add_child(_icons)
	add_child(head)
	_sheet.name = "BossPreviewSheet"
	_sheet.visible = false
	_sheet.add_theme_stylebox_override(&"panel", SchemBits.flat(Pal.VOID_2, 3, SHEET_PAD, Pal.SCAB))
	_name.uppercase = true
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var col := UiBits.vbox(8)
	col.add_child(_name)
	col.add_child(_body)
	_sheet.add_child(col)
	var cellar := _hub.get_tree().root.find_child("Cellar", true, false)
	var top := cellar.get_node_or_null(^"TopLayer") if cellar != null else null
	if top == null:
		add_child(_sheet)
		_sheet.top_level = true
		return
	top.add_child(_sheet)
	top.move_child(_sheet, 0)  # pod ekranami pełnego pola


func _exit_tree() -> void:
	if is_instance_valid(_sheet):
		_sheet.queue_free()


## Rozwinięta do zdań (testy).
func is_open() -> bool:
	return _open


func update(snap: Dictionary) -> void:
	var phase: Dictionary = snap.get("phase", {})
	var ability: Dictionary = (phase.get("boss", {}) as Dictionary).get("ability", {})
	var rows: Array = ability.get("preview", [])
	var was := visible
	visible = not rows.is_empty() and str(phase.get("phase", "")) in PHASES and not _placing()
	if not visible:
		_pinned = false
		_open = false
		_sheet.visible = false
		return
	_open = _pinned or was and get_global_rect().has_point(get_global_mouse_position()) and _on_top()
	var sig := "%s%s%s" % [JSON.stringify(rows), TranslationServer.get_locale(), _open]
	if sig != _sig:
		_sig = sig
		_build(str(ability["id"]), rows)
	position = Vector2(roundf((_hub.hud.size.x - size.x) * 0.5), roundf(_hub.hud.start_keep() + TOP_GAP))
	_slim = get_global_rect()
	_sheet.visible = _open
	if _open:
		_place_sheet()


## Kartka nad automatem: szerokość panelu, środek między menu a zegarem.
func _place_sheet() -> void:
	var panel := _sheet_field()
	_sheet.size = Vector2(panel.size.x, 0)
	_sheet.global_position = Vector2(panel.position.x, minf(panel.position.y, panel.end.y - _sheet.size.y)).round()


func _sheet_field() -> Rect2:
	var vp := get_viewport_rect().size
	var w := float(SidePanelJ4.frame_width())
	return Rect2(vp.x - w + SHEET_X, SHEET_Y, w - SHEET_X * 2.0, SHEET_END - SHEET_Y)


## Miejsce otwartej kartki (ekran, testy).
func sheet_rect() -> Rect2:
	return _sheet.get_global_rect()


## Miejsce paska (ekran): znaki przy wejściach go omijają.
func slim_rect() -> Rect2:
	return _slim


## Kursor jest nad paskiem, a nie nad oknem, które go przykrywa.
func _on_top() -> bool:
	var at := get_viewport().gui_get_hovered_control()
	return at == self or at != null and is_ancestor_of(at)


func _placing() -> bool:
	var cellar := _hub.get_tree().root.find_child("Cellar", true, false)
	var nests := cellar.get_node_or_null(^"Nests") if cellar != null else null
	return nests != null and bool(nests.get(&"mode").active())


func _build(id: String, rows: Array) -> void:
	_title.text = tr(NAME_FMT % id.to_upper())
	_sign.text = "-" if _open else "+"
	_name.text = _title.text
	UiBits.clear(_body)
	UiBits.clear(_icons)
	for row: Dictionary in rows:
		var icon := UiAssets.boxed(StringName(str(row["icon"])), Vector2(ICON, ICON))
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_icons.add_child(icon)
		_body.add_child(_line(row))
	reset_size()


func _line(row: Dictionary) -> Control:
	var line := UiBits.hbox(10)
	var icon := UiAssets.boxed(StringName(str(row["icon"])), Vector2(ICON, ICON))
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	line.add_child(icon)
	var text := UiBits.label(tr(str(row["text_key"])).format(whole(row["args"])), &"LabelBody", Pal.BONE)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = _sheet_field().size.x - SHEET_PAD.x - SHEET_PAD.z - ICON - 10.0
	text.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	line.add_child(text)
	return line


## Liczby z JSON bez „.0”.
static func whole(args: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in args:
		var v: Variant = args[k]
		out[k] = int(v) if v is float and is_equal_approx(v, roundf(v)) else v
	return out


func _gui_input(e: InputEvent) -> void:
	var b := e as InputEventMouseButton
	if b != null and b.pressed and b.button_index == MOUSE_BUTTON_LEFT:
		_pinned = not _pinned
		accept_event()


## Przypięta kartka zasłania automat: klik gdziekolwiek indziej ją zdejmuje i działa jak zwykle.
func _input(e: InputEvent) -> void:
	var b := e as InputEventMouseButton
	if _pinned and b != null and b.pressed and not get_global_rect().has_point(b.position):
		_pinned = false
