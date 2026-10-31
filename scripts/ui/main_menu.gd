# M9: Menu glowne (docs/grafika/ekrany/main_menu.md) – scena glowna gry (project.godot ustawia Rezyser).
# NOWA GRA (potwierdzenie, gdy GameFlow.new_game_needs_confirm()), KONTYNUUJ (aktywne tylko z zapisem),
# USTAWIENIA (nakladka settings_screen), DRZEWKO PERKOW (ekran 09 w trybie menu), WYJSCIE.
# Tlo z istniejacych sprite'ow (demon, klepsydra, lancuchy, plamy – plamy tylko przy krwi pelnej).
# Tytul tekstem Silkscreen 16 (logo brak – Q-011). Zmiana sceny wg Events.flow_state_changed (FlowUi).
extends Control

const SETTINGS := preload("res://scenes/menu/settings_screen.tscn")
const BETWEEN_LIVES := preload("res://scenes/between_lives/between_lives.tscn")
const DEMON := preload("res://assets/sprites/board/demon.png")
const HOURGLASS := preload("res://assets/sprites/board/hourglass.png")
const CHAIN := preload("res://assets/sprites/board/chain.png")
const STAINS: Array[Texture2D] = [
	preload("res://assets/sprites/board/stain1.png"),
	preload("res://assets/sprites/board/stain2.png"),
	preload("res://assets/sprites/board/stain3.png"),
]
const BTN_X := 40
const BTN_Y := 118
const BTN_STEP := 24
const BTN_W := 156

var _buttons: Dictionary = {}   # id -> Button
var _settings: CanvasLayer
var _tree: CanvasLayer
var _confirm: ConfirmDialog
var _stains: Control
var _save_info: Label

@onready var _scene: Control = %Scene
@onready var _menu: Control = %Menu


func _ready() -> void:
	FlowUi.follow_flow(self, FlowUi.MENU_SCENE)
	_build_backdrop()
	_build_title()
	_build_buttons()
	_settings = SETTINGS.instantiate()
	_settings.closed.connect(_on_overlay_closed.bind(&"settings"))
	add_child(_settings)
	_confirm = ConfirmDialog.new()
	_confirm.confirmed.connect(_start_new_game)
	_confirm.cancelled.connect(_on_overlay_closed.bind(&"new"))
	add_child(_confirm)
	Settings.changed.connect(_refresh_stains)
	_refresh()
	var first: Button = _buttons[&"continue"] if FlowUi.has_save() else _buttons[&"new"]
	first.grab_focus()


# --- Tlo ---

func _build_backdrop() -> void:
	# Sciana (ASH) i podloga (VOID-2) prawej czesci; listwa ASH-LIGHT na styku.
	var wall := ColorRect.new()
	wall.color = Pal.ASH
	wall.position = Vector2(352, 0)
	wall.size = Vector2(288, 296)
	wall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scene.add_child(wall)
	var wall_hatch := PatternRect.new().setup(PatternRect.Pattern.HATCH, Pal.ASH, Pal.VOID_2, 8)
	wall_hatch.position = Vector2(352, 0)
	wall_hatch.size = Vector2(288, 296)
	_scene.add_child(wall_hatch)
	var floor_rect := ColorRect.new()
	floor_rect.color = Pal.VOID_2
	floor_rect.position = Vector2(352, 296)
	floor_rect.size = Vector2(288, 64)
	floor_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scene.add_child(floor_rect)
	var rim := ColorRect.new()
	rim.color = Pal.ASH_LIGHT
	rim.position = Vector2(352, 296)
	rim.size = Vector2(288, 1)
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scene.add_child(rim)
	var edge := ColorRect.new()
	edge.color = Pal.VOID
	edge.position = Vector2(350, 0)
	edge.size = Vector2(2, 360)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scene.add_child(edge)
	# Lancuchy (chain.png ×2) zwisajace z sufitu po obu stronach klepsydry.
	for cx: int in [404, 560]:
		var links := 7 if cx == 404 else 5
		for i in links:
			var c := UiUtil.sprite(CHAIN, 2)
			c.position = Vector2(cx, i * 20 - 6)
			_scene.add_child(c)
	# Demon (×4) nad klepsydra (×6) – „zyjesz na jego klepsydrze”.
	var demon := MenuUi.demon_portrait(4)
	demon.position = Vector2(455, 20)
	_scene.add_child(demon)
	var hg := UiUtil.sprite(HOURGLASS, 6)
	hg.name = "Hourglass"
	hg.position = Vector2(454, 120)
	_scene.add_child(hg)
	# Plamy krwi na podlodze – tylko przy krwi pelnej (D-004).
	_stains = Control.new()
	_stains.name = "Stains"
	_stains.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scene.add_child(_stains)
	var spots: Array[Vector3i] = [Vector3i(430, 304, 1), Vector3i(522, 312, 0), Vector3i(586, 302, 2), Vector3i(470, 330, 2)]
	for s in spots:
		var st := UiUtil.sprite(STAINS[s.z], 2)
		st.position = Vector2(s.x, s.y)
		_stains.add_child(st)
	_refresh_stains()


func _refresh_stains() -> void:
	if _stains != null:
		_stains.visible = bool(FlowUi.setting(&"blood_full", true))


func _build_title() -> void:
	var title := Label.new()
	title.name = "Title"
	title.theme_type_variation = &"Heading"
	title.text = "GAME_TITLE"
	title.position = Vector2(BTN_X, 58)
	_menu.add_child(title)
	var bar := ColorRect.new()
	bar.color = Pal.BLOOD
	bar.position = Vector2(BTN_X, 78)
	bar.size = Vector2(BTN_W, 2)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(bar)
	var sub := UiUtil.body(tr("MENU_SUBTITLE"), Pal.SAND)
	sub.name = "Subtitle"
	sub.position = Vector2(BTN_X, 84)
	_menu.add_child(sub)
	var footer := UiUtil.caption(tr("MENU_FOOTER"), Pal.FLESH_DARK)
	footer.name = "Footer"
	footer.position = Vector2(BTN_X, 340)
	_menu.add_child(footer)


func _build_buttons() -> void:
	var with_save := FlowUi.has_save()
	var defs: Array[Array] = [
		[&"new", "MENU_NEW_GAME", &"secondary" if with_save else &"primary"],
		[&"continue", "MENU_CONTINUE", &"primary" if with_save else &"secondary"],
		[&"settings", "MENU_SETTINGS", &"secondary"],
		[&"tree", "MENU_PERK_TREE", &"secondary"],
		[&"quit", "MENU_QUIT", &"secondary"],
	]
	var y := BTN_Y
	for d: Array in defs:
		var b := MenuUi.button(d[1], d[2], BTN_W, 18)
		b.name = String(d[0]).capitalize().replace(" ", "")
		b.position = Vector2(BTN_X, y)
		b.pressed.connect(_on_button.bind(d[0]))
		FlowUi.wire_button(b, d[0] == &"quit")
		_menu.add_child(b)
		_buttons[d[0]] = b
		y += BTN_STEP
		if d[0] == &"continue":
			_save_info = UiUtil.caption("", Pal.FLESH_DARK)
			_save_info.name = "SaveInfo"
			_save_info.position = Vector2(BTN_X + 2, y - 3)
			_menu.add_child(_save_info)
			y += 10


func _refresh() -> void:
	var with_save := FlowUi.has_save()
	var cont := _buttons[&"continue"] as Button
	cont.disabled = not with_save
	cont.focus_mode = Control.FOCUS_ALL if with_save else Control.FOCUS_NONE
	if with_save:
		var goal := int(Run.stat(&"years_goal"))
		_save_info.text = tr("MENU_SAVE_INFO") % [Meta.current_life(), Meta.scars, Meta.years, goal]
		_save_info.add_theme_color_override(&"font_color", Pal.SAND)
	else:
		_save_info.text = tr("MENU_NO_SAVE")
		_save_info.add_theme_color_override(&"font_color", Pal.ASH_LIGHT)


# --- Akcje ---

func _on_button(id: StringName) -> void:
	match id:
		&"new":
			if FlowUi.new_game_needs_confirm():
				_confirm.ask("MENU_CONFIRM_NEW_TITLE", "MENU_CONFIRM_NEW_BODY", "MENU_CONFIRM_NEW_YES", "MENU_CONFIRM_NEW_NO")
			else:
				_start_new_game()
		&"continue":
			if FlowUi.has_save():
				FlowUi.continue_game()
		&"settings":
			_settings.call(&"open")
		&"tree":
			_open_tree()
		&"quit":
			FlowUi.quit_game()


func _start_new_game() -> void:
	FlowUi.new_game()


func _open_tree() -> void:
	if _tree == null:
		_tree = BETWEEN_LIVES.instantiate()
		_tree.set(&"menu_mode", true)
		_tree.connect(&"back_requested", _close_tree)
		add_child(_tree)
	_tree.call(&"open_menu_mode")


func _close_tree() -> void:
	if _tree != null:
		_tree.visible = false
	_refresh()
	_on_overlay_closed(&"tree")


func _on_overlay_closed(from: StringName) -> void:
	var b := _buttons.get(from, null) as Button
	if b != null and not b.disabled:
		b.grab_focus()
