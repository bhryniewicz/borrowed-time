# Menu pauzy (M12; spec docs/grafika/ekrany/menu.md). Otwiera je `open_menu` (Esc w życiu albo klik w ikonę menu
# w prawym górnym rogu panelu – HudMenuCorner) → pauza piasku `menu` (logika) → main.gd pokazuje ten ekran.
# Esc = RESUME (main.gd). Nic nie liczy: stan z menu_json() i available_actions().
# 19.12.2026 (autor: „na samym środku, przyciemniony ekran i wszystko na środku”): cały ekran 1920×1080 przyciemniony
# płasko (`void-deep`, alfa jak przy ekranie zdobytego schematu), na środku płyta (`void-deep`, obrys 1 px `void`
# + wewn. `iron-shadow`, twardy cień `ink` 6 px, bez ozdób): tytuł `PAUSED` 32, `THE SAND STANDS · m:ss`, kreska
# `scab-dark`, jedna wyśrodkowana kolumna pozycji – mała malowana ikona (symbole bębnów) + napis 24 px. Ikona menu
# w rogu zostaje na swoim miejscu w stanie „otwarte” (nad przyciemnieniem). Wejście: zanik + wsunięcie o 16 px
# z dołu (0,16 s); wyjście: duch płyty gaśnie i zsuwa się o 8 px (0,12 s); „Ogranicz ruch” – tylko zanik, bez
# przesunięcia. Pozycje i akcje jak dotąd: RESUME (`resume`), SETTINGS (ekran ustawień), SAVE · MAIN MENU
# (`main_menu` – zablokowane z `why_disabled` przy otwartej decyzji, dopisek pod listą), QUIT (`quit`; przy
# zablokowanym zapisie – dopisek o autozapisie). Góra/dół, Enter, Esc zamyka; klik w ikonę albo poza płytą = RESUME.
class_name PauseMenuScreen
extends Control

const PLATE_W := 520.0
const PAD := 32.0
const ROW_H := 56.0
const ROW_ICON := 40.0
const SHADOW := 6.0
## przyciemnienie całego ekranu – jak „normal”/„schematic” w ReelBonusPrize (dim 0.60, void-deep)
const DIM_ALPHA := 0.60
const IN_S := 0.16
const OUT_S := 0.12
const SLIDE_IN := 16.0
const SLIDE_OUT := 8.0
const Z_TOP := 2
## pozycje: [id akcji / &"settings", klucz napisu, ikona]
const ITEMS := [
	[&"resume", "UI_PAUSE_RESUME", &"reel_sym_hourglass"],
	[&"settings", "UI_MENU_SETTINGS", &"reel_sym_key"],
	[&"main_menu", "UI_PAUSE_MAIN_MENU", &"reel_sym_seal"],
	[&"quit", "UI_MENU_QUIT", &"reel_sym_skull"],
]

var _icon_r := Rect2(1866, 12, 44, 44)
var _plate: MenuPlate
var _col: VBoxContainer
var _title: Label
var _head: Label
var _rows: Array[Button] = []
var _t := 0.0  # postęp wejścia 0…1
var _home := Vector2.ZERO  # docelowa pozycja płyty


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_plate = MenuPlate.new()
	_plate.name = "Plate"
	_plate.mouse_filter = Control.MOUSE_FILTER_STOP
	_plate.modulate.a = 0.0
	add_child(_plate)
	_col = UiBits.vbox(0)
	_col.name = "List"
	_col.position = Vector2(PAD, 24)
	_plate.add_child(_col)
	_rebuild()
	resized.connect(_layout)
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void: _rebuild.call_deferred())
	EventBus.menu_closed.connect(_on_menu_closed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_rebuild.call_deferred()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	var had := -1
	for i in _rows.size():
		if is_instance_valid(_rows[i]) and _rows[i].has_focus():
			had = i
	UiBits.clear(_col)
	_rows.clear()
	var w := PLATE_W - PAD * 2.0
	var menu: Dictionary = GameAPI.menu_json()
	_title = UiBits.label(tr("UI_PAUSE_TITLE"), &"LabelPlaque", Pal.BONE)
	_title.name = "Title"
	_title.uppercase = true
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.custom_minimum_size = Vector2(w, 0)
	_title.add_theme_color_override(&"font_shadow_color", Pal.INK)
	_title.add_theme_constant_override(&"shadow_offset_x", 0)
	_title.add_theme_constant_override(&"shadow_offset_y", 4)
	_col.add_child(_title)
	_head = UiBits.label(_sand_text(), &"LabelLabel", Pal.FLESH)
	_head.name = "Sand"
	_head.uppercase = true
	_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_head.custom_minimum_size = Vector2(w, 28)
	_head.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_col.add_child(_head)
	var rule := Control.new()  # kreska scab-dark (rysuje MenuPlate pod nagłówkiem)
	rule.name = "Rule"
	rule.custom_minimum_size = Vector2(w, 16)
	_col.add_child(rule)
	for it: Array in ITEMS:
		var id: StringName = it[0]
		var row := PauseRow.new()
		row.name = String(id).to_pascal_case()
		row.setup(tr(str(it[1])), it[2], w)
		if id == &"settings":
			row.pressed.connect(func() -> void: get_tree().call_group(&"main", &"show_screen", &"settings"))
		else:
			MenuBits.sync(row, MenuBits.find(id))
			row.pressed.connect(func() -> void:
				var act := MenuBits.find(id)
				if not act.is_empty() and bool(act.get("enabled", false)):
					GameAPI.decide({"id": id, "params": act.get("params", {})}))
		_col.add_child(row)
		_rows.append(row)
	var can_save := bool(menu.get("can_save", false))
	if not can_save:
		for t: String in [MenuBits.why_text(MenuBits.find(&"main_menu")), tr("UI_PAUSE_QUIT_AUTOSAVE")]:
			if t == "":
				continue
			var n := MenuBits.body(t, Pal.FLESH)
			n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			n.custom_minimum_size = Vector2(w, 0)
			_col.add_child(n)
	for i in _rows.size():  # góra/dół w kółko
		_rows[i].focus_neighbor_top = _rows[i].get_path_to(_rows[(i - 1 + _rows.size()) % _rows.size()])
		_rows[i].focus_neighbor_bottom = _rows[i].get_path_to(_rows[(i + 1) % _rows.size()])
	_rows[clampi(had, 0, _rows.size() - 1)].grab_focus.call_deferred()
	_layout.call_deferred()


func _sand_text() -> String:
	return tr("UI_PAUSE_SAND").format({"time": Hourglass.format_mmss(Run.sand_ticks)})


## Płyta na środku całego ekranu; ikona menu w rogu (z HudMenuCorner, gdy jest – ta sama pozycja na ekranie).
func _layout() -> void:
	if not is_inside_tree() or _plate == null:
		return
	var corner := get_tree().get_first_node_in_group(HudMenuCorner.GROUP) as Control
	if corner != null and corner.is_inside_tree():
		var at := get_global_transform_with_canvas().affine_inverse() * corner.get_global_transform_with_canvas().origin
		_icon_r = Rect2(at.round(), HudMenuCorner.SIZE)
	else:
		_icon_r = Rect2(Vector2(size.x - HudMenuCorner.AT_RIGHT, HudMenuCorner.AT_TOP), HudMenuCorner.SIZE)
	var ms := _col.get_combined_minimum_size()
	_col.size = Vector2(PLATE_W - PAD * 2.0, ms.y)
	_plate.size = Vector2(PLATE_W, ms.y + 24.0 + 28.0)
	_plate.rule_y = _col.position.y + _title.get_combined_minimum_size().y + _head.custom_minimum_size.y + 4.0
	_home = ((size - _plate.size) * 0.5).floor()
	_apply_t()
	queue_redraw()
	_plate.queue_redraw()


func _process(delta: float) -> void:
	# nad elementami Piwnicy z z_index (np. kropki czaszki ramy), ale pod ekranem otwartym z menu (Ustawienia)
	z_index = Z_TOP if _is_top() else 0
	if _head != null and is_instance_valid(_head):
		_head.text = _sand_text()
	if _t < 1.0:
		_t = 1.0 if IN_S <= 0.0 else minf(1.0, _t + delta / IN_S)
		_apply_t()
		queue_redraw()


## Wejście: zanik + wsunięcie z dołu (ease-out), całe piksele; „Ogranicz ruch” – bez przesunięcia.
func _apply_t() -> void:
	var e := 1.0 - pow(1.0 - _t, 3.0)
	var dy := 0.0 if Settings.reduce_motion else roundf(SLIDE_IN * (1.0 - e))
	_plate.position = _home + Vector2(0, dy)
	_plate.modulate.a = e


func _is_top() -> bool:
	var p := get_parent()
	if p == null:
		return true
	for i in range(get_index() + 1, p.get_child_count()):
		var c := p.get_child(i) as CanvasItem
		if c != null and c.visible:
			return false
	return true


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	# klik w ikonę albo w przyciemnienie poza płytą = RESUME (ta sama akcja co Esc)
	if not _plate.get_rect().has_point(mb.position):
		resume()


func resume() -> void:
	var a := MenuBits.find(&"resume")
	if not a.is_empty() and bool(a.get("enabled", false)):
		AudioHub.play("ui_back")
		GameAPI.decide({"id": "resume", "params": a.get("params", {})})


func rows() -> Array[Button]:
	return _rows


func plate() -> Control:
	return _plate


func _draw() -> void:
	var e := 1.0 - pow(1.0 - _t, 3.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(Pal.VOID_DEEP, DIM_ALPHA * e))
	HudMenuCorner.draw_icon(self, _icon_r, 2)


## Wyjście: router zdejmuje ekran od razu (queue_free), więc przyciemnienie i płyta przechodzą do „ducha”, który
## gaśnie i sam się usuwa. Bez wejścia w drogę: ignoruje mysz, nie trzyma fokusu.
func _on_menu_closed(p: Dictionary) -> void:
	if StringName(str(p.get("kind", ""))) != GameAPI.MENU_PAUSE or not is_inside_tree() or _plate == null:
		return
	var host := get_parent()
	if host == null:
		return
	var ghost := MenuGhost.new()
	ghost.name = "PauseMenuOut"
	ghost.dim = DIM_ALPHA * (1.0 - pow(1.0 - _t, 3.0))
	ghost.icon_r = _icon_r
	ghost.z_index = z_index
	host.add_child(ghost)
	ghost.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for r in _rows:
		r.focus_mode = Control.FOCUS_NONE
		r.release_focus()
	_plate.reparent(ghost, true)
	_set_ignore(_plate)
	ghost.start(_plate, Settings.reduce_motion or GameAPI.main_menu_open)
	_plate = null
	_rows.clear()


static func _set_ignore(n: Node) -> void:
	if n is Control:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children():
		_set_ignore(c)


## Płyta menu: twardy cień ink, wypełnienie void-deep, obrys 1 px void + wewn. iron-shadow, kreska scab-dark.
class MenuPlate:
	extends Control

	var rule_y := 96.0

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(Rect2(r.position + Vector2(SHADOW, SHADOW), r.size), Pal.INK)
		draw_rect(r, Pal.VOID_DEEP)
		draw_rect(r, Pal.VOID, false, 1.0)
		draw_rect(r.grow(-1.0), Pal.IRON_SHADOW, false, 1.0)
		draw_rect(Rect2(PAD, roundf(rule_y), size.x - PAD * 2.0, 1.0), Pal.SCAB_DARK)


## Duch zamykanego menu: przyciemnienie + płyta gasną (0,12 s), płyta zsuwa się o 8 px; potem queue_free.
class MenuGhost:
	extends Control

	var dim := DIM_ALPHA
	var icon_r := Rect2()
	var _plate: Control
	var _from := Vector2.ZERO
	var _k := 1.0
	var _still := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func start(p: Control, still: bool) -> void:
		_plate = p
		_from = p.position
		_still = still
		if GameAPI.main_menu_open:
			queue_free()

	func _process(delta: float) -> void:
		_k = maxf(0.0, _k - delta / OUT_S)
		if _plate != null and is_instance_valid(_plate):
			_plate.modulate.a = _k
			if not _still:
				_plate.position = _from + Vector2(0, roundf(SLIDE_OUT * (1.0 - _k)))
		queue_redraw()
		if _k <= 0.0:
			queue_free()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(Pal.VOID_DEEP, dim * _k))
		if icon_r.size != Vector2.ZERO:  # ikona w rogu nad gasnącym przyciemnieniem (już w spoczynku)
			HudMenuCorner.draw_icon(self, icon_r, 0)


## Pozycja listy: ikona symbolu + napis, para wyśrodkowana w kolumnie; zaznaczenie = fokus (najechanie przenosi fokus).
class PauseRow:
	extends Button

	var _icon: TextureRect
	var _label: Label
	var _w := 0.0

	func setup(text: String, icon_id: StringName, w: float) -> void:
		_w = w
		custom_minimum_size = Vector2(w, ROW_H)
		flat = true
		focus_mode = Control.FOCUS_ALL
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var empty := StyleBoxEmpty.new()
		for st: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus"]:
			add_theme_stylebox_override(st, empty)
		_icon = TextureRect.new()
		_icon.texture = UiAssets.texture(icon_id, Vector2i(84, 84))
		_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_icon.size = Vector2(ROW_ICON, ROW_ICON)
		_icon.position = Vector2(0, (ROW_H - ROW_ICON) * 0.5)
		_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(_icon)
		_label = UiBits.label(text, &"LabelTitle")
		_label.uppercase = true
		_label.add_theme_color_override(&"font_shadow_color", Pal.INK)
		_label.add_theme_constant_override(&"shadow_offset_x", 0)
		_label.add_theme_constant_override(&"shadow_offset_y", 3)
		_label.position = Vector2(ROW_ICON + 18.0, 0)
		_label.size = Vector2(w - ROW_ICON - 18.0, ROW_H - 6.0)
		add_child(_label)
		mouse_entered.connect(func() -> void:
			if not has_focus():
				grab_focus())
		focus_entered.connect(func() -> void:
			AudioHub.play("ui_hover")
			_sync())
		focus_exited.connect(_sync)
		pressed.connect(func() -> void: AudioHub.play("ui_click"))
		_sync()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_READY or what == NOTIFICATION_THEME_CHANGED:
			relayout()

	func _text_w() -> float:
		if _label == null:
			return 0.0
		return _label.get_theme_font(&"font").get_string_size(_label.text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1,
			_label.get_theme_font_size(&"font_size")).x

	## ikona + napis jako jedna para na środku wiersza (całe piksele)
	func relayout() -> void:
		if _label == null:
			return
		var tw := _text_w()
		var x0 := floorf((_w - (ROW_ICON + 18.0 + tw)) * 0.5)
		_icon.position = Vector2(x0, (ROW_H - ROW_ICON) * 0.5)
		_label.position = Vector2(x0 + ROW_ICON + 18.0, 0)
		_label.size = Vector2(tw + 8.0, ROW_H - 6.0)
		queue_redraw()

	func _sync() -> void:
		var sel := has_focus()
		var k := 1.12 if sel else 0.75
		_icon.modulate = Color(k, k, k, 0.45 if disabled else 1.0)
		_label.add_theme_color_override(&"font_color",
			Pal.FLESH_DARK if disabled else (Pal.BONE if sel else Pal.FLESH))
		queue_redraw()

	func _draw() -> void:
		if not has_focus():
			return
		var c := _icon.position + _icon.size * 0.5
		var g := _icon.size * 2.0
		draw_texture_rect(HudMenuCorner.soft(&"alarm"), Rect2(c - g * 0.5, g), false, Color(1, 1, 1, 0.85))
		if disabled:
			return
		var tw := _text_w()
		var x0 := _label.position.x
		var x1 := x0 + tw + 14.0
		var y := roundf(ROW_H * 0.5 + 12.0)
		draw_rect(Rect2(x0, y, x1 - x0, 3), Pal.BLOOD)
		draw_rect(Rect2(x0 + 6, y + 3, x1 - x0 - 16, 1), Pal.SCAB)
		var dx := roundf(x0 + tw - 20.0)
		draw_rect(Rect2(dx, y + 3, 3, 8), Pal.BLOOD)
		draw_rect(Rect2(dx - 1, y + 11, 5, 3), Pal.BLOOD)
