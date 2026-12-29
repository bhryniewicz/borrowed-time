# ChoiceFullscreen – JEDEN wspólny ekran wyboru z druków (autor 24.12.2026): perk, los Ocalonego, nieprawidłowości.
# Przyciemniona jest cała gra razem z prawym panelem; u góry na środku tytuł i jedna linia opisu (bez sztandaru),
# pod nimi 1–4 druki (ChoiceSheet) na środku pełnej szerokości. Treść buduje ChoiceOffers.
# Blokada: warstwa zatrzymuje mysz (STOP), a każdy klawisz i przycisk pada zjada `_input` – automat, zakładki i menu pod
# spodem nic nie dostają, od `open()` do `closed`. Wyjątek: przełączenie pełnego ekranu okna.
# Ekran nie woła GameAPI i nie zatrzymuje piasku – robi to ten, kto go otwiera.
# `open({title, line, icon?}, oferty)` (`icon` – z lewej tytułu)
# → IN (druki od dołu po kolei) → OPEN → klik w druk, klawisz 1–4 albo strzałki +
# zatwierdzenie → PICK (sam stempel; `picked(i)` w chwili uderzenia) → OUT (wygaszenie) → `closed`.
# Wszystko liczone w `_process` (bez tweenów). „Ogranicz ruch”: bez wjazdu i przenikania.
class_name ChoiceFullscreen
extends Control

signal picked(index: int)
signal closed

enum St { HIDDEN, IN, OPEN, PICK, OUT }

const FRAME := Vector2(1920, 1080)
const HEAD_Y := 48.0
const TOP := 188.0
const GAP := 48.0
const SIDE := 20.0  # najmniejszy margines przy czterech drukach
const DIM_A := 0.84
const TITLE_PX := 64
const ICON_K := 2.0  # piksel ikony nagłówka na ekranie
const ICON_GAP := 30.0
const ICON_MID := 100.0  # środek ikony w pionie
const LINE_PX := 26
const DIM_S := 0.25
const ENTER_DY := 920.0
const ENTER_S := 0.42
const STAGGER_S := 0.11
const REST_S := 0.85  # druki z pieczątką na wybranym zostają na ekranie
const OUT_S := 0.25
const PASS := &"toggle_fullscreen"  # okno / pełny ekran – nie dotyczy gry

var state := St.HIDDEN
var _t := 0.0
var _hit := false  # stempel już uderzył, `_t` liczy REST_S
var _forms: Array[ChoiceSheet] = []
var _flipped := 0  # ile druków już zaszeleściło przy wjeździe
var _cursor := -1
var _dim: ColorRect
var _box: Control
var _head: VBoxContainer
var _icon: TextureRect
var _title: Label
var _line: Label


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
	var head := UiBits.vbox(0)
	head.name = "Head"
	head.position.y = HEAD_Y
	head.size.x = FRAME.x
	_title = head_label("", TITLE_PX, Pal.BONE)
	_line = head_label("", LINE_PX, Pal.BONE_SHADE, false)
	head.add_child(_title)
	head.add_child(_line)
	_box.add_child(head)
	_head = head
	_icon = LevelPaper.art(null, Rect2())
	_icon.name = "HeadIcon"
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_box.add_child(_icon)
	resized.connect(_place)


## Napis nagłówka nad drukami: krój dokumentów, jasny na przyciemnionym tle.
static func head_label(s: String, px: int, col: Color, upper := true) -> Label:
	var l := LevelPaper.ink(s, px, col, Rect2(), HORIZONTAL_ALIGNMENT_CENTER)
	l.uppercase = upper
	DocFont.apply(l, px)
	return l


func forms() -> Array[ChoiceSheet]:
	return _forms


func open(head: Dictionary, offers: Array) -> void:
	_clear()
	_title.text = str(head.get("title", ""))
	_line.text = str(head.get("line", ""))
	_set_icon(StringName(str(head.get("icon", ""))))
	get_viewport().gui_release_focus()
	for i in offers.size():
		var f := _new_sheet()
		f.setup(offers[i], i + 1)
		f.chosen.connect(pick.bind(i))
		f.hit.connect(_on_hit.bind(i))
		f.mouse_entered.connect(_point.bind(i))
		f.mouse_exited.connect(func() -> void:
			if _cursor == i:
				_point(-1))
		_box.add_child(f)
		_forms.append(f)
	state = St.IN
	_t = 0.0
	visible = true
	if Settings.reduce_motion:
		_ready_to_pick()
	_place()


## Ikona obok nagłówka; razem z napisami stoi na środku ekranu.
func _set_icon(id: StringName) -> void:
	_icon.visible = id != &""
	_head.position.x = 0.0
	if not _icon.visible:
		return
	var src := UiAssets.texture(id)
	var cut := AtlasTexture.new()
	cut.atlas = src
	cut.region = ChoiceSheet._used(id, src)
	_icon.texture = cut
	_icon.size = cut.region.size * ICON_K
	var text_w := maxf(_title.get_minimum_size().x, _line.get_minimum_size().x)
	_head.position.x = roundf((_icon.size.x + ICON_GAP) * 0.5)
	_icon.position = Vector2(roundf((FRAME.x - text_w - ICON_GAP - _icon.size.x) * 0.5),
		roundf(ICON_MID - _icon.size.y * 0.5))


## Druk na ekranie; pochodny ekran może podać własny rodzaj.
func _new_sheet() -> ChoiceSheet:
	return ChoiceSheet.new()


## Zamknięcie z zewnątrz (koniec życia): od razu, bez `closed`.
func drop() -> void:
	state = St.HIDDEN
	visible = false
	_clear()


func pick(i: int) -> void:
	if state != St.OPEN or i < 0 or i >= _forms.size():
		return
	if not _forms[i].available():
		AudioHub.play("ui_error")
		return
	_point(i)
	state = St.PICK
	_hit = false
	for f in _forms:
		f.enabled = false
	_forms[i].stamp()


func _clear() -> void:
	for f in _forms:
		f.queue_free()
	_forms.clear()
	_cursor = -1
	_flipped = 0


func _ready_to_pick() -> void:
	state = St.OPEN
	for f in _forms:
		f.enabled = f.available()
	_point(_cursor)


func _on_hit(i: int) -> void:
	_hit = true
	_t = 0.0
	picked.emit(i)


func _process(delta: float) -> void:
	if state == St.HIDDEN:
		return
	_t += delta
	match state:
		St.IN:
			if _t >= ENTER_S + STAGGER_S * float(maxi(0, _forms.size() - 1)):
				_ready_to_pick()
			_place()
		St.PICK:
			if _hit and _t >= REST_S:
				state = St.OUT
				_t = 0.0
		St.OUT:
			if Settings.reduce_motion or _t >= OUT_S:
				drop()
				closed.emit()
				return
	modulate.a = _alpha()


func _alpha() -> float:
	if Settings.reduce_motion:
		return 1.0
	match state:
		St.IN:
			return clampf(_t / DIM_S, 0.0, 1.0)
		St.OUT:
			return 1.0 - clampf(_t / OUT_S, 0.0, 1.0)
	return 1.0


func _point(i: int) -> void:
	if state in [St.PICK, St.OUT]:
		return  # po wyborze wskazany zostaje wybrany druk
	_cursor = i
	var lit := i >= 0 and _forms[i].available()
	for k in _forms.size():
		_forms[k].point(k == i, lit and k != i)


## Kadr 1920×1080 na środku większego okna; przy wjeździe druki jadą od dołu jeden po drugim.
func _place() -> void:
	modulate.a = _alpha()
	_box.position = ((size - FRAME) * 0.5).round()
	var n := _forms.size()
	if n == 0:
		return
	var w := ChoiceSheet.SIZE.x
	var gap := GAP if n == 1 else minf(GAP, floorf((FRAME.x - SIDE * 2.0 - w * n) / (n - 1)))
	var x := roundf((FRAME.x - (w + gap) * n + gap) * 0.5)
	for i in n:
		var t := clampf((_t - STAGGER_S * i) / ENTER_S, 0.0, 1.0) if state == St.IN else 1.0
		if state == St.IN and i >= _flipped and _t >= STAGGER_S * i:
			_flipped += 1
			AudioHub.play("card_flip")
		_forms[i].position = Vector2(x + (w + gap) * i, TOP + roundf(ENTER_DY * pow(1.0 - t, 3.0)))


## Klawisze i pad: wszystko, co nie jest wyborem, przepada – pod spodem nic się nie uruchomi.
func _input(e: InputEvent) -> void:
	if not visible or e is InputEventMouse or e.is_action(PASS):
		return
	if state == St.OPEN and not _forms.is_empty():
		_choose(e)
	get_viewport().set_input_as_handled()


func _choose(e: InputEvent) -> void:
	var k := e as InputEventKey
	var number := k.keycode - KEY_1 if k != null and k.pressed and not k.echo else -1
	if e.is_action_pressed(&"ui_right"):
		_step_cursor(1)
	elif e.is_action_pressed(&"ui_left"):
		_step_cursor(-1)
	elif _is_accept(e) and _cursor >= 0:
		pick(_cursor)
	elif number >= 0 and number < _forms.size():
		pick(number)


## Zatwierdzenie; wbudowane `ui_accept` nie ma przycisku A pada.
static func _is_accept(e: InputEvent) -> bool:
	var b := e as InputEventJoypadButton
	return e.is_action_pressed(&"ui_accept") or (b != null and b.pressed and b.button_index == JOY_BUTTON_A)


## Następny dostępny druk w stronę `dir`; bez wskazanego – pierwszy z tej strony.
func _step_cursor(dir: int) -> void:
	var n := _forms.size()
	var i := _cursor if _cursor >= 0 else (-1 if dir > 0 else 0)
	for k in n:
		i = posmod(i + dir, n)
		if _forms[i].available():
			_point(i)
			return
