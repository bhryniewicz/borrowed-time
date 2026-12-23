# PerkPickScreen – nakładka „wybierz perk”: trzy druki przydziału (PerkPickForm) nad przyciemnionym polem gry (zlecenie
# autora 22.12.2026); prawy panel z automatem zostaje odkryty, jak przy wyborze losu Ocalonego (23.12.2026).
# MAKIETA GOTOWA DO PODPIĘCIA: ekran nie zna źródła perków, nie woła GameAPI i nie zatrzymuje piasku – robi to ten,
# kto go otwiera (pauza od `open()` do `closed`). Klik w panel zatrzymuje ten ekran, ale Spacja nadal działa na wajchę
# automatu – blokadę automatu zakłada razem z pauzą ten, kto otwiera.
# Użycie:
#   var s := preload("res://scenes/screens/perk_pick/perk_pick.tscn").instantiate() as PerkPickScreen
#   warstwa.add_child(s); s.open(oferty)
#   s.picked.connect(…)   # indeks oferty, w chwili uderzenia pieczątki – tu decyzja
#   s.closed.connect(…)   # druki zniknęły – tu zdjęcie pauzy i usunięcie ekranu
# Format oferty: nagłówek perk_pick_form.gd. Działa dla 1–3 ofert.
# Przebieg: IN – druki wjeżdżają od dołu po kolei; OPEN – wskazany druk unosi się, wybór klikiem w pole pieczątki
# albo klawiszem 1–3; PICK – pieczątka na wybranym, pozostałe odsuwają się na boki; OUT – wybrany zjeżdża na pasek
# perków u dołu.
# „Ogranicz ruch”: bez wjazdów i zjazdów, samo pojawienie się i zniknięcie.
class_name PerkPickScreen
extends Control

signal picked(index: int)
signal closed

enum St { HIDDEN, IN, OPEN, PICK, OUT }

const GAP := SurvivorForms.GAP
const TOP := 150.0  # w kadrze 1080; uniesiony druk zostaje pod sztandarem, pod drukami pasek perków
const FRAME_H := 1080.0
const DIM_A := 0.72
const DIM_S := 0.25
const ENTER_DY := 960.0
const ENTER_S := 0.42
const STAGGER_S := 0.11
const REJECT_DX := 420.0
const REJECT_DEG := 5.0
const REJECT_S := 0.4
const REJECT_AFTER_S := 0.12
const REST_S := 1.0  # wybrany druk z pieczątką zostaje na ekranie
const LEAVE_S := 0.38

var state := St.HIDDEN
var offers: Array = []
var _forms: Array[PerkPickForm] = []
var _mouse := Vector2(-1, -1)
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
	_box.clip_contents = true  # odrzucony druk nie wjeżdża na odkryty panel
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
		state = St.OPEN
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
	tw.chain().tween_callback(func() -> void: state = St.OPEN)


## Wybór druku `i` (pole pieczątki, klawisz 1–3).
func pick(i: int) -> void:
	if state != St.OPEN or i < 0 or i >= _forms.size():
		return
	state = St.PICK
	for k in _forms.size():
		_forms[k].enabled = false
		_forms[k].point(k == i, false)
	_forms[i].move_to_front()
	_forms[i].stamp()


func _on_hit(i: int) -> void:
	picked.emit(i)
	var calm := Settings.reduce_motion
	for k in _forms.size():
		if k == i:
			continue
		var f := _forms[k]
		if calm:
			f.visible = false
			continue
		var side := signf(k - i)
		f.pivot_offset = PerkPickForm.SIZE * 0.5
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.tween_property(f, "position:x", f.position.x + side * REJECT_DX, REJECT_S).set_delay(REJECT_AFTER_S)
		tw.tween_property(f, "rotation_degrees", side * REJECT_DEG, REJECT_S).set_delay(REJECT_AFTER_S)
		tw.tween_property(f, "modulate:a", 0.0, REJECT_S).set_delay(REJECT_AFTER_S)
	var out := create_tween()
	out.tween_interval(REST_S)
	out.tween_callback(func() -> void: state = St.OUT)
	if not calm:
		out.tween_property(_forms[i], "position:y", _forms[i].position.y + ENTER_DY, LEAVE_S) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		out.parallel().tween_property(self, "modulate:a", 0.0, DIM_S).set_delay(LEAVE_S - DIM_S * 0.5)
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


func _process(_delta: float) -> void:
	if state != St.OPEN:
		return
	var hot := -1
	for i in _forms.size():  # pole z fokusem klawiatury też wskazuje swój druk
		if _forms[i].field.has_focus():
			hot = i
	for i in _forms.size():
		if Rect2(_forms[i].position, PerkPickForm.SIZE).has_point(_mouse):
			hot = i
	for i in _forms.size():
		_forms[i].point(i == hot, hot >= 0 and i != hot)


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if state != St.OPEN or k == null or not k.pressed or k.echo:
		return
	var i := k.keycode - KEY_1
	if i >= 0 and i < _forms.size():
		get_viewport().set_input_as_handled()
		pick(i)
