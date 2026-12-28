# Zapowiedź bossa przed PLAY (28.12.2026, dla każdego bossa z umiejętnością): wąski pasek pod paskiem trasy – nazwa i
# ikony umiejętności – więc nie zasłania pułapek, wejść ani dzwonów. Najechanie rozwija kolumny zdań
# `run.phase.boss.ability.preview` (ikona + zdanie), zjechanie zwija, klik zostawia je rozwinięte. Znika w walce, w
# innych fazach i podczas wskazywania miejsca pod Maszynę. Tworzy ją _hub.gd, dziecko PhaseHud.
extends PanelContainer

const PHASES: Array[String] = ["prep_start", "break", "horde_ready"]
const CELL_W := 560.0  # szerokość zdania w jednej z dwóch kolumn
const TOP_GAP := 6.0  # pod paskiem trasy
const ONE_COL := 2  # do tylu wierszy jedna kolumna
const ICON := 28.0
const PAD := Vector4(14, 5, 14, 5)
const NAME_FMT := "UI_BOSS_%s_NAME"

var _hub: Control
var _sig := ""
var _pinned := false
var _open := false
var _slim := Rect2()
var _body := GridContainer.new()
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
	var col := UiBits.vbox(8)
	_title.uppercase = true
	var head := UiBits.hbox(14)
	head.alignment = BoxContainer.ALIGNMENT_BEGIN
	head.add_child(_sign)
	head.add_child(_title)
	head.add_child(_icons)
	col.add_child(head)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_theme_constant_override(&"h_separation", 26)
	_body.add_theme_constant_override(&"v_separation", 8)
	col.add_child(_body)
	add_child(col)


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
		return
	_open = _pinned or was and get_global_rect().has_point(get_global_mouse_position()) and _on_top()
	var sig := "%s%s%s" % [JSON.stringify(rows), TranslationServer.get_locale(), _open]
	if sig != _sig:
		_sig = sig
		_build(str(ability["id"]), rows)
	position = Vector2(roundf((_hub.hud.size.x - size.x) * 0.5), roundf(_hub.hud.route_keep() + TOP_GAP))
	if not _open:
		_slim = get_global_rect()


## Miejsce zwiniętego paska (ekran): znaki przy wejściach omijają tylko jego, a rozwinięty je na chwilę zakrywa.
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
	_body.columns = 1 if rows.size() <= ONE_COL else 2
	UiBits.clear(_body)
	UiBits.clear(_icons)
	_body.visible = _open
	_icons.visible = not _open
	for row: Dictionary in rows:
		var icon := UiAssets.boxed(StringName(str(row["icon"])), Vector2(ICON, ICON))
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not _open:
			icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_icons.add_child(icon)
			continue
		icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var line := UiBits.hbox(10)
		line.add_child(icon)
		var text := UiBits.label(tr(str(row["text_key"])).format(whole(row["args"])), &"LabelBody", Pal.BONE)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size.x = CELL_W
		text.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		line.add_child(text)
		_body.add_child(line)
	reset_size()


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
