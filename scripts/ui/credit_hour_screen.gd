# CreditHourScreen – ekran „Godzina na kredyt”: DZIAŁ KADR Undevil Inc. (decyzje autora 22.12.2026). Ilustracja
# urzędnika (`credit_hour_bg`, TYMCZASOWA) malowana wspólnym pędzlem (CharPaintStage), potem wjeżdża druk wniosku N-1
# (CreditHourForm): trzy warunki, jeden spełnia się od razu. Podpis w polu druku → pieczątka firmy → w chwili uderzenia
# `credit_take`. W prawym dolnym rogu wspólny przycisk ze strzałką w lewo (`credit_close`) – oferta przepada na dobre.
# Dane: Run.snapshot().credit (CreditSystem); piasek stoi, bo pauzę trzyma logika. Ekran zdejmuje się z routera sam po
# `screen_closed` – najpierw widać odcisk pieczątki, potem przejście do Piwnicy.
# Klawiatura / pad: strzałki – warunki, podpis, wyjście (fokus), Enter – wybór, 1–3 – warunek; Esc najpierw wskazuje
# przycisk wyjścia, drugie Esc wychodzi (rezygnacja jest ostateczna). Klik w trakcie malowania – od razu gotowy ekran.
class_name CreditHourScreen
extends Control

const ID := &"credit_hour"
const GROUP := &"credit_hour_screen"
const ART := &"credit_hour_bg"
const MARGIN := 32.0
const Z := 60  # nad wszystkim w Piwnicy (automat w panelu ma własne z_index)
const FORM_POS := Vector2(1012, 22)
const LEAVE_GAP := 24.0
const UI_FADE_S := 0.25
const REST_S := 0.7  # odcisk na druku przed powrotem do Piwnicy
const GAMBLE_REST_S := 1.3  # po losowaniu jest więcej do przeczytania
const OUT_S := 0.35

# Klauzula losowa §7 (PROPOZYCJA 23.12.2026) – domyślnie wyłączona; włącza ją tylko sonda (`--gamble`).
static var mock_gamble: StringName = &""  # &"double" | &"refuse"
static var mock_win := false
static var mock_settle := Callable()  # (wynik, warunek) – sonda rozlicza grę zamiast logiki

var form: CreditHourForm
var _art: CharPaintStage
var _ui: Control
var _next: PlaqueButton
var _leave: Label
var _closing := false


func _ready() -> void:
	add_to_group(GROUP)
	z_index = Z
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var under := LevelPaper.rect(Rect2(0, 0, 1920, 1080), Pal.VOID_DEEP)
	add_child(under)
	_art = CharPaintStage.new()
	_art.size = Vector2(1920, 1080)
	add_child(_art)
	_ui = Control.new()
	_ui.name = "Ui"
	_ui.size = Vector2(1920, 1080)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.modulate.a = 0.0
	add_child(_ui)
	ScreenBanner.attach(_ui, "UI_CREDIT_TITLE")
	_build_form()
	_build_leave()
	EventBus.screen_closed.connect(_on_screen_closed)
	_art.ui_cue.connect(_enter)
	_art.paint_art(ART, Vector2i(1920, 1080))
	ScreenFit.attach(self)


## Ekran w trakcie malowania albo wjazdu druku.
func busy() -> bool:
	return _art.busy() or form.sliding()


func skip() -> void:
	_art.skip()
	form.skip_slide()


func _build_form() -> void:
	form = CreditHourForm.new()
	form.position = FORM_POS
	form.stamped.connect(_on_stamped)
	form.refused.connect(_on_stamped.bind(""))
	form.gamble = mock_gamble
	form.gamble_win = mock_win
	form.setup(Run.snapshot())
	ScreenFit.mark(form, &"end", &"start")
	_ui.add_child(form)


## Przycisk „wróć” – mały ArrowButton; obok ostrzeżenie, że oferta przepadnie.
func _build_leave() -> void:
	_next = ArrowButton.back()
	_next.tip_at = ArrowButton.Tip.ABOVE
	_next.position = Vector2(1920, 1080) - Vector2(MARGIN, MARGIN) - _next.size
	_next.pressed.connect(_leave_offer)
	ScreenFit.mark(_next, &"end", &"end")
	_ui.add_child(_next)
	var x := FORM_POS.x
	_leave = LevelPaper.body(tr("UI_CREDIT_LEAVE"), Pal.BONE_SHADE,
		Rect2(x, _next.position.y, _next.position.x - LEAVE_GAP - x, _next.size.y))
	DocFont.apply(_leave, CreditHourForm.TEXT_PX)
	_leave.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_leave.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	CharBits.text_shadow(_leave, Pal.INK, 2)
	ScreenFit.mark(_leave, &"end", &"end")
	_ui.add_child(_leave)


func _enter() -> void:
	create_tween().tween_property(_ui, "modulate:a", 1.0, UI_FADE_S)
	form.slide_in()


func _process(_delta: float) -> void:
	var lit := _next.has_focus() or _next.is_hovered()
	_leave.add_theme_color_override(&"font_color", Pal.BONE if lit else Pal.BONE_SHADE)


# --- decyzje ---

func _on_stamped(term: String) -> void:
	_next.disabled = true
	if form.outcome != "":  # TODO(Mechanik): rozliczenie losowania w CreditSystem
		mock_settle.call(form.outcome, term)
		return
	var r := GameAPI.decide({"id": "credit_take", "params": {"term": term}})
	if not bool(r.get("ok", false)):
		push_warning("credit_take %s: %s" % [term, r.get("reason", "")])
		_next.disabled = false
		form.reset()


## Klik, zanim ekran się namaluje, tylko pomija wejście – nie może przepuścić oferty.
func _leave_offer() -> void:
	if busy():
		skip()
	elif not form.locked():
		form.lock()
		GameAPI.decide({"id": "credit_close"})


func _on_screen_closed(p: Dictionary) -> void:
	if str(p.get("id", "")) != String(ID) or _closing:
		return
	_closing = true
	var tw := create_tween()
	if form.has_seal() or form.outcome != "":
		tw.tween_interval(REST_S if form.outcome == "" else GAMBLE_REST_S)
	tw.tween_property(self, "modulate:a", 0.0, OUT_S)
	tw.tween_callback(_done)


## Zdejmuje się z routera, gdy nadal stoi na szczycie; bez main.tscn (sonda) – znika.
func _done() -> void:
	var main := get_tree().get_first_node_in_group(&"main")
	var router: ScreenRouter = main.get(&"router") if main != null else null
	if router != null and router.current() == ID:
		router.back()
	else:
		queue_free()


# --- wejście ---

func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and busy():
		accept_event()
		skip()


func _unhandled_input(e: InputEvent) -> void:
	var key := e as InputEventKey
	var cancel := e.is_action_pressed(&"ui_cancel")
	if (key == null or not key.pressed or key.echo) and not cancel and not _is_nav(e) and not e.is_action(&"ui_accept"):
		return
	if e.is_action_pressed(&"toggle_fullscreen"):
		return
	get_viewport().set_input_as_handled()  # pod spodem jest żywa Piwnica (skróty, menu pauzy)
	if _closing or form.locked():
		return
	if busy():
		if cancel or e.is_action_pressed(&"ui_accept"):
			skip()
		return
	if cancel:
		if _next.has_focus():
			_next.pressed.emit()
		else:
			_next.grab_focus()
	elif _is_nav(e):
		form.focus_first(_next)
	elif key != null and key.keycode >= KEY_1 and key.keycode <= (KEY_4 if form.clause != null else KEY_3):
		form.pick_at(key.keycode - KEY_1)


static func _is_nav(e: InputEvent) -> bool:
	for a: StringName in [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_focus_next", &"ui_focus_prev"]:
		if e.is_action_pressed(a):
			return true
	return false
