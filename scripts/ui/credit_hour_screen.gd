# CreditHourScreen – ekran „Godzina na kredyt”: DZIAŁ UMÓW Undevil Inc. (decyzje autora 22–24.12.2026). Ilustracja
# urzędnika (`credit_hour_bg`, TYMCZASOWA) jest od razu cała (krótkie przenikanie, bez malowania pędzlem), a druk
# wniosku N-1 (CreditHourForm) zjeżdża z góry: trzy kary, jedna spełnia się od razu. Jeden dokument (autor 24.12.2026):
#   PŁACĘ (pole stempla) – pieczątka działu i `credit_take`;
#   WSZYSTKO ALBO NIC    – `credit_waiver_bet` (wynik od razu), ekran gaśnie i obok druku kręci się sam bęben
#                          (GambleDraw), potem na druk spada odcisk wyniku i `credit_take` – karę 0 albo ×2
#                          pobiera logika. Gdy gracza nie stać na przegraną (`lose_ends_run`), najpierw pyta
#                          CreditHourWarning, a przegrana kończy zlecenie (osobny odcisk, potem raport).
# W lewym dolnym rogu wspólny przycisk „wróć” (`credit_close`) – oferta przepada na dobre.
# Dane: Run.snapshot().credit (CreditSystem). Czas stoi: pauzę `credit` trzyma logika od kliknięcia kartki do
# rozstrzygnięcia, a ekran dokłada swoje wystąpienie tego samego powodu, aż zniknie – inaczej piasek leciałby już
# w trakcie oglądania odcisku i przejścia. Ekran zdejmuje się z routera sam po `screen_closed`.
# Klawiatura / pad: strzałki – kary, stempel, wyjście (fokus), Enter – wybór, 1–3 – kara; Esc najpierw wskazuje
# przycisk wyjścia, drugie Esc wychodzi (rezygnacja jest ostateczna). Klik w trakcie wjazdu – od razu gotowy ekran.
class_name CreditHourScreen
extends Control

const ID := &"credit_hour"
const GROUP := &"credit_hour_screen"
const ART := &"credit_hour_bg"
const Z := 60  # nad wszystkim w Piwnicy (automat w panelu ma własne z_index)
const FORM_POS := Vector2(1012, 28)  # brzegi papieru 34 px od góry i od dołu ekranu
const FADE_S := 0.15  # całe wejście: tło z Piwnicy, potem zjeżdża druk
const REST_S := 0.7  # odcisk na druku przed powrotem do Piwnicy
const GAMBLE_REST_S := 1.3  # po losowaniu jest więcej do przeczytania
const OUT_S := 0.35
const WON_SIGN := &"gamble_sign_waived"
const LOST_SIGN := &"gamble_sign_double"

var form: CreditHourForm
var drum: GambleDraw  # bęben – tylko na czas losowania
var warning: CreditHourWarning  # pytanie przed zakładem, którego przegrana kończy zlecenie
var _gambled := false
var _ends_run := false  # przegrana bez pokrycia: `credit_take` kończy życie
var _ui: Control
var _next: PlaqueButton
var _closing := false
var _held := false  # ekran trzyma własne wystąpienie pauzy


func _ready() -> void:
	add_to_group(GROUP)
	z_index = Z
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var under := LevelPaper.rect(Rect2(0, 0, 1920, 1080), Pal.VOID_DEEP)
	add_child(under)
	add_child(LevelPaper.art(UiAssets.texture(ART, Vector2i(1920, 1080)), Rect2(0, 0, 1920, 1080)))
	_ui = Control.new()
	_ui.name = "Ui"
	_ui.size = Vector2(1920, 1080)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui)
	ScreenBanner.attach(_ui, "UI_CREDIT_TITLE")
	_build_form()
	_build_leave()
	EventBus.screen_closed.connect(_on_screen_closed)
	EventBus.life_ended.connect(_on_life_ended)
	_hold_time()
	ScreenFit.attach(self)
	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, FADE_S)
	tw.tween_callback(form.slide_in)


func _exit_tree() -> void:
	_release_time()


## Czas stoi od wejścia, aż ekran całkiem zniknie; pauzy są zliczane, więc pauza logiki zdejmuje się niezależnie.
func _hold_time() -> void:
	if Run.is_alive and not _held:
		Hourglass.push_pause(Hourglass.PAUSE_CREDIT)
		_held = true


func _release_time() -> void:
	if _held and Hourglass.is_paused_by(Hourglass.PAUSE_CREDIT):
		Hourglass.pop_pause(Hourglass.PAUSE_CREDIT)
	_held = false


## Koniec życia (przegrana bez pokrycia): raport kładzie się na wierzch routera, a ten ekran ma wyższe Z – znika sam.
func _on_life_ended(_p: Dictionary) -> void:
	_release_time()
	visible = false


## Druk jeszcze nie zjechał na miejsce.
func busy() -> bool:
	return form.sliding()


func skip() -> void:
	form.skip_slide()


func _build_form() -> void:
	form = CreditHourForm.new()
	form.position = FORM_POS
	form.stamped.connect(_take)
	form.gambled.connect(_ask)
	form.setup(Run.snapshot())
	ScreenFit.mark(form, &"end", &"start")
	_ui.add_child(form)


## Przycisk „wróć” w lewym dolnym rogu, tam gdzie na innych ekranach; bez napisu (autor 24.12.2026).
func _build_leave() -> void:
	_next = ArrowButton.back()
	_next.position = SettingsScreen.BACK_AT
	_next.pressed.connect(_leave_offer)
	ScreenFit.mark(_next, &"start", &"end")
	_ui.add_child(_next)


# --- decyzje ---

## Koniec wybierania: strzałka wyjścia gaśnie.
func _commit(on := true) -> void:
	if on:
		get_viewport().gui_release_focus()  # Enter w trakcie losowania ma je pominąć
	_next.disabled = on


func _take(term: String) -> void:
	_commit()
	if _ends_run:  # raport wchodzi od razu po końcu życia – najpierw widać odcisk
		await get_tree().create_timer(GAMBLE_REST_S).timeout
	var r := GameAPI.decide({"id": "credit_take", "params": {"term": term}})
	if not bool(r.get("ok", false)):
		push_warning("credit_take %s: %s" % [term, r.get("reason", "")])
		_commit(false)
		form.reset()


## Zakład, którego przegrana kończy zlecenie, najpierw pyta; „wracam” oddaje druk z zaznaczoną karą.
func _ask(term: String) -> void:
	if not bool((form.picked_term().term.get("waiver", {}) as Dictionary).get("lose_ends_run", false)):
		_gamble(term)
		return
	_commit()
	warning = CreditHourWarning.new()
	warning.answered.connect(func(go: bool) -> void:
		warning = null
		if go:
			_gamble(term)
		else:
			AudioHub.play("ui_back")
			_commit(false)
			form.reset())
	add_child(warning)


## Gra: wynik zna już logika, bęben tylko do niego prowadzi; potem stempel na druku.
func _gamble(term: String) -> void:
	_commit()
	var r := GameAPI.decide({"id": "credit_waiver_bet", "params": {"term": term}})
	var res: Dictionary = r.get("result", {}) if bool(r.get("ok", false)) else {}
	if not bool(res.get("accepted", false)):
		push_warning("credit_waiver_bet %s: %s" % [term, r.get("reason", "")])
		_commit(false)
		form.reset()
		return
	_gambled = true
	var won := bool(res.get("won", false))
	_ends_run = bool(res.get("ends_run", false))
	drum = GambleDraw.new(float(res.get("chance", 0.0)), WON_SIGN, LOST_SIGN, form)
	drum.finished.connect(func() -> void:
		drum.queue_free()
		drum = null
		form.stamp_verdict(won, _ends_run))
	add_child(drum)
	drum.run(won)


## Klik, zanim druk zjedzie na miejsce, tylko pomija wejście – nie może przepuścić oferty.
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
	if form.has_seal():
		tw.tween_interval(GAMBLE_REST_S if _gambled else REST_S)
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
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if busy():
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
	if warning != null:
		if cancel:
			warning.cancel()
		elif _is_nav(e) or e.is_action_pressed(&"ui_accept"):
			warning.focus_first()
		return
	if drum != null:
		if e.is_action_pressed(&"ui_accept"):
			drum.skip()
		return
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
	elif key != null and key.keycode >= KEY_1 and key.keycode <= KEY_3:
		form.pick_at(key.keycode - KEY_1)


static func _is_nav(e: InputEvent) -> bool:
	for a: StringName in [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_focus_next", &"ui_focus_prev"]:
		if e.is_action_pressed(a):
			return true
	return false
