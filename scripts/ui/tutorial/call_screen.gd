# Rozmównica na cały ekran (samouczek, 26.12.2026): rozmyte biuro (shaders/tutorial_blur.gdshader), a na nim druk
# pytania (ASK), karta połączenia przychodzącego z dzwonkiem (RING) albo duże okno rozmowy z dymkiem (CALL).
# Nic nie decyduje – sygnały do _hub.gd. Wyjście `leave`: okno zjeżdża do rogu, biuro gaśnie.
# „Ogranicz ruch”: bez wjazdu karty, drgania dzwonka i zmniejszania – sama podmiana.
extends Control

signal answered(yes: bool)
signal taken
signal declined
signal next_pressed
signal skip_pressed

enum View { NONE, ASK, RING, CALL }

const ART := preload("res://scripts/ui/tutorial/tut_art.gd")
const BUTTON := preload("res://scripts/ui/tutorial/tut_button.gd")
const PORTRAIT := preload("res://scripts/ui/tutorial/tut_portrait.gd")
const BUBBLE := preload("res://scripts/ui/tutorial/tut_bubble.gd")
const ASK := preload("res://scenes/ui/tutorial/ask_form.tscn")
const BLUR := preload("res://shaders/tutorial_blur.gdshader")
const BG := &"tut_bg_office"
const WIN := &"tut_call_window"
const CARD := &"tut_call_incoming"
const BELL := &"tut_call_ring"
const DESIGN := Vector2(1920, 1080)
const CARD_AT := Vector2(640, 398)
const WIN_AT := Vector2(250, 240)
const BUBBLE_AT := Vector2(1006, 330)
const BUBBLE_W := 660.0
const QUIET_S := 0.9  # cisza, zanim zadzwoni
const CARD_IN_S := 0.35
const CARD_DROP := 60.0
const RING_ON_S := 1.0  # dzwoni / milczy
const RING_OFF_S := 1.1
const RING_SFX := "trans_lift_bell"
const LEAVE_S := 0.45
const FADE_S := 0.3

var view := View.NONE
var bubble: Control
var portrait: Control
var ask: Control
var buttons: Array[Control] = []
var _bg: TextureRect
var _stage: Control
var _body: Control
var _bell: TextureRect
var _t := 0.0
var _rung := -1
var _pick := -1
var _leaving := false


func _init() -> void:
	name = "CallScreen"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg = TextureRect.new()
	_bg.name = "Office"
	_bg.texture = _blurred()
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
	_t = 0.0
	_rung = -1
	_pick = -1
	bubble = null
	portrait = null
	ask = null
	_bell = null
	buttons.clear()
	UiBits.clear(_stage)
	visible = to != View.NONE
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


func _build_ring() -> void:
	_body.position = CARD_AT
	var face := PORTRAIT.new(ART.field(CARD, "thumb"), true)
	_body.add_child(face)
	_body.add_child(ART.pic(CARD, Vector2.ZERO))
	_bell = TextureRect.new()
	_bell.name = "Bell"
	_bell.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_bell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bell.texture = ART.cell(BELL, 0)
	_bell.position = ART.field(CARD, "ring").position
	_body.add_child(_bell)
	var r := ART.field(CARD, "text").grow_individual(-14, -8, -10, -8)
	var y := r.position.y
	for it: Array in [["UI_TUT_CALL_INCOMING", 16, Pal.FLESH, 24.0], ["UI_TUT_CALLER_NAME", 36, Pal.BONE, 54.0],
			["UI_TUT_CALLER_ROLE", 18, Pal.BONE_SHADE, 34.0], ["UI_TUT_CALL_DESC", 17, Pal.FLESH, 60.0]]:
		var box := Rect2(r.position.x, y, r.size.x, it[3])
		var s := tr(it[0])
		if it[0] == "UI_TUT_CALLER_NAME":
			_body.add_child(ART.title(s, ART.fit(ScreenBanner.title_font(), s, it[1], box.size.x), box))
		elif it[0] == "UI_TUT_CALL_DESC":
			_body.add_child(ART.typed(s, it[1], it[2], box, false, true))
		else:
			_body.add_child(ART.typed(s, ART.fit(DocFont.REGULAR, s, it[1], box.size.x), it[2], box))
		y += float(it[3])
	var yes := BUTTON.strip(&"tut_btn_answer", ART.field(CARD, "answer").position, tr("UI_TUT_ANSWER"))
	yes.name = "Answer"
	yes.pressed.connect(func() -> void: taken.emit())
	var no := BUTTON.strip(&"tut_btn_decline", ART.field(CARD, "decline").position, tr("UI_TUT_DECLINE"))
	no.name = "Decline"
	no.sound = "ui_back"
	no.pressed.connect(func() -> void: declined.emit())
	buttons = [yes, no] as Array[Control]
	for b in buttons:
		_body.add_child(b)


func _build_call() -> void:
	_body.position = WIN_AT
	portrait = PORTRAIT.new(ART.field(WIN, "portrait"))
	_body.add_child(portrait)
	_body.add_child(ART.pic(WIN, Vector2.ZERO))
	var head := "%s · %s" % [ScreenBanner.title_case(tr("UI_TUT_APP_TITLE")), tr("UI_TUT_CALLER_NAME")]
	_body.add_child(ART.title(head, 26, ART.field(WIN, "title").grow_individual(-12, 0, 0, 0)))
	var x := BUTTON.strip(&"tut_btn_close", ART.field(WIN, "close").position)
	x.name = "Close"
	x.sound = "ui_back"
	x.tooltip_text = tr("UI_TUT_CLOSE_TIP")
	x.pressed.connect(func() -> void: skip_pressed.emit())
	_body.add_child(x)
	bubble = BUBBLE.new(&"tut_bubble", BUBBLE_W, 30)
	bubble.position = BUBBLE_AT
	bubble.next_pressed.connect(func() -> void: next_pressed.emit())
	bubble.skip_pressed.connect(func() -> void: skip_pressed.emit())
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
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "modulate:a", 0.0, FADE_S).set_delay(LEAVE_S - FADE_S if shrink else 0.0)
	if shrink:
		var w := UiAssets.texture(WIN).get_width()
		tw.tween_property(_body, "position", to.position - _stage.position, LEAVE_S) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(_body, "scale", Vector2.ONE * (to.size.x / w), LEAVE_S) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(bubble, "modulate:a", 0.0, FADE_S * 0.5)
	tw.chain().tween_callback(_gone)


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
	_pose()


## Karta wjeżdża po chwili ciszy, dzwonek dzwoni seriami.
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
	var f := int(ph * float(UiAssets.entry(BELL).get("fps", 16))) % int(UiAssets.entry(BELL)["frames"])
	_bell.texture = ART.cell(BELL, f if ph < RING_ON_S and not still else 0)
