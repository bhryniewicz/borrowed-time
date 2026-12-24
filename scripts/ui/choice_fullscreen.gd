# ChoiceFullscreen – MAKIETA wspólnego wyboru na CAŁY ekran (Grafik, 24.12.2026; nie wpięta w grę): perk, los
# Ocalonego, rozporządzenie i piętro w jednym układzie. Przyciemniona jest cała gra razem z prawym panelem, na wierzchu
# tylko nagłówek i 1–3 druki (ChoiceSheet).
# Blokada: warstwa zatrzymuje mysz (STOP), a każdy klawisz i przycisk pada zjada `_input` – automat, zakładki i menu pod
# spodem nic nie dostają, od `open()` do `closed`. Wyjątek: przełączenie pełnego ekranu okna.
# Ekran nie woła GameAPI i nie zatrzymuje piasku – robi to ten, kto go otwiera.
# `open({title, line, banner}, oferty)`: `banner` = false – wariant A, sam napis i jedna linia opisu; true – wariant B,
# sztandar. → `picked(i)` w chwili uderzenia pieczątki → `closed` po wygaszeniu.
# Wybór: klik w dowolne miejsce druku, klawisz 1–3 albo strzałki + zatwierdzenie. „Ogranicz ruch”: bez wjazdu.
class_name ChoiceFullscreen
extends Control

signal picked(index: int)
signal closed

const FRAME := Vector2(1920, 1080)
const HEAD_Y := 28.0
const TOP := 206.0
const GAP := 36.0
const GAP_TWO := 96.0
const DIM_A := 0.84
const LINE_PX := 26
const PASS := &"toggle_fullscreen"  # okno / pełny ekran – nie dotyczy gry

var _forms: Array[ChoiceSheet] = []
var _cursor := -1
var _open := false  # druki stoją, można wybierać
var _picked := false
var _dim: ColorRect
var _box: Control
var _head: VBoxContainer
var _title: Label
var _line: Label
var _banner: ScreenBanner


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_dim = LevelPaper.rect(Rect2(), Color(Pal.VOID_DEEP, DIM_A))
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	_box = Control.new()
	_box.name = "Forms"
	_box.size = FRAME
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	_head = UiBits.vbox(4)
	_head.position.y = HEAD_Y
	_head.size.x = FRAME.x
	_title = SurvivorForms.head_label("", SurvivorForms.TITLE_PX, Pal.BONE)
	_line = SurvivorForms.head_label("", LINE_PX, Pal.BONE_SHADE, false)
	_head.add_child(_title)
	_head.add_child(_line)
	_box.add_child(_head)
	_banner = ScreenBanner.attach(self, "")
	resized.connect(_place)


func forms() -> Array[ChoiceSheet]:
	return _forms


func open(head: Dictionary, offers: Array) -> void:
	for f in _forms:
		f.queue_free()
	_forms.clear()
	_cursor = -1
	_open = false
	_picked = false
	_title.text = str(head.get("title", ""))
	_line.text = str(head.get("line", ""))
	_banner.set_title(_title.text)
	_banner.visible = bool(head.get("banner", false))
	_head.visible = not _banner.visible
	get_viewport().gui_release_focus()
	for i in offers.size():
		var f := ChoiceSheet.new()
		f.setup(offers[i], i + 1)
		f.chosen.connect(pick.bind(i))
		f.hit.connect(_on_hit.bind(i))
		f.mouse_entered.connect(_point.bind(i))
		f.mouse_exited.connect(func() -> void:
			if _cursor == i:
				_point(-1))
		_box.add_child(f)
		_forms.append(f)
	_place()
	visible = true
	modulate.a = 1.0
	if Settings.reduce_motion:
		_ready_to_pick()
		return
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, PerkPickScreen.DIM_S)
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for i in _forms.size():
		_forms[i].position.y += PerkPickScreen.ENTER_DY
		tw.tween_property(_forms[i], "position:y", TOP, PerkPickScreen.ENTER_S) \
			.set_delay(PerkPickScreen.STAGGER_S * i)
		tw.tween_callback(AudioHub.play.bind("card_flip")).set_delay(PerkPickScreen.STAGGER_S * i)
	tw.chain().tween_callback(_ready_to_pick)


func pick(i: int) -> void:
	if not _open or i < 0 or i >= _forms.size():
		return
	_open = false
	_point(i)
	_picked = true
	for f in _forms:
		f.enabled = false
	_forms[i].stamp()


func _ready_to_pick() -> void:
	_open = true
	for f in _forms:
		f.enabled = true
	_point(_cursor)


func _on_hit(i: int) -> void:
	picked.emit(i)
	var out := create_tween()
	out.tween_interval(PerkPickScreen.REST_S)
	if not Settings.reduce_motion:
		out.tween_property(self, "modulate:a", 0.0, PerkPickScreen.OUT_S)
	out.tween_callback(func() -> void:
		visible = false
		closed.emit())


func _point(i: int) -> void:
	_cursor = i
	if _picked:
		return  # po wyborze wskazany zostaje wybrany druk
	for k in _forms.size():
		_forms[k].point(k == i, i >= 0 and k != i)


## Kadr 1920×1080 na środku większego okna.
func _place() -> void:
	_box.position = ((size - FRAME) * 0.5).round()
	var gap := GAP_TWO if _forms.size() == 2 else GAP
	var pitch := ChoiceSheet.SIZE.x + gap
	var x := roundf((FRAME.x - pitch * _forms.size() + gap) * 0.5)
	for i in _forms.size():
		_forms[i].position = Vector2(x + pitch * i, TOP)


## Klawisze i pad: wszystko, co nie jest wyborem, przepada – pod spodem nic się nie uruchomi.
func _input(e: InputEvent) -> void:
	if not visible or e is InputEventMouse or e.is_action(PASS):
		return
	if _open and not _forms.is_empty():
		_choose(e)
	get_viewport().set_input_as_handled()


func _choose(e: InputEvent) -> void:
	var n := _forms.size()
	var k := e as InputEventKey
	var number := k.keycode - KEY_1 if k != null and k.pressed and not k.echo else -1
	if e.is_action_pressed(&"ui_right"):
		_point((_cursor + 1) % n)
	elif e.is_action_pressed(&"ui_left"):
		_point(posmod(_cursor - 1, n) if _cursor >= 0 else n - 1)
	elif e.is_action_pressed(&"ui_accept") and _cursor >= 0:
		pick(_cursor)
	elif number >= 0 and number < n:
		pick(number)
