# M9: Intro przy NOWEJ GRZE (docs/grafika/ekrany/intro.md): ekran ostrzezenia o tresciach (PEGI 18, wybor krwi
# pelna/ograniczona – wymagany, DALEJ aktywne dopiero po wyborze) + 4 plansze w glosie demona (INTRO_SLIDE_1..4).
# Plansze ze sprite'ow planszy (demon, dusza, klepsydra, lancuchy, wahadlo, ofiara, Lata). Krew ograniczona:
# plansza 3 pokazuje czyste wahadlo bez plam (wybor z ostrzezenia dziala od razu – GameFlow.choose_blood).
# Dymek pisze literka po literce (reduce_motion = od razu). DALEJ (Enter/Spacja) dokancza tekst, potem plansza;
# POMIN (Esc) = GameFlow.skip_intro(); ostatnia plansza = GameFlow.finish_intro(blood_full). Scene zmienia FlowUi.
extends Control

const DEMON := preload("res://assets/sprites/board/demon.png")
const SOUL := preload("res://assets/sprites/board/soul.png")
const HOURGLASS := preload("res://assets/sprites/board/hourglass.png")
const HOURGLASS_ALARM := preload("res://assets/sprites/board/hourglassAlarm.png")
const CHAIN := preload("res://assets/sprites/board/chain.png")
const PENDULUM := preload("res://assets/sprites/board/pendulum.png")
const PENDULUM_USED := preload("res://assets/sprites/board/pendulumUsed.png")
const VICTIM_MASK := preload("res://assets/sprites/board/victimMask.png")
const VICTIM_BAG := preload("res://assets/sprites/board/victimBag.png")
const YEARS := preload("res://assets/sprites/board/years.png")
const STAINS: Array[Texture2D] = [
	preload("res://assets/sprites/board/stain1.png"),
	preload("res://assets/sprites/board/stain2.png"),
	preload("res://assets/sprites/board/stain3.png"),
]
const SLIDES := ["INTRO_SLIDE_1", "INTRO_SLIDE_2", "INTRO_SLIDE_3", "INTRO_SLIDE_4"]
const ART := Rect2(40, 24, 560, 200)

## -1 = ekran ostrzezenia, 0..3 = plansze.
var step: int = -1
var _blood_choice: int = -1   # -1 brak wyboru, 1 pelna, 0 ograniczona
var _type_tween: Tween

var _warning: Control
var _choice_full: Button
var _choice_reduced: Button
var _next_warning: Button
var _slides: Control
var _art: Control
var _page: Label
var _text: Label
var _next: Button
var _skip: Button


func _ready() -> void:
	FlowUi.follow_flow(self, FlowUi.INTRO_SCENE)
	var bg := ColorRect.new()
	bg.color = Pal.VOID
	bg.size = Vector2(640, 360)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_build_warning()
	_build_slides()
	show_warning()


# --- Ostrzezenie ---

func _build_warning() -> void:
	_warning = Control.new()
	_warning.name = "Warning"
	_warning.size = Vector2(640, 360)
	_warning.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_warning)
	var panel := MenuUi.centered_panel(Vector2(400, 236))
	panel.name = "Panel"
	_warning.add_child(panel)
	# Znak 18 – kwadrat 30×30 z ramka ALARM (tresc dla doroslych = ostrzezenie).
	var badge := Panel.new()
	badge.name = "Badge"
	badge.position = Vector2(14, 14)
	badge.size = Vector2(30, 30)
	badge.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID, Pal.ALARM, 2))
	panel.add_child(badge)
	var age := Label.new()
	age.theme_type_variation = &"Heading"
	age.text = "18"
	age.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	age.position = Vector2(0, 6)
	age.size = Vector2(30, 16)
	age.add_theme_color_override(&"font_color", Pal.ALARM)
	badge.add_child(age)
	var title := Label.new()
	title.name = "Title"
	title.theme_type_variation = &"Heading"
	title.text = "INTRO_WARNING_TITLE"
	title.position = Vector2(54, 14)
	panel.add_child(title)
	var pegi := UiUtil.caption("PEGI 18", Pal.ALARM)
	pegi.position = Vector2(54, 34)
	panel.add_child(pegi)
	var body := UiUtil.body_native(tr("INTRO_WARNING_BODY"), Pal.BONE_SHADE)
	body.name = "Body"
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.position = Vector2(14, 54)
	body.size = Vector2(372, 60)
	panel.add_child(body)
	var ask := UiUtil.caption(tr("INTRO_BLOOD_ASK"), Pal.BONE)
	ask.name = "Ask"
	ask.position = Vector2(14, 122)
	panel.add_child(ask)
	_choice_full = _blood_option("INTRO_BLOOD_FULL", "INTRO_BLOOD_FULL_DESC", Vector2(14, 134), true)
	panel.add_child(_choice_full)
	_choice_reduced = _blood_option("INTRO_BLOOD_REDUCED", "INTRO_BLOOD_REDUCED_DESC", Vector2(202, 134), false)
	panel.add_child(_choice_reduced)
	var hint := UiUtil.caption(tr("INTRO_BLOOD_HINT"), Pal.FLESH_DARK)
	hint.name = "Hint"
	hint.position = Vector2(14, 208)
	panel.add_child(hint)
	_next_warning = MenuUi.button("INTRO_NEXT", &"primary", 96, 18)
	_next_warning.name = "Next"
	_next_warning.position = Vector2(400 - 14 - 96, 204)
	_next_warning.pressed.connect(_on_warning_next)
	FlowUi.wire_button(_next_warning)
	panel.add_child(_next_warning)


## Karta wyboru krwi 184×64: przycisk toggle; wybrana – ramka BONE 2 px, tlo VOID-2; nazwa Silkscreen, opis Pixelify.
func _blood_option(title_key: String, desc_key: String, pos: Vector2, full: bool) -> Button:
	var b := Button.new()
	b.name = "BloodFull" if full else "BloodReduced"
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_ALL
	b.position = pos
	b.size = Vector2(184, 64)
	var normal := UiUtil.box(Pal.VOID, Pal.ASH_LIGHT, 1)
	var hover := UiUtil.box(Pal.VOID_2, Pal.BONE_SHADE, 1)
	var picked := UiUtil.box(Pal.VOID_2, Pal.BONE, 2)
	b.add_theme_stylebox_override(&"normal", normal)
	b.add_theme_stylebox_override(&"hover", hover)
	b.add_theme_stylebox_override(&"pressed", picked)
	b.add_theme_stylebox_override(&"hover_pressed", picked)
	b.add_theme_stylebox_override(&"focus", UiUtil.frame(Pal.BONE, 1))
	var name_l := UiUtil.caption(tr(title_key), Pal.BONE)
	name_l.name = "Name"
	name_l.position = Vector2(8, 7)
	b.add_child(name_l)
	var desc := UiUtil.body_native(tr(desc_key), Pal.SAND)
	desc.name = "Desc"
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.position = Vector2(8, 19)
	desc.size = Vector2(168, 40)
	desc.max_lines_visible = 3
	b.add_child(desc)
	var mark := ColorRect.new()
	mark.name = "Mark"
	mark.color = Pal.BONE
	mark.position = Vector2(170, 8)
	mark.size = Vector2(6, 6)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.visible = false
	b.add_child(mark)
	b.pressed.connect(_choose_blood.bind(full))
	FlowUi.wire_button(b)
	return b


func show_warning() -> void:
	step = -1
	_warning.visible = true
	_slides.visible = false
	_refresh_choice()
	_choice_full.grab_focus()


func _choose_blood(full: bool) -> void:
	_blood_choice = 1 if full else 0
	_refresh_choice()


func _refresh_choice() -> void:
	_choice_full.set_pressed_no_signal(_blood_choice == 1)
	_choice_reduced.set_pressed_no_signal(_blood_choice == 0)
	(_choice_full.get_node("Mark") as Control).visible = _blood_choice == 1
	(_choice_reduced.get_node("Mark") as Control).visible = _blood_choice == 0
	_next_warning.disabled = _blood_choice < 0


func _on_warning_next() -> void:
	if _blood_choice < 0:
		return
	FlowUi.choose_blood(_blood_choice == 1)
	show_slide(0)


# --- Plansze ---

func _build_slides() -> void:
	_slides = Control.new()
	_slides.name = "Slides"
	_slides.size = Vector2(640, 360)
	_slides.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_slides)
	var frame := Panel.new()
	frame.name = "ArtFrame"
	frame.position = ART.position - Vector2(2, 2)
	frame.size = ART.size + Vector2(4, 4)
	frame.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID_2, Pal.ASH, 2))
	_slides.add_child(frame)
	_art = Control.new()
	_art.name = "Art"
	_art.position = ART.position
	_art.size = ART.size
	_art.clip_contents = true
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slides.add_child(_art)
	_page = UiUtil.caption("", Pal.FLESH_DARK)
	_page.name = "Page"
	_page.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_page.position = Vector2(500, 10)
	_page.size = Vector2(100, 8)
	_slides.add_child(_page)
	var portrait := MenuUi.demon_portrait(2)
	portrait.position = Vector2(40, 236)
	_slides.add_child(portrait)
	var bubble := PanelContainer.new()
	bubble.name = "Bubble"
	bubble.theme_type_variation = &"DemonBubble"
	bubble.position = Vector2(90, 236)
	bubble.size = Vector2(510, 70)
	bubble.custom_minimum_size = Vector2(510, 70)
	_slides.add_child(bubble)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 2)
	bubble.add_child(vb)
	var nm := Label.new()
	nm.theme_type_variation = &"DemonName"
	nm.text = "DEMON_NAME"
	vb.add_child(nm)
	_text = Label.new()
	_text.name = "Text"
	_text.theme_type_variation = &"DemonText"
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(496, 0)
	vb.add_child(_text)
	_skip = MenuUi.button("INTRO_SKIP", &"secondary", 96, 18)
	_skip.name = "Skip"
	_skip.position = Vector2(40, 324)
	_skip.pressed.connect(_on_skip)
	FlowUi.wire_button(_skip, true)
	_slides.add_child(_skip)
	_next = MenuUi.button("INTRO_NEXT", &"primary", 96, 18)
	_next.name = "Next"
	_next.position = Vector2(504, 324)
	_next.pressed.connect(_on_next)
	FlowUi.wire_button(_next)
	_slides.add_child(_next)
	var keys := UiUtil.caption(tr("INTRO_KEYS"), Pal.ASH_LIGHT)
	keys.name = "Keys"
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	keys.position = Vector2(140, 329)
	keys.size = Vector2(360, 8)
	_slides.add_child(keys)


func show_slide(i: int) -> void:
	step = clampi(i, 0, SLIDES.size() - 1)
	_warning.visible = false
	_slides.visible = true
	_page.text = "%d / %d" % [step + 1, SLIDES.size()]
	_next.text = tr("INTRO_START") if step == SLIDES.size() - 1 else tr("INTRO_NEXT")
	_build_art(step)
	if _type_tween != null:
		_type_tween.kill()
	_type_tween = MenuUi.type_text(self, _text, tr(SLIDES[step]))
	_next.grab_focus()


func _is_typing() -> bool:
	return _type_tween != null and _type_tween.is_running()


func _on_next() -> void:
	if step < 0:
		_on_warning_next()
		return
	if _is_typing():
		_type_tween.kill()
		_text.visible_characters = -1
		return
	if step >= SLIDES.size() - 1:
		FlowUi.finish_intro(_blood_choice != 0)
		return
	show_slide(step + 1)


func _on_skip() -> void:
	FlowUi.skip_intro()


func _unhandled_input(event: InputEvent) -> void:
	if step < 0:
		return
	if event.is_action_pressed(&"ui_cancel"):
		FlowUi.sfx(&"ui_back")
		_on_skip()
		get_viewport().set_input_as_handled()


# --- Ilustracje plansz (sprite'y planszy w calkowitej skali, srodek ramki 560×200) ---

func _put(tex: Texture2D, scale: int, pos: Vector2) -> TextureRect:
	var r := UiUtil.sprite(tex, scale)
	r.position = pos
	_art.add_child(r)
	return r


func _chains(xs: Array, links: int) -> void:
	for x: int in xs:
		for k in links:
			_put(CHAIN, 2, Vector2(x, k * 20 - 8))


func _floor() -> void:
	var f := ColorRect.new()
	f.color = Pal.VOID
	f.position = Vector2(0, 168)
	f.size = Vector2(ART.size.x, 32)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.add_child(f)
	var rim := ColorRect.new()
	rim.color = Pal.ASH
	rim.position = Vector2(0, 168)
	rim.size = Vector2(ART.size.x, 1)
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.add_child(rim)


func _build_art(i: int) -> void:
	for c in _art.get_children():
		_art.remove_child(c)
		c.queue_free()
	var blood := bool(FlowUi.setting(&"blood_full", true))
	_floor()
	match i:
		0:
			# Pakt: demon (×6) nad umierajacym (ofiara w worku), dusza w zamian.
			_chains([150, 390], 4)
			var d := MenuUi.demon_portrait(6)
			d.position = Vector2(219, 10)
			_art.add_child(d)
			_put(VICTIM_BAG, 4, Vector2(64, 96))
			_put(SOUL, 5, Vector2(440, 110))
		1:
			# Klepsydra (×7) na lancuchach – zycie to piasek.
			_chains([196, 344], 6)
			_put(HOURGLASS, 7, Vector2(231, 18))
		2:
			# Piwnica: wahadla nad ofiarami w maskach. Krew pelna: wahadlo uzyte + plamy; ograniczona: czyste.
			_chains([60, 500], 5)
			var pend := PENDULUM_USED if blood else PENDULUM
			_put(pend, 5, Vector2(110, 60))
			_put(pend, 5, Vector2(370, 60))
			_put(VICTIM_MASK, 4, Vector2(248, 96))
			if blood:
				_put(STAINS[0], 3, Vector2(150, 176))
				_put(STAINS[2], 3, Vector2(398, 178))
				_put(STAINS[1], 2, Vector2(300, 182))
		3:
			# Dlug: klepsydra w alarmie (czas ucieka) i Lata (×8) do odzyskania.
			_chains([120, 420], 3)
			_put(HOURGLASS_ALARM, 6, Vector2(170, 34))
			_put(YEARS, 8, Vector2(330, 72))
