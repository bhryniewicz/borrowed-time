# PerkPickScreen – nakładka „wybierz perk”: trzy druki przydziału (PerkPickForm) nad przyciemnionym polem gry (zlecenie
# autora 22.12.2026); prawy panel z automatem zostaje odkryty, jak przy wyborze losu Ocalonego (23.12.2026).
# WYCOFANY (24.12.2026): perk pokazuje wspólny ChoiceFullscreen + ChoiceOffers.perk; ten ekran żyje już tylko w testach.
# MAKIETA GOTOWA DO PODPIĘCIA: ekran nie zna źródła perków, nie woła GameAPI i nie zatrzymuje piasku – robi to ten,
# kto go otwiera (pauza od `open()` do `closed`). Klik w panel zatrzymuje ten ekran, ale Spacja nadal działa na wajchę
# automatu – blokadę automatu zakłada razem z pauzą ten, kto otwiera.
# Użycie:
#   var s := preload("res://scenes/screens/perk_pick/perk_pick.tscn").instantiate() as PerkPickScreen
#   warstwa.add_child(s); s.open(oferty)
#   s.picked.connect(…)   # indeks oferty, w chwili uderzenia pieczątki – tu decyzja
#   s.closed.connect(…)   # druki zniknęły – tu zdjęcie pauzy i usunięcie ekranu
# Format oferty: nagłówek perk_pick_form.gd. Działa dla 1–3 ofert.
# Przebieg: IN – druki wjeżdżają od dołu po kolei; OPEN – wybór klikiem w dowolne miejsce druku, klawiszem 1–3 albo
# strzałkami + zatwierdzeniem (klawiatura / pad); PICK – jedyną animacją jest pieczątka na wybranym, wszystkie druki
# leżą nieruchomo (autor 23.12.2026); OUT – wygaszenie całego ekranu.
# „Ogranicz ruch”: bez wjazdu, odcisk od razu, samo pojawienie się i zniknięcie.
class_name PerkPickScreen
extends Control

signal picked(index: int)
signal closed

enum St { HIDDEN, IN, OPEN, PICK, OUT }

const GAP := 22.0
const TOP := 150.0  # w kadrze 1080; uniesiony druk zostaje pod sztandarem, pod drukami pasek perków
const FRAME_H := 1080.0
const DIM_A := 0.72
const DIM_S := 0.25
const ENTER_DY := 960.0
const ENTER_S := 0.42
const STAGGER_S := 0.11
const REST_S := 0.85  # druki z pieczątką na wybranym zostają na ekranie (razem ze spadaniem 1 s)
const OUT_S := 0.25

var state := St.HIDDEN
var offers: Array = []
var _forms: Array[PerkPickForm] = []
var _mouse := Vector2(-1, -1)
var _cursor := -1  # wskazany druk (mysz albo strzałki)
var _dim: ColorRect
var _box: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_dim = LevelPaper.rect(Rect2(Vector2.ZERO, size), Color(Pal.VOID_DEEP, DIM_A))
	add_child(_dim)
	_box = Control.new()
	_box.name = "Forms"
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	ScreenBanner.attach(self, "UI_PERK_PICK_TITLE")
	resized.connect(_place)


func forms() -> Array[PerkPickForm]:
	return _forms


func open(p_offers: Array) -> void:
	offers = p_offers
	for f in _forms:
		f.queue_free()
	_forms.clear()
	state = St.HIDDEN
	get_viewport().gui_release_focus()  # strzałki wybierają druk, nie przyciski pod nakładką
	for i in offers.size():
		var f := PerkPickForm.new()
		f.setup(offers[i], i + 1)
		f.chosen.connect(pick.bind(i))
		f.hit.connect(_on_hit.bind(i))
		_box.add_child(f)
		_forms.append(f)
	_place()
	visible = true
	modulate.a = 1.0
	if Settings.reduce_motion:
		_ready_to_pick()
		return
	state = St.IN
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, DIM_S)
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for i in _forms.size():
		var y := _forms[i].position.y
		_forms[i].position.y = y + ENTER_DY
		tw.tween_property(_forms[i], "position:y", y, ENTER_S).set_delay(STAGGER_S * i)
		tw.tween_callback(AudioHub.play.bind("card_flip")).set_delay(STAGGER_S * i)
	tw.chain().tween_callback(_ready_to_pick)


func _ready_to_pick() -> void:
	state = St.OPEN
	_cursor = _under_mouse()


## Wybór druku `i` (klik w druk, klawisz 1–3, zatwierdzenie wskazanego).
func pick(i: int) -> void:
	if state != St.OPEN or i < 0 or i >= _forms.size():
		return
	state = St.PICK
	for k in _forms.size():
		_forms[k].enabled = false
		_forms[k].point(k == i, k != i)
	_forms[i].stamp()


func _on_hit(i: int) -> void:
	picked.emit(i)
	var out := create_tween()
	out.tween_interval(REST_S)
	out.tween_callback(func() -> void: state = St.OUT)
	if not Settings.reduce_motion:
		out.tween_property(self, "modulate:a", 0.0, OUT_S)
	out.tween_callback(_finish)


func _finish() -> void:
	state = St.HIDDEN
	visible = false
	closed.emit()


## Pole gry bez prawego panelu – tyle przyciemnia ekran i tu leżą druki.
func field_rect() -> Rect2:
	return Rect2(0, 0, maxf(0.0, size.x - float(SidePanelJ4.frame_width())), size.y)


func _place() -> void:
	var field := field_rect()
	_dim.size = field.size
	_box.size = field.size
	if state != St.HIDDEN and state != St.OPEN:
		return
	var pitch := PerkPickForm.SIZE.x + GAP
	var w := pitch * _forms.size() - GAP
	var at := Vector2((field.size.x - w) * 0.5, TOP + (size.y - FRAME_H) * 0.5).round()
	for i in _forms.size():
		_forms[i].position = at + Vector2(pitch * i, 0)


func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and visible:
		_mouse = get_global_transform().affine_inverse() * (e as InputEventMouseMotion).position
		_cursor = _under_mouse()


func _under_mouse() -> int:
	for i in _forms.size():
		if Rect2(_forms[i].position, PerkPickForm.SIZE).has_point(_mouse):
			return i
	return -1


func _process(_delta: float) -> void:
	if state != St.OPEN:
		return
	for i in _forms.size():
		_forms[i].point(i == _cursor, _cursor >= 0 and i != _cursor)


func _unhandled_input(e: InputEvent) -> void:
	if state != St.OPEN or _forms.is_empty():
		return
	var n := _forms.size()
	var k := e as InputEventKey
	var number := k.keycode - KEY_1 if k != null and k.pressed and not k.echo else -1
	if e.is_action_pressed(&"ui_right"):
		_cursor = (_cursor + 1) % n
	elif e.is_action_pressed(&"ui_left"):
		_cursor = posmod(_cursor - 1, n) if _cursor >= 0 else n - 1
	elif e.is_action_pressed(&"ui_accept") and _cursor >= 0:
		pick(_cursor)
	elif number >= 0 and number < n:
		pick(number)
	else:
		return
	get_viewport().set_input_as_handled()
