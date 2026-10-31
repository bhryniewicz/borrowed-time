# Ekran Budowy pulapki (plansza 07) – nakladka CanvasLayer nad Piwnica.
# Pauze &"build" robi TrapSystem.open_build/close_build; ekran tylko reaguje na
# Events.build_opened/build_closed, czyta stan i wola TrapSystem.request_build.
# Specyfikacja: docs/grafika/ekrany/build_screen.md.
extends CanvasLayer

const BLUEPRINT_SCALE := 8
const LIST_ROW := Vector2(129, 25)
const PART_ROW := Vector2(146, 24)
const SOUL_ICON := preload("res://assets/sprites/board/soul.png")
const BLOOD_ICON := preload("res://assets/sprites/board/blood.png")

var nest_id: int = -1
var selected: StringName = &""

var _rows: Dictionary = {}   # schematic_id -> Button

@onready var _backdrop: PatternRect = %Backdrop
@onready var _time: Label = %Time
@onready var _title: Label = %Title
@onready var _close: Button = %Close
@onready var _list: VBoxContainer = %List
@onready var _preview: PatternRect = %Preview
@onready var _preview_frame: Panel = %PreviewFrame
@onready var _blueprint: TextureRect = %Blueprint
@onready var _schematic_caption: Label = %SchematicCaption
@onready var _parts: VBoxContainer = %Parts
@onready var _stats: Panel = %Stats
@onready var _build: Button = %BuildButton


func _ready() -> void:
	visible = false
	_backdrop.setup(PatternRect.Pattern.HATCH, Pal.VOID, Pal.VOID_2, 4)
	_preview.setup(PatternRect.Pattern.GRID, Pal.VOID, Pal.VOID_2, 8)
	_preview_frame.add_theme_stylebox_override(&"panel", UiUtil.frame(Pal.VOID, 2))
	_stats.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID, Pal.VOID, 1))
	_time.add_theme_color_override(&"font_color", Pal.VOID)
	_title.add_theme_color_override(&"font_color", Pal.BONE)
	_schematic_caption.add_theme_color_override(&"font_color", Pal.FLESH_DARK)
	for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
		_close.add_theme_color_override(state, Pal.ALARM)
	_close.add_theme_font_override(&"font", UiUtil.SILK)
	_close.add_theme_font_size_override(&"font_size", 8)
	# BUILD wylaczony = „MISSING n PART” (plansza 07): VOID-2, ramka VOID 2 px, tekst FLESH-DARK.
	_build.add_theme_stylebox_override(&"disabled", UiUtil.box(Pal.VOID_2, Pal.VOID, 2, 2))
	_build.add_theme_color_override(&"font_disabled_color", Pal.FLESH_DARK)

	_close.pressed.connect(_on_close)
	_build.pressed.connect(_on_build)
	Events.build_opened.connect(open)
	Events.build_closed.connect(_on_build_closed)
	Events.parts_changed.connect(_refresh_selection)
	Events.sand_changed.connect(_on_sand_changed)
	if TrapSystem.is_build_open():
		open(TrapSystem.build_nest)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		_on_close()
		get_viewport().set_input_as_handled()


## Otwiera widok dla gniazda (wola Events.build_opened – pauza juz jest na stosie).
func open(for_nest: int) -> void:
	nest_id = for_nest
	_title.text = tr("BUILD_TITLE") % (for_nest + 1)
	_fill_list()
	var first := &""
	for s in TrapSystem.available_schematics():
		if first == &"":
			first = s.id
		if TrapSystem.can_build(nest_id, s.id):
			first = s.id
			break
	select(first)
	_on_sand_changed(Hourglass.sand)
	visible = true


func select(schematic_id: StringName) -> void:
	selected = schematic_id
	for id: StringName in _rows:
		var row: Button = _rows[id]
		row.set_pressed_no_signal(id == selected)
	_refresh_selection()


func _on_build_closed() -> void:
	visible = false
	nest_id = -1


func _on_close() -> void:
	TrapSystem.close_build()


func _on_build() -> void:
	if TrapSystem.request_build(nest_id, selected):
		TrapSystem.close_build()


func _on_sand_changed(sand: float) -> void:
	if not visible and nest_id == -1:
		return
	var total := int(ceil(maxf(sand, 0.0)))
	_time.text = tr("BUILD_TIME_PAUSED") % ("%02d:%02d" % [floori(total / 60.0), total % 60])
	_refresh_button()


# --- Lista schematow ---

func _fill_list() -> void:
	for c in _list.get_children():
		c.queue_free()
	_rows.clear()
	var group := ButtonGroup.new()
	group.allow_unpress = false
	for s in TrapSystem.available_schematics():
		var row := _make_row(s, group)
		_list.add_child(row)
		_rows[s.id] = row
	# Nieodkryte schematy: jeden slot z przerywana ramka (plansza 07 „? UNDISCOVERED”).
	var unknown := PatternRect.new().setup(PatternRect.Pattern.DASHED, Pal.VOID_2, Pal.ASH_LIGHT)
	unknown.fill_bg = false
	unknown.custom_minimum_size = Vector2(LIST_ROW.x, 29)
	var label := UiUtil.caption(tr("BUILD_UNDISCOVERED"), Pal.ASH_LIGHT)
	label.position = Vector2(8, 10)
	unknown.add_child(label)
	_list.add_child(unknown)


func _make_row(s: SchematicDef, group: ButtonGroup) -> Button:
	var b := Button.new()
	b.custom_minimum_size = LIST_ROW
	b.toggle_mode = true
	b.button_group = group
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override(&"normal", UiUtil.box(Pal.VOID, Pal.ASH, 1))
	b.add_theme_stylebox_override(&"hover", UiUtil.box(Pal.VOID, Pal.ASH_LIGHT, 1))
	b.add_theme_stylebox_override(&"pressed", UiUtil.box(Pal.VOID, Pal.ALARM, 1))
	b.add_theme_stylebox_override(&"hover_pressed", UiUtil.box(Pal.VOID, Pal.ALARM, 1))
	b.pressed.connect(select.bind(s.id))
	var t := s.trap
	if t != null and t.sprite_idle != null:
		var icon := UiUtil.sprite(t.sprite_idle, 1)
		icon.position = Vector2(6, floorf((LIST_ROW.y - t.sprite_idle.get_size().y) / 2.0))
		b.add_child(icon)
	else:
		b.add_child(_placeholder(Vector2(6, 5), Vector2(16, 14)))
	var name_label := UiUtil.caption(tr(s.name_key), Pal.BONE)
	name_label.position = Vector2(28, 3)
	b.add_child(name_label)
	var kind_key: String = NestView.KIND_KEY.get(t.kind, "KIND_VERDICT") if t != null else "KIND_VERDICT"
	var kind := UiUtil.body(tr(kind_key + "_LOWER"), Pal.FLESH_DARK)
	kind.position = Vector2(28, 11)
	b.add_child(kind)
	return b


# --- Podglad, czesci, statystyki, przycisk ---

func _refresh_selection() -> void:
	if nest_id == -1:
		return
	var s := DB.schematic(selected)
	_refresh_preview(s)
	_refresh_parts(s)
	_refresh_stats(s)
	_refresh_button()


func _refresh_preview(s: SchematicDef) -> void:
	_schematic_caption.text = tr("BUILD_SCHEMATIC") % (tr(s.name_key) if s != null else "")
	# Placeholder blueprintu: sylwetka sprite'a idle w ASH-LIGHT ×8 (docelowa grafika – brak, manifest).
	var tex: Texture2D = null
	if s != null and s.trap != null:
		tex = UiUtil.silhouette(s.trap.sprite_idle, Pal.ASH_LIGHT)
	_blueprint.texture = tex
	if tex == null:
		_blueprint.visible = false
		return
	_blueprint.visible = true
	var sz := tex.get_size() * BLUEPRINT_SCALE
	_blueprint.size = sz
	_blueprint.position = ((_preview.size - sz) / 2.0).floor() + Vector2(0, 8)


func _refresh_parts(s: SchematicDef) -> void:
	for c in _parts.get_children():
		c.queue_free()
	if s == null:
		return
	for part_id: StringName in s.parts:
		var need := int(s.parts[part_id])
		var have := Run.part_count(part_id)
		var missing := have < need
		var row := Panel.new()
		row.custom_minimum_size = PART_ROW
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID, Pal.ALARM if missing else Pal.ASH, 1))
		var p := DB.part(part_id)
		if p != null and p.icon != null:
			var icon := UiUtil.sprite(p.icon, 1)
			icon.position = Vector2(6, floorf((PART_ROW.y - p.icon.get_size().y) / 2.0))
			row.add_child(icon)
		else:
			row.add_child(_placeholder(Vector2(6, 6), Vector2(10, 10)))
		var name_label := UiUtil.caption(tr(p.name_key) if p != null else String(part_id), Pal.BONE)
		# Dlugie nazwy (ZARDZEWIALA SPREZYNA) lamia sie na 2 linie, licznik zostaje po prawej.
		name_label.add_theme_constant_override(&"line_spacing", -2)
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(name_label)
		# Rozmiar po dodaniu do drzewa (Theme juz znany) – inaczej Label z autowrap rozszerza sie do 1 linii.
		name_label.position = Vector2(22, 1)
		name_label.size = Vector2(88, 22)
		var count := UiUtil.caption("%d/%d" % [have, need], Pal.ALARM if missing else Pal.BONE)
		count.position = Vector2(110, 7)
		count.size = Vector2(30, 10)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(count)
		_parts.add_child(row)


func _refresh_stats(s: SchematicDef) -> void:
	for c in _stats.get_children():
		c.queue_free()
	if s == null:
		return
	var y := _schematic_yield(s)
	var lines := [
		[tr("BUILD_SAND_COST"), UiUtil.format_time(TrapSystem.build_cost(s.id))],
		[tr("BUILD_DURABILITY"), tr("BUILD_USES") % TrapSystem.max_durability_for(s.id)],
		[tr("BUILD_YIELD"), ""],
	]
	for i in lines.size():
		var key := UiUtil.body(lines[i][0], Pal.SAND)
		key.position = Vector2(6, 2 + i * 13)
		_stats.add_child(key)
		var val := UiUtil.caption(lines[i][1], Pal.BONE)
		val.position = Vector2(76, 4 + i * 13)
		val.size = Vector2(64, 10)
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_stats.add_child(val)
	# Wydajnosc ikonami (Dusza, Krew) – tekst „1 SOUL · 4 BLOOD” nie miesci sie w 146 px.
	var x := 140.0
	for pair: Array in [[BLOOD_ICON, int(y.blood)], [SOUL_ICON, int(y.souls)]]:
		var num := UiUtil.caption(str(pair[1]), Pal.BONE)
		num.size = Vector2(16, 10)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		num.position = Vector2(x - 16, 30)
		_stats.add_child(num)
		var tex: Texture2D = pair[0]
		var icon := UiUtil.sprite(tex, 1)
		x -= 16 + 3 + tex.get_size().x
		icon.position = Vector2(x + 1, 28 + floorf((10 - tex.get_size().y) / 2.0))
		_stats.add_child(icon)
		x -= 6


## Wydajnosc schematu przed budowa (Dusze, Krew) – ta sama regula co Wyrok (Q-005).
func _schematic_yield(s: SchematicDef) -> Dictionary:
	if s == null:
		return {"souls": 0, "blood": 0}
	return ResolveSystem.schematic_yield(s.id)


func _refresh_button() -> void:
	if nest_id == -1 or selected == &"":
		_build.disabled = true
		_build.text = ""
		return
	var reason := TrapSystem.build_block_reason(nest_id, selected)
	_build.disabled = reason != TrapSystem.BUILD_OK
	if reason == TrapSystem.BUILD_OK:
		_build.text = tr("BUILD_CONFIRM") % UiUtil.format_time(TrapSystem.build_cost(selected))
	elif reason == TrapSystem.BLOCK_MISSING_PARTS:
		_build.text = tr("BUILD_BLOCK_MISSING_PARTS") % TrapSystem.missing_parts(selected)
	else:
		_build.text = tr("BUILD_BLOCK_" + String(reason).to_upper())


## Placeholder brakujacej ikony: prostokat ASH-LIGHT z konturem VOID.
func _placeholder(pos: Vector2, sz: Vector2) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = sz
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.ASH_LIGHT, Pal.VOID, 1))
	return p
