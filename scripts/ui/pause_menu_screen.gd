# Menu pauzy (M12). Otwiera je `open_menu` (Esc w życiu albo klik w ikonę menu w prawym górnym rogu panelu –
# HudMenuCorner) → pauza piasku `menu` (logika) → main.gd pokazuje ten ekran. Esc = RESUME (main.gd). Nic nie liczy:
# stan z menu_json() i available_actions().
# Wygląd (22.12.2026, autor: „tak samo jak ekran główny, nie na żadnym papirusie”): przyciemniona gra, na środku
# sztandar `PAUSED` (ScreenBannerCenter) i pod nim te same pozycje co w menu głównym (MenuTextButton – sam napis,
# bordowa kreska pod wybraną; mysz = najechanie, klawiatura / pad = fokus).
# Ikona menu w rogu zostaje na swoim miejscu w stanie „otwarte”.
# Wejście 0,25 s: zanik, sztandar i pozycje zjeżdżają na miejsce; wyjście: duch gaśnie i zsuwa się o 8 px (0,12 s);
# „Ogranicz ruch” – tylko zanik.
# Pozycje: RESUME (`resume`), SETTINGS (ekran ustawień), ABANDON JOB (`abandon_run` – najpierw druk AbandonForm jak w
# menu głównym; pozycje znikają, powrót z druku je przywraca, stempel kończy zlecenie – od razu wybór postaci),
# SAVE · MAIN MENU (`main_menu` – zablokowane z `why_disabled` przy otwartej decyzji, dopisek pod
# listą), QUIT (`quit`; przy zablokowanym zapisie – dopisek o autozapisie).
# Klik w ikonę albo poza środkową kolumną = RESUME.
class_name PauseMenuScreen
extends Control

const COL_W := 640.0
const GAP := MainMenuScreen.BTN_GAP
const LIST_TOP := 34.0  # odstęp listy od sztandaru
## przyciemnienie całego ekranu – jak pod innymi nakładkami menu
const DIM_ALPHA := MenuBits.DIM_ALPHA
const IN_S := 0.25
const DROP := MainMenuScreen.BTN_DROP
const OUT_S := 0.12
const SLIDE_OUT := 8.0
const Z_TOP := 2
## pozycje: [id akcji / &"settings", klucz napisu]
const ITEMS := [
	[&"resume", "UI_PAUSE_RESUME"],
	[&"settings", "UI_MENU_SETTINGS"],
	[&"tutorial_skip", "UI_TUT_END"],  # tylko w trakcie szkolenia
	[&"abandon_run", "UI_PAUSE_ABANDON"],
	[&"main_menu", "UI_PAUSE_MAIN_MENU"],
	[&"quit", "UI_MENU_QUIT"],
]

var _icon_r := Rect2(1866, 12, 44, 44)
var _plate: Control  # sztandar + lista, środek ekranu
var _banner: ScreenBannerCenter
var _col: VBoxContainer
var _rows: Array[Button] = []
var _confirm: AbandonForm
var _t := 0.0  # postęp wejścia 0…1
var _home := Vector2.ZERO  # docelowa pozycja płyty


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = Z_TOP  # nad elementami Piwnicy z z_index (np. kropki czaszki ramy); Ustawienia – o jeden wyżej
	_plate = Control.new()
	_plate.name = "Plate"
	_plate.mouse_filter = Control.MOUSE_FILTER_STOP
	_plate.modulate.a = 0.0
	add_child(_plate)
	_banner = ScreenBannerCenter.attach_center(_plate, "UI_PAUSE_TITLE")
	_col = UiBits.vbox(GAP)
	_col.name = "List"
	_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_child(_col)
	_rebuild()
	resized.connect(_layout)
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void: _rebuild.call_deferred())
	EventBus.menu_closed.connect(_on_menu_closed)
	EventBus.tutorial_done.connect(func(_p: Dictionary) -> void: _rebuild.call_deferred())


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
	var menu: Dictionary = GameAPI.menu_json()
	for it: Array in ITEMS:
		var id: StringName = it[0]
		if id == &"tutorial_skip" and MenuBits.find(id).is_empty():
			continue
		var row := MenuTextButton.new()
		row.name = String(id).to_pascal_case()
		row.text = tr(str(it[1]))
		row.index = _rows.size()
		row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		if id == &"resume":
			row.primary = true
		if id == &"settings":
			row.pressed.connect(func() -> void: get_tree().call_group(&"main", &"show_screen", &"settings"))
		else:
			MenuBits.sync(row, MenuBits.find(id))
			row.tooltip_text = ""  # powód blokady stoi pod listą, dymek zasłaniał WYJDŹ
			row.pressed.connect(_show_confirm if id == &"abandon_run" else func() -> void:
				var act := MenuBits.find(id)
				if not act.is_empty() and bool(act.get("enabled", false)):
					GameAPI.decide({"id": id, "params": act.get("params", {})}))
		_col.add_child(row)
		_rows.append(row)
	var can_save := bool(menu.get("can_save", false))
	var notes: Array[String] = []  # ten sam powód przy dwóch pozycjach – raz
	for t: String in [MenuBits.why_text(MenuBits.find(&"abandon_run")),
			"" if can_save else MenuBits.why_text(MenuBits.find(&"main_menu")),
			"" if can_save else tr("UI_PAUSE_QUIT_AUTOSAVE")]:
		if t != "" and not notes.has(t):
			notes.append(t)
	if not notes.is_empty():
		var gap := Control.new()  # podwójny odstęp nad dopiskiem
		_col.add_child(gap)
		for t in notes:
			var n := MenuBits.body(t)
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			n.custom_minimum_size = Vector2(COL_W, 0)
			_col.add_child(n)
	for i in _rows.size():  # góra/dół w kółko
		_rows[i].focus_neighbor_top = _rows[i].get_path_to(_rows[(i - 1 + _rows.size()) % _rows.size()])
		_rows[i].focus_neighbor_bottom = _rows[i].get_path_to(_rows[(i + 1) % _rows.size()])
	if _confirm == null:
		_rows[clampi(had, 0, _rows.size() - 1)].grab_focus.call_deferred()
	_layout.call_deferred()



## Sztandar i lista na środku całego ekranu; ikona menu w rogu (z HudMenuCorner, gdy jest – ta sama pozycja na ekranie).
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
	var w := maxf(COL_W, _banner.size.x)
	_banner.position = Vector2(roundf((w - _banner.size.x) * 0.5), 0)
	_col.position = Vector2(roundf((w - COL_W) * 0.5), _banner.size.y + LIST_TOP)
	_col.size = Vector2(COL_W, ms.y)
	_plate.size = Vector2(w, _col.position.y + ms.y)
	_home = ((size - _plate.size) * 0.5).floor()
	_apply_t()
	queue_redraw()


## Klawiatura / pad odsłania fokus, mysz go chowa – jak w menu głównym; nie, gdy na wierzchu są Ustawienia.
func _input(event: InputEvent) -> void:
	if MenuItemButton.track_device(event, _plate != null and _is_top()):
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	var top := _is_top() and _confirm == null
	if _plate != null and _plate.visible != top:  # Ustawienia mają własny sztandar i napisy – te znikają
		_plate.visible = top
		if top:
			for r in _rows:
				if r.name == &"Settings":
					r.grab_focus()
	if _t < 1.0:
		_t = 1.0 if IN_S <= 0.0 else minf(1.0, _t + delta / IN_S)
		_apply_t()
		queue_redraw()


## Wejście: zanik + zjazd na miejsce (ease-out); „Ogranicz ruch” – sam zanik.
func _apply_t() -> void:
	if _plate == null:
		return
	var e := 1.0 - pow(1.0 - _t, 3.0)
	_plate.position = _home - Vector2(0, 0.0 if Settings.reduce_motion else roundf(DROP * (1.0 - e)))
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
	# klik w ikonę albo w przyciemnienie poza kolumną = RESUME (ta sama akcja co Esc)
	if not _plate.get_rect().has_point(mb.position):
		resume()


## Druk porzucenia nad pauzą – ten sam co w menu głównym; sztandar i pozycje znikają na ten czas.
func _show_confirm() -> void:
	var a := MenuBits.find(&"abandon_run")
	if _confirm != null or a.is_empty() or not bool(a.get("enabled", false)):
		return
	_plate.visible = false
	_confirm = AbandonForm.ask(self)
	_confirm.answered.connect(_on_confirm)


## Po podbiciu ekran pauzy zdejmuje main.gd (od razu wybór postaci); powrót albo odmowa logiki – pozycje wracają.
func _on_confirm(yes: bool) -> void:
	if yes and _abandon():
		return
	if yes:
		_confirm.queue_free()
	_confirm = null
	_plate.visible = true
	(_col.get_node(^"AbandonRun") as Control).grab_focus()


func _abandon() -> bool:
	var a := MenuBits.find(&"abandon_run")
	return bool(GameAPI.decide({"id": "abandon_run", "params": a.get("params", {})}).get("ok", false))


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
