# Komunikator firmowy na cały ekran (samouczek, 27.12.2026): druk pytania na rozmytym tle menu (ASK), rozmyte okno
# programu z kaflem dzwoniącej, falami dzwonka i samą zieloną słuchawką (RING) albo okno rozmowy na cały ekran
# z obrazem prowadzącej i drukiem pierwszej kwestii (CALL). SCENE – samo biuro, bez druku: tło pieczątki na start.
# Nic nie decyduje – sygnały do _hub.gd.
# Wyjście `leave`: okno zjeżdża do małego kafla w rogu, spod niego wychodzi gra.
# „Ogranicz ruch”: bez wjazdu kafla, fal i zmniejszania – sama podmiana.
extends Control

signal answered(yes: bool)
signal taken
signal next_pressed

enum View { NONE, ASK, RING, CALL, SCENE }

const ART := preload("res://scripts/ui/tutorial/tut_art.gd")
const BUTTON := preload("res://scripts/ui/tutorial/tut_button.gd")
const PORTRAIT := preload("res://scripts/ui/tutorial/tut_portrait.gd")
const NOTE := preload("res://scripts/ui/tutorial/tut_note.gd")
const ASK := preload("res://scenes/ui/tutorial/ask_form.tscn")
const BLUR := preload("res://shaders/tutorial_blur.gdshader")
const WAVES := preload("res://scripts/ui/tutorial/call_waves.gd")
const VOICE := preload("res://scripts/ui/tutorial/call_voice.gd")
const BG := &"menu_office"  # to samo tło co w menu, spod którego wychodzi pytanie
const BLUR_PX := 14.0
const BLUR_DIM := 0.08  # grafika menu jest już ciemna
const APP := &"tut_app_bg"
const WIN := &"tut_call_window"
const CARD := &"tut_call_tile"
const AVATAR := &"tut_call_avatar"
const AVATAR_MASK := &"tut_call_avatar_mask"
const VIDEO := &"tut_hr_call"
const DESIGN := Vector2(1920, 1080)
const CARD_AT := Vector2(600, 70)
const CARD_TEXT: Array[Array] = [["title", "UI_TUT_CALL_INCOMING", 24], ["role", "UI_TUT_CALLER_ROLE", 26]]
const VOICE_AT := Vector2(26, -98)  # od lewego dolnego rogu obrazu
const QUIET_S := 0.9  # cisza, zanim zadzwoni
const CARD_IN_S := 0.35
const CARD_DROP := 60.0
const RING_ON_S := 1.0  # dzwoni / milczy
const BLINK_S := 0.25  # słuchawka miga, gdy dzwoni
const RING_OFF_S := 1.1
const SHAKES := 2  # drgania słuchawki w jednym dzwonku
const SHAKE_REST := 0.2  # przerwa między nimi (część drgania)
const SHAKE_HZ := 11.0
const SHAKE_DEG := 15.0
const RING_SFX := "trans_lift_bell"
const LEAVE_S := 0.45
const CLEAR_S := 0.35  # druk pytania zjeżdża z ekranu
const FADE_S := 0.3

var view := View.NONE
var bubble: Control
var portrait: Control
var ask: Control
var buttons: Array[Control] = []
var _bg: TextureRect
var _stage: Control
var _body: Control
var _waves: Control
var _voice: Control
var _timer: Label
var _office: Texture2D
var _t := 0.0
var _rung := -1
var _pick := -1
var _leaving := false
var _tw: Tween  # zjazd do rogu


func _init() -> void:
	name = "CallScreen"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg = TextureRect.new()
	_bg.name = "Office"
	_office = _blurred()
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_bg)
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.size = DESIGN
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	resized.connect(_center)
	_center()


## Rozmyte biuro liczy się raz, w połowie rozmiaru (rozmycie i tak zjada szczegóły).
func _blurred() -> Texture2D:
	var vp := SubViewport.new()
	vp.name = "Blur"
	vp.size = Vector2i(DESIGN * 0.5)
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var src := LevelPaper.art(UiAssets.texture(BG, Vector2i(DESIGN)), Rect2(Vector2.ZERO, DESIGN * 0.5))
	var m := ShaderMaterial.new()
	m.shader = BLUR
	m.set_shader_parameter(&"tint", Pal.VOID_DEEP)
	m.set_shader_parameter(&"radius", BLUR_PX)
	m.set_shader_parameter(&"dim", BLUR_DIM)
	src.material = m
	vp.add_child(src)
	add_child(vp)
	return vp.get_texture()


func _center() -> void:
	_stage.position = ((size - DESIGN) * 0.5).floor()


## Zmienia treść; to samo – nic.
func open(to: View) -> void:
	if view == to and not _leaving:
		return
	view = to
	_leaving = false
	if _tw != null:
		_tw.kill()
	_t = 0.0
	_rung = -1
	_pick = -1
	bubble = null
	portrait = null
	ask = null
	_waves = null
	_voice = null
	_timer = null
	buttons.clear()
	UiBits.clear(_stage)
	visible = to != View.NONE
	match to:
		View.ASK:
			_bg.texture = _office
		View.SCENE:
			_bg.texture = UiAssets.texture(BG, Vector2i(DESIGN))
		_:
			_bg.texture = UiAssets.texture(APP, Vector2i(DESIGN))
	_bg.modulate.a = 1.0
	modulate.a = 1.0
	mouse_filter = Control.MOUSE_FILTER_STOP
	_body = Control.new()
	_body.name = "Body"
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_body)
	match to:
		View.ASK:
			_build_ask()
		View.RING:
			_build_ring()
		View.CALL:
			_build_call()
	_pose()


func _build_ask() -> void:
	AudioHub.play("papyrus_unroll")
	ask = ASK.instantiate() as Control
	_body.position = ((DESIGN - ask.size) * 0.5).round()
	_body.add_child(ask)
	ask.answered.connect(func(yes: bool) -> void: answered.emit(yes))


## Druk pytania zjeżdża, tło wraca do ostrości, potem `then`. Bez druku i przy „Ogranicz ruch” – od razu.
func show_scene(then: Callable) -> void:
	if view != View.ASK or Settings.reduce_motion:
		open(View.SCENE)
		then.call()
		return
	var sharp := _bg.duplicate() as TextureRect
	sharp.texture = UiAssets.texture(BG, Vector2i(DESIGN))
	sharp.modulate.a = 0.0
	_bg.add_child(sharp)
	_tw = create_tween().set_parallel()
	_tw.tween_property(sharp, "modulate:a", 1.0, CLEAR_S)
	_tw.tween_property(_body, "position:y", size.y - _stage.position.y, CLEAR_S) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tw.chain().tween_callback(func() -> void:
		sharp.queue_free()
		open(View.SCENE)
		then.call())


func _build_ring() -> void:
	_body.position = CARD_AT
	_body.add_child(ART.pic(CARD, Vector2.ZERO))
	var at := ART.field(CARD, "avatar")
	_waves = WAVES.new(at.get_center(), at.size.x * 0.5)
	_body.add_child(_waves)
	_body.add_child(PORTRAIT.new(at, PORTRAIT.CAM, AVATAR_MASK))
	_body.add_child(ART.pic(AVATAR, at.position))
	for it in CARD_TEXT:
		var box := ART.field(CARD, it[0])
		var s := tr(it[1])
		var l := ART.typed(s, ART.fit(DocFont.REGULAR, s, it[2], box.size.x), Pal.BONE, box)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if it[0] != "title":
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_body.add_child(l)
	var who := ART.field(CARD, "name")
	var n := tr("UI_TUT_CALLER_NAME")
	var big := ART.typed(n, ART.fit(DocFont.BOLD, n, 44, who.size.x), Pal.BONE, who, true)
	big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(big)
	var yes := BUTTON.strip(&"tut_btn_answer", ART.field(CARD, "answer").position, tr("UI_TUT_ANSWER"))
	yes.name = "Answer"
	yes.pressed.connect(func() -> void: taken.emit())
	buttons = [yes] as Array[Control]
	_body.add_child(yes)


func _build_call() -> void:
	var video := ART.field(WIN, "portrait")
	portrait = PORTRAIT.new(video, VIDEO)
	_body.add_child(portrait)
	_body.add_child(ART.pic(WIN, Vector2.ZERO))
	_body.add_child(ART.title(ScreenBanner.title_case(tr("UI_TUT_APP_TITLE")), 32, ART.field(WIN, "title")))
	_timer = ART.typed("0:00", 24, Pal.BONE, ART.field(WIN, "timer"))
	_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_timer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_body.add_child(_timer)
	_voice = VOICE.new(tr("UI_TUT_CALLER_NAME"), tr("UI_TUT_CALLER_ROLE"))
	_voice.position = Vector2(video.position.x, video.end.y) + VOICE_AT
	_body.add_child(_voice)
	var text := ART.field(WIN, "text")
	bubble = NOTE.new(text.size.x, 28)
	bubble.position = text.position
	bubble.next_pressed.connect(func() -> void: next_pressed.emit())
	_stage.add_child(bubble)


# --- klawisze (_hub.gd) ---

func pick(dir: int) -> void:
	if view == View.ASK:
		ask.pick(dir)
	elif view == View.RING and _t >= QUIET_S:
		_pick = 0 if _pick < 0 else posmod(_pick + dir, buttons.size())
		for i in buttons.size():
			buttons[i].picked = i == _pick


func accept() -> void:
	match view:
		View.ASK:
			ask.accept()
		View.RING:
			if _t < QUIET_S and not Settings.reduce_motion:
				return
			buttons[maxi(0, _pick)].press()
		View.CALL:
			if bubble.typing():
				bubble.finish()
			elif bubble.next.visible:
				bubble.next.press()


## Koniec rozmowy: okno zjeżdża do `to` (środek małego okna na ekranie), reszta gaśnie.
func leave(to: Rect2) -> void:
	if view == View.NONE or _leaving:
		return
	var shrink := view == View.CALL and to.has_area() and not Settings.reduce_motion
	_leaving = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ignore(_stage)
	if Settings.reduce_motion:
		_gone()
		return
	_tw = create_tween().set_parallel()
	_tw.tween_property(self, "modulate:a", 0.0, FADE_S if not shrink else FADE_S * 0.5) \
		.set_delay(LEAVE_S - FADE_S * 0.5 if shrink else 0.0)
	if shrink:  # obraz rozmówczyni trafia środkiem w mały kafel, gra widać od razu
		var video := ART.field(WIN, "portrait")
		var k := to.size.y / video.size.y
		_tw.tween_property(_bg, "modulate:a", 0.0, FADE_S)
		_tw.tween_property(_body, "position", to.get_center() - _stage.position - video.get_center() * k, LEAVE_S) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		_tw.tween_property(_body, "scale", Vector2.ONE * k, LEAVE_S) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		_tw.tween_property(bubble, "modulate:a", 0.0, FADE_S * 0.5)
	_tw.chain().tween_callback(_gone)


func leaving() -> bool:
	return _leaving


func _gone() -> void:
	if _leaving:
		_leaving = false
		open(View.NONE)


static func _ignore(n: Node) -> void:
	for c in n.get_children():
		if c is Control:
			(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ignore(c)


func _process(delta: float) -> void:
	if not visible or _leaving:
		return
	_t += delta
	if portrait != null:
		portrait.talking = bubble.typing()
		_voice.talking = bubble.typing()
		_timer.text = "%d:%02d" % [int(_t) / 60, int(_t) % 60]
	_pose()


## Kafel wjeżdża po chwili ciszy, dzwonek dzwoni seriami: fale od portretu, zielona słuchawka trzęsie się i miga
## aż do odebrania.
func _pose() -> void:
	if view != View.RING:
		return
	var still := Settings.reduce_motion
	var k := 1.0 if still else clampf((_t - QUIET_S) / CARD_IN_S, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - k, 3.0)
	_body.modulate.a = e
	_body.position = CARD_AT + Vector2(0, roundf(CARD_DROP * (1.0 - e)))
	if k <= 0.0:
		return
	var t := _t - (0.0 if still else QUIET_S)
	var n := int(t / (RING_ON_S + RING_OFF_S))
	if n != _rung:
		_rung = n
		AudioHub.play(RING_SFX)
	var ph := fmod(t, RING_ON_S + RING_OFF_S)
	_waves.pose(-1.0 if still else ph / (RING_ON_S + RING_OFF_S))
	buttons[0].picked = _pick == 0 or not still and ph < RING_ON_S and int(ph / BLINK_S) % 2 == 0
	buttons[0].tilt = 0.0 if still else _shake(ph)


## Obrót słuchawki w chwili `ph` dzwonka: serie drgań, które narastają i gasną, potem cisza.
static func _shake(ph: float) -> float:
	if ph >= RING_ON_S:
		return 0.0
	var u := fmod(ph / RING_ON_S * SHAKES, 1.0) / (1.0 - SHAKE_REST)
	return deg_to_rad(SHAKE_DEG) * sin(minf(u, 1.0) * PI) * sin(ph * SHAKE_HZ * TAU)
