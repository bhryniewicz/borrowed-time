# RegulationFullscreen – MAKIETA wyboru ROZPORZĄDZENIA na CAŁY ekran 1920×1080 (Grafik, 24.12.2026; nie wpięta w grę).
# Jak PerkPickScreen, ale przyciemnia też prawy panel: nagłówek nadzoru i 2–3 duże druki (RegulationSheet) obok siebie.
# Ekran nie woła GameAPI i nie zatrzymuje piasku: `open(oferty, linia_stanu)` → `picked(i)` w chwili uderzenia
# pieczątki → `closed` po wygaszeniu. Wybór: klik w dowolne miejsce druku, klawisz 1–3 albo strzałki + zatwierdzenie.
# „Ogranicz ruch”: bez wjazdu, odcisk od razu.
class_name RegulationFullscreen
extends Control

signal picked(index: int)
signal closed

const FRAME := Vector2(1920, 1080)
const HEAD_Y := 22.0
const TOP := 212.0
const GAP := 24.0
const GAP_TWO := 72.0
const DIM_A := 0.84
const BODY_PX := 24
const LINE_PX := 20

var _forms: Array[RegulationSheet] = []
var _cursor := -1
var _open := false  # druki stoją, można wybierać
var _picked := false
var _dim: ColorRect
var _box: Control
var _sub: Label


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
	var head := UiBits.vbox(4)
	head.position.y = HEAD_Y
	head.size.x = FRAME.x
	head.add_child(SurvivorForms.head_label(tr("UI_DECREE_TITLE"), SurvivorForms.TITLE_PX, Pal.BONE))
	head.add_child(SurvivorForms.head_label(tr("UI_DECREE_BODY"), BODY_PX, Pal.BONE_SHADE, false))
	_sub = SurvivorForms.head_label("", LINE_PX, Pal.FLESH)
	head.add_child(_sub)
	_box.add_child(head)
	resized.connect(_place)


func forms() -> Array[RegulationSheet]:
	return _forms


func open(offers: Array, status := "") -> void:
	for f in _forms:
		f.queue_free()
	_forms.clear()
	_cursor = -1
	_open = false
	_picked = false
	_sub.text = status
	get_viewport().gui_release_focus()
	for i in offers.size():
		var f := RegulationSheet.new()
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
	var pitch := RegulationSheet.SIZE.x + gap
	var x := roundf((FRAME.x - pitch * _forms.size() + gap) * 0.5)
	for i in _forms.size():
		_forms[i].position = Vector2(x + pitch * i, TOP)


func _unhandled_input(e: InputEvent) -> void:
	if not _open or _forms.is_empty():
		return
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
	else:
		return
	get_viewport().set_input_as_handled()
