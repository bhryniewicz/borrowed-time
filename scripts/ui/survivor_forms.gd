# SurvivorForms – wybór losu Ocalonego na drukach UNDEVIL INC. (autor 21.12.2026: „mechanika wyboru z 3
# papirusów – Alembik, Kat, Spowiednik”): przyciemnione pole gry, nagłówek (sam napis) i tyle druków
# (SurvivorForm) obok siebie, ile opcji (SurvivorOptions). Klasa bazowa – skąd Ocalony, kiedy otworzyć i pauzę
# określa pochodna: ReelSurvivorChoice (automat, piasek stoi). Wybór = klik w dowolne miejsce druku, klawisz jego
# numeru albo strzałki + zatwierdzenie (klawiatura / pad) → `GameAPI.decide` w chwili uderzenia pieczątki.
# Oś czasu: IN – przyciemnienie i druki od dołu co STAGGER_S; OPEN; PICK – sam stempel, wszystkie druki leżą nieruchomo
# (autor 23.12.2026: „tylko stempel animacją, nic więcej”); OUT – wygaszenie całego ekranu. „Ogranicz ruch”: odcisk od
# razu, widać go PICK_RM_S, przenikanie RM_FADE_S. UI nic nie liczy.
class_name SurvivorForms
extends Control

enum St { HIDDEN, IN, OPEN, PICK, OUT }

const LAYER := 2
const GAP := 22.0
const FORMS_TOP := 182.0  # górna krawędź druków w kadrze 1080; dół druków nad paskiem perków
const HEAD_Y := 44.0
const IN_S := 0.25
const STAGGER_S := 0.10
const PICK_S := 1.0  # stempel i chwila z odciskiem
const PICK_RM_S := 0.5
const OUT_S := 0.25
const RM_FADE_S := 0.20
const DIM_A := 0.78
const TITLE_PX := 64  # nagłówek krojem tytułu druku, podpis krojem opisu
const SUB_PX := 26

var state := St.HIDDEN
var _t := 0.0
var _cursor := -1  # druk wskazany ostatnio: strzałką albo myszą
var _picked := ""
var _decided := false
var _options: Array[Dictionary] = []
var _forms: Array[SurvivorForm] = []
var _dim: Control
var _head: VBoxContainer
var _sub: Label
var _box: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_dim = Control.new()
	_dim.name = "Dim"
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP  # pole gry pod wyborem nieklikalne
	_dim.draw.connect(_draw_dim)
	add_child(_dim)
	_head = UiBits.vbox(0)
	_head.name = "Head"
	_head.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_head)
	_head.add_child(head_label(tr("UI_REEL_SURVIVOR_TITLE"), TITLE_PX, Pal.BONE))
	_sub = head_label("", SUB_PX, Pal.BONE_SHADE)
	_head.add_child(_sub)
	_box = Control.new()
	_box.name = "Forms"
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)


## Napis nagłówka nad drukami: krój dokumentów, jasny na przyciemnionym tle.
static func head_label(s: String, px: int, col: Color, upper := true) -> Label:
	var l := LevelPaper.ink(s, px, col, Rect2(), HORIZONTAL_ALIGNMENT_CENTER)
	l.uppercase = upper
	DocFont.apply(l, px)
	return l


# --- do nadpisania w pochodnych ---

## Górne krawędzie nagłówka i druków w kadrze 1080.
func _head_y() -> float:
	return HEAD_Y


func _forms_top() -> float:
	return FORMS_TOP


## Świeże opcje z akcji GameAPI.
func _read_options() -> Array[Dictionary]:
	return []


## Jeden druk opcji.
func _new_form(o: Dictionary) -> SurvivorForm:
	return SurvivorForm.new(o)


## Podpis pod nagłówkiem.
func _sub_text() -> String:
	return tr("UI_REEL_SURVIVOR_SUB")


## Po wykonanej decyzji / po zniknięciu ekranu.
func _after_decide(_ok: bool) -> void:
	pass


func _after_close() -> void:
	pass


# --- przebieg ---

func forms() -> Array[SurvivorForm]:
	return _forms


func _show_forms() -> void:
	_clear_forms()
	_picked = ""
	_decided = false
	_cursor = -1
	get_viewport().gui_release_focus()  # strzałki wybierają druk, nie przyciski pod nakładką
	for i in _options.size():
		var f := _new_form(_options[i])
		f.chosen.connect(_on_chosen)
		f.hit.connect(_on_form_hit)
		f.mouse_entered.connect(_point.bind(i, false))
		f.visible = Settings.reduce_motion
		_box.add_child(f)
		_forms.append(f)
	_sub.text = _sub_text()
	state = St.IN
	_t = 0.0
	visible = true
	_animate()


func _in_total() -> float:
	if Settings.reduce_motion:
		return RM_FADE_S
	return IN_S * 0.5 + STAGGER_S * float(maxi(0, _forms.size() - 1)) + SurvivorForm.UNFOLD_S


## Krok stanów pokazu (poza HIDDEN); wołany z `_process` pochodnych.
func _step(delta: float) -> void:
	_t += delta
	match state:
		St.IN:
			_start_forms()
			if _t >= _in_total():
				state = St.OPEN
				for f in _forms:
					f.interactive = true
		St.PICK:
			if _t >= (PICK_RM_S if Settings.reduce_motion else PICK_S):
				_decide()
				state = St.OUT
				_t = 0.0
		St.OUT:
			if _t >= (RM_FADE_S if Settings.reduce_motion else OUT_S):
				_close_now()
				return
	var hot: SurvivorForm = null
	for f in _forms:
		if f.hovering and f.interactive and f.available():
			hot = f
	for f in _forms:
		f.muted = (hot != null and hot != f) or (state in [St.PICK, St.OUT] and str(f.opt["key"]) != _picked)
	_animate()


func _start_forms() -> void:
	for i in _forms.size():
		if _forms[i].visible or _t < IN_S * 0.5 + STAGGER_S * float(i):
			continue
		_forms[i].visible = true
		_forms[i].play(&"unfold")
		AudioHub.play("card_flip")


func _on_chosen(key: String) -> void:
	if state != St.OPEN:
		return
	_options = _read_options()
	if _option(key).is_empty() or not bool(_option(key)["enabled"]):
		AudioHub.play("ui_error")
		return
	_picked = key
	_decided = false
	state = St.PICK
	_t = 0.0
	for f in _forms:
		f.interactive = false
		if str(f.opt["key"]) == key:
			f.play(&"stamp")


## Uderzenie pieczątki: decyzja. Pozostałe druki zostają na miejscu do wygaszenia ekranu.
func _on_form_hit() -> void:
	AudioHub.play("stamp_hit")
	_decide()


func _option(key: String) -> Dictionary:
	for o in _options:
		if o["key"] == key:
			return o
	return {}


func _decide() -> void:
	if _decided or _picked == "":
		return
	_decided = true
	var r := SurvivorBits.decide(_option(_picked).get("action", {}))
	if not bool(r.get("ok", false)):
		push_warning("%s: %s odrzucone (%s)" % [name, _picked, r])
	_after_decide(bool(r.get("ok", false)))


func _close_now() -> void:
	state = St.HIDDEN
	visible = false
	_t = 0.0
	_clear_forms()
	_after_close()


func _clear_forms() -> void:
	for f in _forms:
		f.queue_free()
	_forms.clear()


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if state != St.OPEN or k == null or not k.pressed or k.echo:
		return
	var i := k.keycode - KEY_1
	if i >= 0 and i < _forms.size():
		get_viewport().set_input_as_handled()
		_forms[i].press()


## Wskazuje druk `i`; `sound` – ze strzałek (mysz ma własny dźwięk najechania).
func _point(i: int, sound := true) -> void:
	_cursor = i
	for k in _forms.size():
		_forms[k].hovering = k == i
	if sound:
		AudioHub.play("ui_hover")


## Następny dostępny druk w stronę `dir`; bez wskazanego – pierwszy z tej strony.
func _step_cursor(dir: int) -> void:
	var n := _forms.size()
	var i := _cursor if _cursor >= 0 else (-1 if dir > 0 else 0)
	for k in n:
		i = posmod(i + dir, n)
		if _forms[i].available():
			_point(i)
			return


func _unhandled_input(e: InputEvent) -> void:
	if state != St.OPEN or _forms.is_empty():
		return
	if e.is_action_pressed(&"ui_right"):
		_step_cursor(1)
	elif e.is_action_pressed(&"ui_left"):
		_step_cursor(-1)
	elif e.is_action_pressed(&"ui_accept") and _cursor >= 0 and _forms[_cursor].hovering:
		_forms[_cursor].press()
	else:
		return
	get_viewport().set_input_as_handled()


# --- układ i przenikanie ---

func field_rect() -> Rect2:
	var vp := get_viewport_rect().size
	return Rect2(0, 0, maxf(0.0, vp.x - float(SidePanelJ4.frame_width())), vp.y)


func _animate() -> void:
	var f := field_rect()
	size = get_viewport_rect().size
	_dim.position = f.position
	_dim.size = f.size
	var top := roundf((f.size.y - 1080.0) * 0.5)  # kadr 1080 na środku wyższego okna
	var total := -GAP
	for s in _forms:
		total += s.size.x + GAP
	var x := roundf(f.position.x + (f.size.x - total) * 0.5)
	for s in _forms:
		s.position = Vector2(x, top + _forms_top())
		x += s.size.x + GAP
	var rm := Settings.reduce_motion
	var a := 1.0
	match state:
		St.IN:
			a = clampf(_t / (RM_FADE_S if rm else IN_S), 0.0, 1.0)
		St.OUT:
			a = 1.0 - clampf(_t / (RM_FADE_S if rm else OUT_S), 0.0, 1.0)
	modulate.a = a
	_head.reset_size()
	_head.size.x = f.size.x
	_head.position = Vector2(f.position.x, top + _head_y())
	if not rm and state == St.IN:  # nagłówek opada całymi pikselami
		_head.position.y -= roundf(12.0 * (1.0 - a))
	_dim.queue_redraw()


func _draw_dim() -> void:
	var r := Rect2(Vector2.ZERO, _dim.size)
	_dim.draw_rect(r, Color(Pal.VOID_DEEP, DIM_A))
	for k in 3:  # ciemniejsze pasy przy górnej i dolnej krawędzi (schodki, bez gradientu)
		var h := 18.0
		var c := Color(Pal.VOID_DEEP, 0.12 * float(3 - k))
		_dim.draw_rect(Rect2(0, float(k) * h, r.size.x, h), c)
		_dim.draw_rect(Rect2(0, r.size.y - float(k + 1) * h, r.size.x, h), c)
