# SurvivorForms – wybór losu Ocalonego na drukach UNDEVIL INC. (papirus C; autor 21.12.2026: „mechanika wyboru z 3
# papirusów – Alembik, Kat, Spowiednik”): przyciemnione pole gry, nagłówek z symbolem Ocalonego i tyle druków
# (SurvivorForm) obok siebie, ile opcji (SurvivorOptions). Klasa bazowa – skąd Ocalony, kiedy otworzyć i pauzę
# określa pochodna: ReelSurvivorChoice (automat, piasek stoi) / SurvivorPick (karta przy Maszynie i Próg, czas
# płynie). Wybór = klik w druk albo klawisz jego numeru → `GameAPI.decide` w chwili uderzenia pieczątki.
# Oś czasu: IN – przyciemnienie i druki co STAGGER_S; OPEN; PICK – stempel, odrzucone druki wjeżdżają z powrotem;
# OUT – zanik. „Ogranicz ruch”: tylko przenikanie RM_FADE_S. UI nic nie liczy.
class_name SurvivorForms
extends Control

enum St { HIDDEN, IN, OPEN, PICK, OUT }

const LAYER := 2
const GAP := 34.0
const FORMS_BOTTOM := 1030.0  # najniższa krawędź druków w kadrze 1080
const FORMS_TOP := 236.0
const HEAD_Y := 26.0
const IN_S := 0.25
const STAGGER_S := 0.10
const REJECT_AFTER_S := 0.10
const PICK_S := 1.0
const OUT_S := 0.25
const RM_FADE_S := 0.20
const DIM_A := 0.78
const SYM_ID := &"reel_sym_survivor"
const SYM_BOX := 88.0

var state := St.HIDDEN
var _t := 0.0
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
	var sym := UiAssets.boxed(SYM_ID, Vector2(SYM_BOX, SYM_BOX))
	sym.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_head.add_child(sym)
	var title := UiBits.label(tr("UI_REEL_SURVIVOR_TITLE"), &"LabelTimer", Pal.BONE)
	title.uppercase = true
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override(&"font_shadow_color", Pal.SCAB)
	_head.add_child(title)
	_sub = UiBits.label("", &"LabelTitle", Pal.BONE_SHADE)
	_sub.uppercase = true
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_head.add_child(_sub)
	_box = Control.new()
	_box.name = "Forms"
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)


# --- do nadpisania w pochodnych ---

## Świeże opcje z akcji GameAPI.
func _read_options() -> Array[Dictionary]:
	return []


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
	for i in _options.size():
		var f := SurvivorForm.new(_options[i])
		f.chosen.connect(_on_chosen)
		f.hit.connect(_on_form_hit.bind(f))
		f.visible = Settings.reduce_motion
		_box.add_child(f)
		_forms.append(f)
	var desc_n := 1
	var rows := 1
	for f in _forms:
		desc_n = maxi(desc_n, f.desc_rows())
	for f in _forms:  # druki równe: linijek tyle, ile potrzebuje najdłuższy
		rows = maxi(rows, f.need_rows() - f.desc_rows() + desc_n)
	for f in _forms:
		f.lay_out(rows, desc_n)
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
			if Settings.reduce_motion or _t >= PICK_S:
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
		f.muted = hot != null and hot != f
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
			f.move_to_front()
			f.play(&"stamp")


## Uderzenie pieczątki: decyzja i odrzucenie pozostałych druków.
func _on_form_hit(f: SurvivorForm) -> void:
	AudioHub.play("ui_lock")
	_decide()
	for x in _forms:
		if x == f:
			continue
		if Settings.reduce_motion:
			x.visible = false
			continue
		var tw := create_tween()
		tw.tween_interval(REJECT_AFTER_S)
		tw.tween_callback(x.play.bind(&"withdraw"))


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
		var y := roundf(maxf(FORMS_TOP, (FORMS_TOP + FORMS_BOTTOM - s.size.y) * 0.5))
		s.position = Vector2(x, top + y)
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
	_head.position = Vector2(f.position.x, top + HEAD_Y)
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
