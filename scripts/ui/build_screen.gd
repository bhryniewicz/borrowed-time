# Ekran Budowy (M2 §8; wzór okna z pauzą: makieta ScreenBuildTrap, przerobiona pod Maszyny HD – D14: tier I tylko
# piasek). Nakładka na pole gry: tło w paski pauzy (Q-039, wzór ScreenCellar), okno PanelContainer: nagłówek
# `BUILD A MACHINE` + `SLOTS n/m` + `CLOSE`, lewa lista MachineRow, środek podgląd (Maszyna ×4, opis, rodzina, cykl,
# `TRIAL 50%`), prawa kolumna koszt + Gniazda + `BUILD` / `NO SLOTS` / `MISSING n SCRAP` / `NO SAND`.
# M5: tylko Maszyny z kupionym schematem (akcje `build_machine`), tier I–III, pełne koszty (tier I – waluta +
# piasek, II/III + Złom), plakietki `SERIES n` / `SIN · …` / `CRYSTAL SLOT`, Gniazda 2/4 (pipy na liście miejsc),
# `BUILT n`, opis z liczbami z `preview.desc_args` + reguła (`TextFmt`), `MISSING n SCRAP`.
# Pauzę robi akcja (`open_build` → push_pause(build), `close_screen` → pop) – ekran tylko pokazuje i woła decide.
class_name BuildScreen
extends Control

signal close_requested

const ROW := preload("res://scenes/ui/components/machine_row.tscn")
const WIN := Rect2(60, 150, 1392, 790)  # okno w polu gry (pod tablicą i TIME PAUSED, nad dolnym paskiem)
const LIST_W := 360
const SIDE_W := 300
const PREVIEW_SCALE := 4
const PIP := Vector2(16, 16)

var focus := &""

var _rows: VBoxContainer
var _preview: VBoxContainer
var _side: VBoxContainer
var _slots: Label
var _built: Dictionary = {}


func setup(args: Dictionary) -> void:
	focus = StringName(str(args.get("machine", "")))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var stripes := TextureRect.new()
	stripes.texture = UiAssets.texture(&"theme_9p_stripes_pause")
	stripes.stretch_mode = TextureRect.STRETCH_TILE
	stripes.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stripes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stripes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stripes)
	var win := PanelContainer.new()
	win.position = WIN.position
	win.size = WIN.size
	win.add_theme_stylebox_override(&"panel", _win_style())
	add_child(win)
	win.clip_contents = true
	var col := UiBits.vbox(0)
	win.add_child(col)
	col.add_child(_header())
	var body := HBoxContainer.new()
	body.add_theme_constant_override(&"separation", 16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var m := MarginContainer.new()
	for k in ["left", "top", "right", "bottom"]:
		m.add_theme_constant_override("margin_" + k, 16)
	m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	m.add_child(body)
	col.add_child(m)
	var scroll := ScrollContainer.new()  # M5: do 12 Maszyn – lista przewijana w oknie
	scroll.custom_minimum_size = Vector2(LIST_W + 16, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rows = UiBits.vbox(10)
	_rows.custom_minimum_size = Vector2(LIST_W, 0)
	scroll.add_child(_rows)
	body.add_child(scroll)
	var pv := UiBits.panel(&"PanelDark")
	pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview = UiBits.vbox(10)
	pv.add_child(_preview)
	body.add_child(pv)
	_side = UiBits.vbox(12)
	_side.custom_minimum_size = Vector2(SIDE_W, 0)
	body.add_child(_side)
	EventBus.currency_changed.connect(_on_any)
	EventBus.machine_built.connect(_on_any)
	EventBus.machine_dismantled.connect(_on_any)
	refresh()


func _win_style() -> StyleBox:
	var sb := get_theme_stylebox(&"panel", &"PanelContainer").duplicate() as StyleBox
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


func _header() -> Control:
	var bar := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Pal.PANEL
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	bar.add_theme_stylebox_override(&"panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 24)
	var t := UiBits.label(tr("UI_BUILD_TITLE"), &"LabelTitle")
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(t)
	_slots = UiBits.label("", &"LabelMuted")
	row.add_child(_slots)
	var close := Button.new()
	close.theme_type_variation = &"ButtonSecondary"
	close.text = tr("UI_CLOSE")
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func() -> void: close_requested.emit())
	row.add_child(close)
	bar.add_child(row)
	return bar


func _on_any(_p: Dictionary) -> void:
	refresh()


func _actions() -> Array:
	var out: Array = []
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"build_machine":
			out.append(a)
	# kolejność rodzin jak w zakładce MACHINES: Wyrok, Pokuta, Próba
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return MachinesTab.FAMILIES.find(StringName(str(x["preview"]["family"]))) \
			< MachinesTab.FAMILIES.find(StringName(str(y["preview"]["family"]))))
	return out


func refresh() -> void:
	_built.clear()
	for m: Dictionary in Run.snapshot().get("machines", []):
		_built[m["def"]] = int(_built.get(m["def"], 0)) + 1
	_slots.text = tr("HUD_LIST_SLOTS").format({"used": Run.slots_used, "total": Run.slots_total})
	var acts := _actions()
	if focus == &"" and not acts.is_empty():
		focus = StringName(str(acts[0]["params"]["machine"]))
	UiBits.clear(_rows)
	var current: Dictionary = {}
	for a: Dictionary in acts:
		var id := StringName(str(a["params"]["machine"]))
		var r := ROW.instantiate() as MachineRow
		_rows.add_child(r)
		r.setup(a, int(_built.get(String(id), 0)))
		r.selected = id == focus
		r.pressed.connect(_on_row.bind(id))
		if id == focus:
			current = a
	_build_preview(current)
	_build_side(current)


func _on_row(id: StringName) -> void:
	focus = id
	refresh()


func _build_preview(a: Dictionary) -> void:
	UiBits.clear(_preview)
	if a.is_empty():
		return
	var def := DB.machine(StringName(str(a["params"]["machine"]))) as MachineDef
	if def == null:
		return
	var cc := CenterContainer.new()
	cc.custom_minimum_size = Vector2(0, 48 * PREVIEW_SCALE + 32)
	cc.add_child(UiBits.icon(def.art_id, PREVIEW_SCALE))
	_preview.add_child(cc)
	var tags := UiBits.hbox(8)
	tags.add_child(_tag(&"PanelFam%s" % String(def.family).capitalize(), "%s %s" % [
		tr("UI_FAMILY_%s" % String(def.family).to_upper()), tr("UI_TIER_%d" % def.tier)],
		def.family != &"verdict"))
	tags.add_child(_tag(&"PanelTagSin", tr("UI_CYCLE_FMT").format({"s": MachinePopup._num(def.work_time_s)}), false))
	tags.add_child(_tag(&"PanelTagSin", SchemBits.slots_text(def.slot_size), false))
	var prev: Dictionary = a.get("preview", {})
	if int(prev.get("series_size", 1)) > 1:
		tags.add_child(_tag(&"PanelTagSin", tr("UI_SCHEM_SERIES_FMT").format({"n": int(prev["series_size"])}), false))
	if str(prev.get("sin", "")) != "":
		tags.add_child(_tag(&"PanelTagSinMatch", tr("UI_SCHEM_SIN_FMT").format(
			{"sin": tr("SIN_" + str(prev["sin"]).to_upper())}), false))
	if int(prev.get("crystal_slots", 0)) > 0:
		tags.add_child(_tag(&"PanelTagSin", tr("UI_SCHEM_CRYSTAL_SLOT"), false))
	_preview.add_child(tags)
	var name_l := UiBits.label(tr(def.name_key), &"LabelPlaque")
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview.add_child(name_l)
	var text := tr(def.desc_key).format(prev.get("desc_args", {}))
	if def.rule_key != "":
		text += " " + TextFmt.text(def, "rule_key")
	var desc := UiBits.label(text, &"LabelBody")
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.custom_minimum_size = Vector2(560, 0)
	desc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_preview.add_child(desc)
	var built := UiBits.label(tr("UI_BUILT_FMT").format({"n": int(prev.get("built", 0))}), &"LabelMuted")
	built.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview.add_child(built)


func _tag(variation: StringName, text: String, dark: bool) -> PanelContainer:
	var p := UiBits.panel(variation)
	p.add_child(UiBits.label(text, &"LabelDark" if dark else &"LabelLabel"))
	return p


func _build_side(a: Dictionary) -> void:
	UiBits.clear(_side)
	if a.is_empty():
		return
	_side.add_child(UiBits.label(tr("UI_COST"), &"LabelMuted"))
	_side.add_child(MachineRow.cost_row(a, &"LabelPlaque"))
	_side.add_child(UiBits.label(tr("HUD_LIST_SLOTS").format({"used": Run.slots_used, "total": Run.slots_total}),
		&"LabelMuted"))
	var pips := UiBits.hbox(4)
	pips.alignment = BoxContainer.ALIGNMENT_BEGIN
	for i in Run.slots_total:
		var p := Panel.new()
		p.theme_type_variation = &"PanelPipOn" if i < Run.slots_used else &"PanelPip"
		p.custom_minimum_size = PIP
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pips.add_child(p)
	_side.add_child(pips)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_side.add_child(sp)
	var b := Button.new()
	b.theme_type_variation = &"ButtonLg"
	b.focus_mode = Control.FOCUS_NONE
	var ok := bool(a.get("enabled", false))
	b.disabled = not ok
	b.text = tr("UI_BUILD") if ok else MachineRow.why_text(a)
	b.pressed.connect(_on_build.bind(a))
	_side.add_child(b)


func _on_build(a: Dictionary) -> void:
	var r := GameAPI.decide({"id": "build_machine", "params": a["params"]})
	if bool(r.get("ok", false)):
		close_requested.emit()
	else:
		refresh()
