# Ostrzeżenie o treściach HD (M12; 03_ekrany §16 „Intro – ostrzeżenie” w HD, spec docs/grafika/ekrany/menu.md).
# Raz na instalację, przed intro (main.gd: !Settings.content_warning_seen). Znak „18” w ramce `alarm` (utrata /
# zagrożenie – treści dla dorosłych), PEGI 18, akapit i jedna plansza intro v3 `intro_cellar` (filtr liniowy).
# D270 (22.11.2026): krew zawsze pełna – bez wyboru trybu krwi; CONTINUE aktywne od razu →
# Settings.set_value(content_warning_seen, true) – main.gd idzie dalej.
# v3 (09.11.2026, render Menu/screens/m12-warning.png): okno 1320×824, „18” LabelTimer w ramce `alarm`, tytuł
# „WARNING · PEGI 18” w jednym wierszu.
class_name ContentWarningScreen
extends Control

const WIN_W := 1320
const ART_H := 400  # plansza `intro_cellar` (1680×600) na szerokość okna, przycięta (cover)

var _continue: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	MenuBits.backdrop(self)
	_build()
	ScreenFit.attach(self)  # Z01: projekt 1920×1080 na wyższym / szerszym ekranie (aspect=expand)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		for c in get_children():
			c.queue_free()
		MenuBits.backdrop.call_deferred(self)
		_build.call_deferred()


func _build() -> void:
	var col := MenuBits.window(self, WIN_W, 24, 824)
	var head := UiBits.hbox(28)
	head.alignment = BoxContainer.ALIGNMENT_BEGIN
	var badge := UiBits.panel(&"PanelMenuAlarm")
	badge.custom_minimum_size = Vector2(120, 96)
	var n := UiBits.label("18", &"LabelTimer", Pal.ALARM)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(n)
	head.add_child(badge)
	var t := UiBits.label("%s · PEGI 18" % tr("UI_WARN_TITLE"), &"LabelPlaque", Pal.BONE)
	t.uppercase = true
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(t)
	col.add_child(head)
	col.add_child(MenuBits.body(tr("UI_WARN_BODY")))
	var art := MenuBits.art(&"intro_cellar", Vector2(0, ART_H))
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(art)
	var foot := UiBits.hbox(18)
	foot.alignment = BoxContainer.ALIGNMENT_END
	_continue = MenuBits.button(tr("UI_CONTINUE_CAPS"), &"ButtonPrimary", 240)
	_continue.pressed.connect(func() -> void:
		AudioHub.play("ui_click")
		Settings.set_value(&"content_warning_seen", true))
	foot.add_child(_continue)
	col.add_child(foot)
	_continue.grab_focus.call_deferred()
