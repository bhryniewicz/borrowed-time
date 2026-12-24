# Plansza odblokowania Kręgu (ScreenCircleUnlock): sztandar `CIRCLE n · NAZWA` w lewym górnym rogu, na środku lakowa
# pieczęć Kręgu z jego znakiem (`level_case_seal_<n>`), pod nią napis NEW CIRCLE UNLOCKED i jedno zdanie opisu, w
# prawym dolnym rogu CONTINUE. Tło: przygaszona izba akt. Bez ilustracji Kręgów (autor 24.12.2026 wyrzucił je z gry).
# Enter / Esc / Spacja / pad / CONTINUE → `continue_unlock` (ta sama kolejka plansz co postacie).
class_name CircleUnlockScreen
extends Control

const MARGIN := 32
const SEAL := Rect2(832, 350, 256, 256)
const NOTE_Y := 650
const NOTE_W := 1120
const UI_FADE_S := 0.4
const BACK_DIM := 0.6

var args: Dictionary = {}


## `circle` 1…9.
func setup(p_args: Dictionary) -> void:
	args = p_args


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var n := clampi(int(args.get("circle", 1)), 1, 9)
	add_child(LevelPaper.rect(Rect2(0, 0, 1920, 1080), Pal.INK))
	var back := LevelPaper.art(UiAssets.texture(&"level_select_bg", Vector2i(1920, 1080)), Rect2(0, 0, 1920, 1080))
	back.modulate = LevelPaper.shade(BACK_DIM)
	add_child(back)
	var seal := LevelPaper.art(UiAssets.texture(StringName("level_case_seal_%d" % n), Vector2i(128, 128)), SEAL)
	seal.name = "Seal"
	ScreenFit.mark(seal, &"center", &"center")
	add_child(seal)
	var banner := ScreenBanner.attach(self, "UI_CIRCLE_TITLE_%d" % n)
	var note := _note(n)
	add_child(note)
	var b := ArrowButton.forward("UI_CONTINUE_CAPS")
	b.name = "Continue"
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(_continue)
	ScreenFit.mark(b, &"end", &"end")
	add_child(b)
	b.position = Vector2(1920 - MARGIN, 1080 - MARGIN) - b.size
	for c: CanvasItem in [seal, banner, note, b]:
		if not Settings.reduce_motion:
			c.modulate.a = 0.0
			create_tween().tween_property(c, "modulate:a", 1.0, UI_FADE_S)
	ScreenFit.attach(self)


func _note(n: int) -> Control:
	var col := UiBits.vbox(8)
	col.name = "Note"
	col.position = Vector2(960 - NOTE_W * 0.5, NOTE_Y)
	col.custom_minimum_size = Vector2(NOTE_W, 0)
	var row := UiBits.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for part: Array in [["+", Pal.BLOOD], [tr("UI_NEW_CIRCLE_UNLOCKED"), Pal.BONE], ["+", Pal.BLOOD]]:
		var l := UiBits.label(part[0], &"LabelTitle", part[1])
		l.uppercase = true
		CharBits.text_shadow(l, Pal.INK, 3)
		row.add_child(l)
	col.add_child(row)
	var d := UiBits.label(tr("UI_CIRCLE_DESC_%d" % n), &"LabelBody", Pal.BONE_SHADE)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(NOTE_W, 0)
	CharBits.text_shadow(d, Pal.INK, 2)
	col.add_child(d)
	ScreenFit.mark(col, &"center", &"center")
	return col


func _continue() -> void:
	GameAPI.decide({"id": "continue_unlock"})


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or event.is_echo():
		return
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_continue()
