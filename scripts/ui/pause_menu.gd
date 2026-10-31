# M9: Menu pauzy w Piwnicy (docs/grafika/ekrany/pause_menu.md) – CanvasLayer layer 55, otwierane Esc albo
# przyciskiem MENU w Piwnicy. Otwarcie/zamkniecie przez GameFlow (nizej).
# WROC DO GRY, USTAWIENIA (settings_screen), MENU GLOWNE i WYJSCIE Z GRY – w trakcie zycia potwierdzenie
# „zycie przepada” (GameFlow.is_in_life). Intencje: GameFlow.quit_to_menu() / quit_game() (przez FlowUi).
# Pauza (Q-065): GameFlow.open_pause_menu() (menu tylko przy true – poza zyciem false), close_pause_menu();
# Events.pause_menu_toggled(false) chowa menu (GameFlow zamyka je sam przy smierci, porzuceniu, quit_to_menu).
# Dodawane w Piwnicy PRZED innymi nakladkami: Esc najpierw zamyka Budowe/Probe/hazard, dopiero potem pauza.
extends CanvasLayer

const SETTINGS := preload("res://scenes/menu/settings_screen.tscn")
const PANEL := Vector2(200, 160)
const BTN_W := 168

var _root: Control
var _buttons: Dictionary = {}
var _settings: CanvasLayer
var _confirm: ConfirmDialog
var _pending: StringName = &""
var _status: Label


func _ready() -> void:
	layer = 55
	visible = false
	_root = Control.new()
	_root.name = "Root"
	_root.size = Vector2(640, 360)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_root.add_child(MenuUi.backdrop())
	var panel := MenuUi.centered_panel(PANEL)
	panel.name = "Panel"
	_root.add_child(panel)
	var title := Label.new()
	title.name = "Title"
	title.theme_type_variation = &"Heading"
	title.text = "PAUSE_TITLE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 10)
	title.size = Vector2(PANEL.x, 16)
	panel.add_child(title)
	_status = UiUtil.caption("", Pal.SAND)
	_status.name = "Status"
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.position = Vector2(0, 30)
	_status.size = Vector2(PANEL.x, 8)
	panel.add_child(_status)
	var defs: Array[Array] = [
		[&"resume", "PAUSE_RESUME", &"primary"],
		[&"settings", "MENU_SETTINGS", &"secondary"],
		[&"menu", "PAUSE_TO_MENU", &"secondary"],
		[&"quit", "MENU_QUIT", &"secondary"],
	]
	var y := 46
	for d: Array in defs:
		var b := MenuUi.button(d[1], d[2], BTN_W, 18)
		b.name = String(d[0]).capitalize()
		b.position = Vector2(floori((PANEL.x - BTN_W) / 2.0), y)
		b.pressed.connect(_on_button.bind(d[0]))
		FlowUi.wire_button(b, d[0] == &"resume")
		panel.add_child(b)
		_buttons[d[0]] = b
		y += 26
	_settings = SETTINGS.instantiate()
	_settings.closed.connect(func() -> void: (_buttons[&"settings"] as Button).grab_focus())
	add_child(_settings)
	_confirm = ConfirmDialog.new()
	_confirm.confirmed.connect(_on_confirmed)
	_confirm.cancelled.connect(_on_cancelled)
	_root.add_child(_confirm)
	Events.pause_menu_toggled.connect(_on_toggled)


func is_open() -> bool:
	return visible


func open() -> void:
	if visible:
		return
	if not FlowUi.push_menu_pause():
		return
	visible = true
	_status.text = tr("PAUSE_STATUS_LIFE") if FlowUi.is_in_life() else tr("PAUSE_STATUS_BETWEEN")
	(_buttons[&"resume"] as Button).grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	FlowUi.pop_menu_pause()


## GameFlow zamknal menu (smierc, porzucenie zycia, quit_to_menu) – tylko chowamy, bez kolejnego close.
func _on_toggled(is_open: bool) -> void:
	if not is_open:
		visible = false
		_settings.call(&"close")
		_confirm.visible = false


func _on_button(id: StringName) -> void:
	match id:
		&"resume":
			close()
		&"settings":
			_settings.call(&"open")
		&"menu", &"quit":
			_pending = id
			if FlowUi.is_in_life():
				var is_menu := id == &"menu"
				_confirm.ask("PAUSE_CONFIRM_TITLE", "PAUSE_CONFIRM_MENU" if is_menu else "PAUSE_CONFIRM_QUIT",
					"PAUSE_TO_MENU" if is_menu else "MENU_QUIT", "PAUSE_CONFIRM_STAY")
			else:
				_on_confirmed()


func _on_cancelled() -> void:
	if _buttons.has(_pending):
		(_buttons[_pending] as Button).grab_focus()
	_pending = &""


func _on_confirmed() -> void:
	var id := _pending
	_pending = &""
	# Bez close(): GameFlow zdejmuje pauze sam (pause_menu_toggled(false)) przy quit_to_menu / quit_game.
	if id == &"menu":
		FlowUi.quit_to_menu()
	elif id == &"quit":
		FlowUi.quit_game()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel"):
		return
	if visible:
		# Ustawienia i potwierdzenie (dzieci) obsluguja Esc wczesniej; tu zostaje zamkniecie pauzy.
		FlowUi.sfx(&"ui_back")
		close()
	else:
		FlowUi.sfx(&"ui_click")
		open()
	get_viewport().set_input_as_handled()
