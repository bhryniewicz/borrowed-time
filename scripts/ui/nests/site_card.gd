# Wybrane miejsce na ekranie kupna (01.01.2027): gracz kliknął puste gniazdo i wybiera dla niego Maszynę. Spis zasłania
# salę, więc nad drukami wisi wycinek posadzki z tym gniazdem w białej poświacie i polecenie. Klik w wycinek – ponowny
# klik w gniazdo – to rezygnacja. Obraz składa nests/_hub.gd (`site()`): tło, obręcze i stojące obok Maszyny.
extends PanelContainer

signal cancelled

const GLOW := preload("res://scripts/ui/nests/nest_glow.gd")
const VIEW := Vector2(300, 112)  # wycinek
const AT := Vector2(150, 74)  # gniazdo w wycinku
const TEXT_W := 330.0
const GAP := 14
const LIGHT := 0.62  # wycinek jest jaśniejszy od sali – pełna poświata zlewa się w białą plamę

var _glow := GLOW.new()


## `site`: {tex, bg: Rect2, base: Vector2, props: [{tex, rect, filter}]} w układzie posadzki.
func setup(site: Dictionary) -> void:
	name = "SiteCard"
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	theme_type_variation = &"PanelTooltip"  # papier UiTip – pod pismo tuszem
	var row := UiBits.hbox(GAP)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	row.add_child(_window(site))
	var box := UiBits.vbox(4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var head := UiTip.head(tr("UI_NEST_FOR_PLACE"))
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.custom_minimum_size.x = TEXT_W
	box.add_child(head)
	box.add_child(UiTip.text(tr("UI_NEST_FOR_PLACE_HELP"), TEXT_W))
	row.add_child(box)


func _window(site: Dictionary) -> Control:
	var w := Control.new()
	w.name = "Window"
	w.custom_minimum_size = VIEW
	w.clip_contents = true
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var off := AT - (site.get("base", Vector2.ZERO) as Vector2)
	var bg: Rect2 = site.get("bg", Rect2())
	_put(w, site.get("tex", null), Rect2(bg.position + off, bg.size), CanvasItem.TEXTURE_FILTER_LINEAR)
	_glow.put(AT)
	var lit := false
	for p: Dictionary in site.get("props", []):
		if bool(p.get("front", false)) and not lit:  # obręcze pod poświatą, Maszyny nad nią
			lit = true
			w.add_child(_glow)
		var r: Rect2 = p["rect"]
		_put(w, p["tex"], Rect2(r.position + off, r.size), int(p["filter"]))
	if not lit:
		w.add_child(_glow)
	var edge := ReferenceRect.new()
	edge.editor_only = false
	edge.border_color = Pal.INK
	edge.border_width = 3.0
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	w.add_child(edge)
	return w


static func _put(w: Control, tex: Texture2D, r: Rect2, filter: int) -> void:
	if tex == null:
		return
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.texture_filter = filter as CanvasItem.TextureFilter
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.position = r.position
	t.size = r.size
	w.add_child(t)


func _process(delta: float) -> void:
	_glow.ease_to(LIGHT, true, 1.0 if Settings.reduce_motion else minf(1.0, delta * 7.0), delta)


func _gui_input(e: InputEvent) -> void:
	var b := e as InputEventMouseButton
	if b != null and b.pressed and b.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		cancelled.emit()
