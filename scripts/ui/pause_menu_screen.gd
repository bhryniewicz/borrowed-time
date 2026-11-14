# Menu pauzy HD (M12; 03_ekrany §16 „Menu pauzy” w HD 600 px, spec docs/grafika/ekrany/menu.md). Otwiera je
# `open_menu` (Esc w życiu) → pauza piasku `menu` (logika) → main.gd pokazuje ten ekran. Nakładka na szachownicy
# 1 px `void` (dither), okno PanelMenuWindow: `PAUSED`, `THE SAND STANDS · m:ss`, RESUME (primary), SETTINGS,
# MAIN MENU (zapisuje życie – disabled z `why_disabled` przy otwartej decyzji, ROBOCZE kamienia), QUIT (gdy zapis
# zablokowany – dopisek, że zostaje ostatni autosave). Esc = RESUME (main.gd). Nic nie liczy: stan z menu_json().
# v3 (09.11.2026, render Menu/screens/m12-pause.png): Piwnica pod spodem przyciemniona półprzezroczystym `void`
# (zamiast szachownicy 1 px), okno 600×824, `THE SAND STANDS · m:ss` LabelTitle 24.
class_name PauseMenuScreen
extends Control

var _col: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	MenuBits.dim(self)
	_col = MenuBits.window(self, 600, 16, 824)
	_rebuild()
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void: _rebuild.call_deferred())
	ScreenFit.attach(self)  # Z01: projekt 1920×1080 na wyższym / szerszym ekranie (aspect=expand)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_rebuild.call_deferred()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	UiBits.clear(_col)
	var menu: Dictionary = GameAPI.menu_json()
	var t := MenuBits.title(tr("UI_PAUSE_TITLE"))
	_col.add_child(t)
	var sub := UiBits.label(tr("UI_PAUSE_SAND").format({"time": Hourglass.format_mmss(Run.sand_ticks)}),
		&"LabelTitle", Pal.BONE_SHADE)
	sub.uppercase = true
	_col.add_child(sub)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	_col.add_child(gap)
	var w := 600 - 80
	var resume := MenuBits.action_button(&"resume", "UI_PAUSE_RESUME", &"ButtonPrimary", {}, w)
	_col.add_child(resume)
	var st := MenuBits.button(tr("UI_MENU_SETTINGS"), &"ButtonMenu", w)
	st.pressed.connect(func() -> void:
		AudioHub.play("ui_click")
		get_tree().call_group(&"main", &"show_screen", &"settings"))
	_col.add_child(st)
	var mm := MenuBits.action_button(&"main_menu", "UI_PAUSE_MAIN_MENU", &"ButtonMenu", {}, w)
	_col.add_child(mm)
	var can_save := bool(menu.get("can_save", false))
	var note := UiBits.label(tr("UI_PAUSE_SAVES") if can_save else MenuBits.why_text(MenuBits.find(&"main_menu")),
		&"LabelLabel", Pal.BONE_SHADE if can_save else Pal.FLESH)
	note.uppercase = true
	_col.add_child(note)
	_col.add_child(MenuBits.action_button(&"quit", "UI_MENU_QUIT", &"ButtonMenu", {}, w))
	if not can_save:
		var q := MenuBits.body(tr("UI_PAUSE_QUIT_AUTOSAVE"), Pal.FLESH)
		_col.add_child(q)
	_col.add_child(CharBits.key_hints([[["ESC"], tr("UI_PAUSE_HINT_RESUME")]]))
	resume.grab_focus.call_deferred()
