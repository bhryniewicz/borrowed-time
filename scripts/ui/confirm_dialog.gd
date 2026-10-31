# M9: okno potwierdzenia (nowa gra przy istniejacym zapisie, wyjscie do menu w trakcie zycia).
# Kreskowane tlo na caly ekran (lapie mysz), panel Theme 260×96: tytul Caption ALARM (utrata postepu =
# zagrozenie), tekst Pixelify, przyciski ANULUJ (drugorzedny) i potwierdzenie (DangerButton). Esc = anuluj.
class_name ConfirmDialog
extends Control

signal confirmed
signal cancelled

const PANEL := Vector2(268, 100)

var _title: Label
var _text: Label
var _ok: Button
var _cancel: Button


func _init() -> void:
	name = "ConfirmDialog"
	position = Vector2.ZERO
	size = Vector2(640, 360)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	add_child(MenuUi.backdrop())
	var panel := MenuUi.centered_panel(PANEL)
	panel.name = "Panel"
	add_child(panel)
	_title = UiUtil.caption("", Pal.ALARM)
	_title.name = "Title"
	_title.position = Vector2(10, 9)
	_title.size = Vector2(PANEL.x - 20, 8)
	panel.add_child(_title)
	_text = UiUtil.body_native("", Pal.BONE_SHADE)
	_text.name = "Text"
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.position = Vector2(10, 21)
	_text.size = Vector2(PANEL.x - 20, 44)
	_text.max_lines_visible = 4
	panel.add_child(_text)
	_cancel = MenuUi.button("MENU_CANCEL", &"secondary", 110, 18)
	_cancel.name = "Cancel"
	_cancel.position = Vector2(10, PANEL.y - 28)
	_cancel.pressed.connect(_on_cancel)
	FlowUi.wire_button(_cancel, true)
	panel.add_child(_cancel)
	_ok = MenuUi.button("", &"danger", 128, 18)
	_ok.name = "Ok"
	_ok.position = Vector2(PANEL.x - 138, PANEL.y - 28)
	_ok.pressed.connect(_on_ok)
	FlowUi.wire_button(_ok)
	panel.add_child(_ok)


func ask(title_key: String, text_key: String, ok_key: String, cancel_key: String = "MENU_CANCEL") -> void:
	_cancel.text = tr(cancel_key)
	_title.text = tr(title_key)
	_text.text = tr(text_key)
	_ok.text = tr(ok_key)
	visible = true
	_cancel.grab_focus()


func _on_ok() -> void:
	visible = false
	confirmed.emit()


func _on_cancel() -> void:
	visible = false
	cancelled.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		FlowUi.sfx(&"ui_back")
		_on_cancel()
		get_viewport().set_input_as_handled()
