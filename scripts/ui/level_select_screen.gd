# Wybór poziomu (ScreenLevelSelect, wybór autora 21.12.2026, uwagi 22.12.2026): dwa kroki w jednym ekranie.
#   krok 1 „tablica Kręgów” – 9 teczek (LevelCaseCard, 5 + 4); zamknięty Krąg = teczka z kłódką, bez nazwy i obrazka,
#   krok 2 „zlecenia” – trzy druki obok siebie (LevelOrderForm) na przygaszonym mini arcie Kręgu; klik w druk od razu
#   startuje poziom. Przycisków nie ma – `ui_cancel` cofa o krok, z kroku 1 – `back_pressed`.
# Dokumenty stoją na środku pola pod sztandarem. Klawiatura i pad: `ui_left/right/up/down` (i WASD) – teczka albo druk,
# `ui_accept` – otwórz / zacznij. Nic nie jest wskazane, dopóki kursor na coś nie najedzie albo gracz nie użyje
# klawiatury / pada (pierwszy ruch wskazuje domyślną teczkę lub druk, dopiero następny przesuwa).
# Na dole opcjonalny pasek wznowienia przerwanej gry (`resume_pressed`; z klawiatury strzałką w dół z drugiego rzędu).
# Reguły (co otwarte, zamknięte, zrobione) i liczby daje logika – `snapshot().levels` (LevelEnterFlow.levels()); ekran
# tylko pokazuje. Wybór druku wysyła `chosen` raz i blokuje wejście, dopóki przepływ (LevelEnterFlow:
# pieczątka → choose_level) nie zdejmie ekranu albo nie zawoła `release()`.
# Druk odblokowany, a jeszcze niewidziany (LevelEnterFlow.take_unseen), wypełnia się raz: kłódka, malowanie, maszyna do
# pisania (LevelOrderReveal); klik albo `ui_accept` w trakcie pomija animację i nic nie wybiera.
# Przejście: teczki gasną, mini art wchodzi z lekkiego zbliżenia, druki wsuwają się od dołu po kolei (STEP_S);
# „Ogranicz ruch” – od razu.
class_name LevelSelectScreen
extends Control

signal chosen(level: int)  # Krąg w `circle`
signal back_pressed
signal resume_pressed

const ROW := 5
const GAP := 24.0
const FIELD_TOP := 118.0  # dół sztandaru; dokumenty wyśrodkowane w pionie od tego miejsca
const ROW_H := 408.0
const ORDER_GAP := 44.0
const BOARD_DIM := 0.1
const ART_DIM := 0.4
const STEP_S := 0.32
const STAGGER_S := 0.07
const FADE_IN_S := 0.25  # wyjście z czerni po zasłonie wyboru postaci
const SLIDE := 90.0
const REVEAL_GAP_S := 0.6  # odstęp, gdy naraz wypełnia się kilka druków
const RESUME := Rect2(400, 992, 1120, 64)
const ON_RESUME := 100  # wskaźnik na pasku wznowienia
const FADE_Z := 60  # czerń po wyborze postaci – nad sztandarem (20)
const DIRS: Dictionary = {&"ui_left": Vector2i.LEFT, &"ui_right": Vector2i.RIGHT, &"ui_up": Vector2i.UP,
	&"ui_down": Vector2i.DOWN}
const WASD: Dictionary = {KEY_A: Vector2i.LEFT, KEY_D: Vector2i.RIGHT, KEY_W: Vector2i.UP, KEY_S: Vector2i.DOWN}

var circle := 0  # 0 = krok 1
var level := 0  # wskazany druk; 0 = żaden
var cursor := 1  # wskazana teczka 1…9 albo ON_RESUME
var _args: Dictionary = {}
var _data: Dictionary = {}  # snapshot().levels
var _busy := false
var _sent := false  # druk zatwierdzony – pieczątka w toku, ekran nie przyjmuje wejścia
var _shown := false  # teczka / pasek pod `cursor` ma efekt wskazania
var _stick := {}  # akcja → gałka wychylona (jeden krok na wychylenie)
var _banner: ScreenBanner
var _art: TextureRect
var _shade: ColorRect
var _board: Control
var _desk: Control
var _resume: Control
var _cases: Array[LevelCaseCard] = []
var _forms: Array[LevelOrderForm] = []
var _want := 1  # druk wskazywany pierwszym ruchem klawiatury
var _by_keys := false
var _orders_y := 0.0


## `levels` – dane zamiast snapshotu (sondy, testy); `step` 2 – od razu druki Kręgu `circle` z poziomem `level`.
func setup(p_args: Dictionary) -> void:
	_args = p_args


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_data = _args.get("levels", {})
	if _data.is_empty():
		_data = LevelEnterFlow.levels()
	add_child(_full_art(&"level_select_bg"))
	_art = _full_art(&"circle_art_1")
	_art.pivot_offset = _art.size * 0.5
	_art.visible = false
	add_child(_art)
	_shade = LevelPaper.rect(Rect2(0, 0, 1920, 1080), Color(Pal.INK, BOARD_DIM))
	add_child(_shade)
	_board = _layer("Board")
	_desk = _layer("Desk")
	_orders_y = _middle(LevelOrderForm.SIZE.y, 1080.0)
	_build_board()
	if not _resume_data().is_empty():
		_build_resume()
	_banner = ScreenBanner.attach(self, "UI_LEVEL_BOARD_TITLE")
	cursor = clampi(int(_data.get("circle", 1)), 1, maxi(1, _cases.size()))
	if int(_args.get("step", 1)) == 2:
		_open_circle(int(_args.get("circle", cursor)), false)
	else:
		_show_step(false)
	ScreenFit.attach(self)


func case_card(n: int) -> LevelCaseCard:
	return _cases[n - 1]


## Druk poziomu `n`; w kroku 1 – null.
func form(n: int) -> LevelOrderForm:
	return _forms[n - 1] if n >= 1 and n <= _forms.size() else null


## Wszystkie druki na ekranie.
func forms() -> Array[LevelOrderForm]:
	return _forms


## Wskazuje druk `n` (0 – żaden); pozostałe przygasają, gdy wskazany jest otwarty.
func point_form(n: int) -> void:
	if _sent:
		return
	level = n
	var on := form(n) != null and not form(n).locked
	for f in _forms:
		f.point(f.level == n, on)


## Ekran znów przyjmuje wejście (życie nie ruszyło).
func release() -> void:
	_sent = false


## Wpis Kręgu `n` ze snapshotu.
func circle_data(n: int) -> Dictionary:
	for c: Dictionary in _data.get("circles", []):
		if int(c.get("circle", 0)) == n:
			return c
	return {}


## Zapis do wznowienia {circle, level}; {} – brak.
func _resume_data() -> Dictionary:
	var r: Variant = _data.get("resume")
	return r if r is Dictionary else {}


func level_name_key(p_circle: int, p_level: int) -> String:
	for lv: Dictionary in circle_data(p_circle).get("levels", []):
		if int(lv.get("level", 0)) == p_level:
			return str(lv.get("name_key", ""))
	return ""


## Czerń po zasłonie wyboru postaci schodzi z ekranu.
func fade_in() -> void:
	if Settings.reduce_motion:
		return
	var black := LevelPaper.rect(Rect2(0, 0, 1920, 1080), Pal.INK)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.z_index = FADE_Z
	add_child(black)
	var tw := create_tween()
	tw.tween_property(black, "color:a", 0.0, FADE_IN_S)
	tw.tween_callback(black.queue_free)


# --- budowa ---

func _layer(p_name: String) -> Control:
	var c := Control.new()
	c.name = p_name
	c.size = Vector2(1920, 1080)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c


func _full_art(id: StringName) -> TextureRect:
	return LevelPaper.art(UiAssets.texture(id, Vector2i(1920, 1080)), Rect2(0, 0, 1920, 1080))


## Góra bloku o wysokości `h` wyśrodkowanego między sztandarem a `bottom`.
func _middle(h: float, bottom: float) -> float:
	return roundf(FIELD_TOP + (bottom - FIELD_TOP - h) * 0.5)


func _build_board() -> void:
	var circles: Array = _data.get("circles", [])
	var top := _middle(ROW_H + LevelCaseCard.SIZE.y, 1080.0 if _resume_data().is_empty() else RESUME.position.y)
	for i in circles.size():
		var row := 0 if i < ROW else 1
		var count := mini(ROW, circles.size()) if row == 0 else circles.size() - ROW
		var w := count * LevelCaseCard.SIZE.x + (count - 1) * GAP
		var c := LevelCaseCard.new()
		c.setup(circles[i])
		c.position = Vector2(roundf((1920.0 - w) * 0.5) + (i - row * ROW) * (LevelCaseCard.SIZE.x + GAP),
			top + row * ROW_H)
		c.picked.connect(_open_circle.bind(true))
		c.hovered.connect(_point)
		_board.add_child(c)
		_cases.append(c)


func _build_orders() -> void:
	UiBits.clear(_desk)
	_forms.clear()
	var levels: Array = circle_data(circle).get("levels", [])
	var w := levels.size() * (LevelOrderForm.SIZE.x + ORDER_GAP) - ORDER_GAP
	for i in levels.size():
		var f := LevelOrderForm.new()
		f.setup(circle, levels[i])
		f.position = Vector2(roundf((1920.0 - w) * 0.5) + i * (LevelOrderForm.SIZE.x + ORDER_GAP), _orders_y)
		f.picked.connect(_start)
		f.hovered.connect(_hover_form)
		_desk.add_child(f)
		_forms.append(f)


## Pasek wznowienia: ciemna listwa z opisem zapisu i przyciskiem RESUME.
func _build_resume() -> void:
	_resume = Control.new()
	_resume.name = "Resume"
	_resume.position = RESUME.position
	_resume.size = RESUME.size
	var r := Rect2(Vector2.ZERO, RESUME.size)
	_resume.draw.connect(func() -> void:
		if _shown and cursor == ON_RESUME:
			LevelPaper.outline(_resume, r.grow(7), Pal.BONE_SHADE, 3.0))
	_resume.add_child(LevelPaper.rect(Rect2(Vector2(6, 6), r.size), Pal.INK))
	_resume.add_child(LevelPaper.rect(r, Pal.INK))
	_resume.add_child(LevelPaper.rect(r.grow(-3), Pal.VOID_2))
	_resume.add_child(LevelPaper.rect(Rect2(3, 3, 8, r.size.y - 6), Pal.BLOOD))
	var sv := _resume_data()
	var lv_name := tr(level_name_key(int(sv.get("circle", 1)), int(sv.get("level", 1))))
	var text := tr("UI_LEVEL_SAVE_FMT").format({"circle": tr("UI_CIRCLE_FMT").format(
		{"n": CharBits.to_roman(int(sv.get("circle", 1)))}), "level": lv_name})
	_resume.add_child(LevelPaper.ink(text, 24, Pal.BONE, Rect2(30, 17, r.size.x - 290, 30)))
	var b := PlaqueButton.make(tr("UI_LEVEL_RESUME"), Vector2(230, 64))
	b.name = "ResumeButton"
	b.seal = false
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(_resume_now)
	b.mouse_entered.connect(_point.bind(ON_RESUME, true))
	b.mouse_exited.connect(_point.bind(ON_RESUME, false))
	_resume.add_child(b)
	b.size = b.get_combined_minimum_size().max(Vector2(230, 64))
	b.position = Vector2(r.size.x - b.size.x, 0)
	ScreenFit.mark(_resume, &"center", &"end")
	add_child(_resume)


# --- kroki ---

func _open_circle(n: int, animate: bool) -> void:
	var c := circle_data(n)
	if _busy or _sent or not bool(c.get("unlocked", false)):
		return
	circle = n
	level = 0
	cursor = n
	_point(n, _by_keys)  # po otwarciu myszą powrót do teczek nic nie zaznacza
	_art.texture = UiAssets.texture(StringName(str(c.get("art_id", ""))), Vector2i(1920, 1080))
	_build_orders()
	_want = int(_data.get("level", 0)) if n == int(_data.get("circle", 0)) else 0  # ostatnio wybrany
	for f in _forms:  # inaczej pierwszy otwarty, jeszcze niezamknięty poziom
		if _want == 0 and not f.locked and not f.closed:
			_want = f.level
	_want = maxi(1, _want)
	if _by_keys:
		point_form(_want)
	_show_step(animate)
	LevelEnterFlow.mark_circle_seen(c)
	var wait := STEP_S * 1.6 if animate else STEP_S
	for f in _forms:
		if LevelEnterFlow.take_unseen(n, c["levels"][f.level - 1]):
			f.reveal(wait, f.level > 1)
			wait += REVEAL_GAP_S


## Kończy trwające wypełnianie druków; false – nic nie trwało.
func _skip_reveal() -> bool:
	var any := false
	for f in _forms:
		if circle > 0 and f.revealing():
			f.skip_reveal()
			any = true
	return any


func _back() -> void:
	if _busy or _sent:
		return
	if circle == 0:
		back_pressed.emit()
		return
	circle = 0
	level = 0
	_show_step(true)


## Start poziomu `n`: raz, tylko z otwartego druku.
func _start(n: int) -> void:
	if circle == 0 or _busy or _sent or form(n) == null or form(n).locked:
		return
	point_form(n)
	_sent = true
	AudioHub.play("ui_click")
	chosen.emit(n)


func _hover_form(n: int, on: bool) -> void:
	if on:
		point_form(n)
	elif level == n:
		point_form(0)


func _resume_now() -> void:
	if not _busy and not _sent:
		_sent = true
		resume_pressed.emit()


func _show_step(animate: bool) -> void:
	var orders := circle > 0
	_banner.set_title(LevelPaper.circle_name(str(circle_data(circle).get("name_key", ""))) if orders
		else "UI_LEVEL_BOARD_TITLE")  # bez numeru Kręgu, jak na teczkach
	if not animate or Settings.reduce_motion:
		_settle()
		return
	_busy = true
	_board.visible = true
	_desk.visible = true
	_art.visible = true
	var on := 1.0 if orders else 0.0
	_board.modulate.a = on
	_art.modulate.a = 1.0 - on
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_board, "modulate:a", 1.0 - on, STEP_S * 0.6)
	tw.tween_property(_shade, "color:a", ART_DIM if orders else BOARD_DIM, STEP_S)
	tw.tween_property(_art, "modulate:a", on, STEP_S)
	if orders:
		_art.pivot_offset = _art.size * 0.5
		_art.scale = Vector2(1.06, 1.06)
		tw.tween_property(_art, "scale", Vector2.ONE, STEP_S * 2.0)
		for i in _forms.size():
			var f := _forms[i]
			f.position.y = _orders_y + SLIDE
			f.modulate.a = 0.0
			var d := STEP_S * 0.3 + i * STAGGER_S
			tw.tween_property(f, "position:y", _orders_y, STEP_S).set_delay(d)
			tw.tween_property(f, "modulate:a", 1.0, STEP_S * 0.6).set_delay(d)
	else:
		tw.tween_property(_desk, "modulate:a", 0.0, STEP_S * 0.6)
	tw.chain().tween_callback(_settle)


## Stan końcowy kroku (też przy „Ogranicz ruch”): druga warstwa ukryta – nie łapie myszy.
func _settle() -> void:
	_busy = false
	var orders := circle > 0
	_board.visible = not orders
	_board.modulate.a = 1.0
	_desk.visible = orders
	_desk.modulate.a = 1.0
	_shade.color.a = ART_DIM if orders else BOARD_DIM
	_art.visible = orders
	_art.modulate.a = 1.0
	_art.scale = Vector2.ONE


# --- klawiatura i pad ---

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var mb := event as InputEventMouseButton
	if mb != null:
		if mb.pressed and not mb.double_click and mb.button_index == MOUSE_BUTTON_LEFT and not _busy and _skip_reveal():
			get_viewport().set_input_as_handled()
		return
	var dir := _dir(event)
	if dir != Vector2i.ZERO:
		if _busy or _sent:
			pass
		elif circle > 0:
			_step_orders(dir.x)
		else:
			_step_board(dir)
	elif event.is_action_pressed(&"ui_accept"):
		_accept()
	elif event.is_action_pressed(&"ui_cancel"):
		_back()
	else:
		return
	get_viewport().set_input_as_handled()


## Kierunek ze strzałek, krzyżaka i gałki (raz na wychylenie) albo WASD.
func _dir(event: InputEvent) -> Vector2i:
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo and WASD.has(k.physical_keycode):
		return WASD[k.physical_keycode]
	for a: StringName in DIRS:
		if not event is InputEventJoypadMotion:
			if event.is_action_pressed(a):
				return DIRS[a]
		elif event.is_action(a):
			var was: bool = _stick.get(a, false)
			_stick[a] = event.is_action_pressed(a)
			if _stick[a] and not was:
				return DIRS[a]
	return Vector2i.ZERO


func _step_board(d: Vector2i) -> void:
	var to := cursor
	if not _shown:
		pass
	elif cursor == ON_RESUME:
		to = ROW + 1 if d == Vector2i.UP else cursor
	elif d.x != 0:
		to = clampi(cursor + d.x, 1, _cases.size())
	elif d.y > 0 and cursor <= ROW:
		to = mini(cursor + ROW, _cases.size())
	elif d.y > 0 and _resume != null:
		to = ON_RESUME
	elif d.y < 0 and cursor > ROW:
		to = cursor - ROW
	_point(to, true)


## Druk obok (także zablokowany – pokazuje warunek); pierwszy ruch wskazuje domyślny.
func _step_orders(dx: int) -> void:
	if level == 0:
		point_form(_want)
	elif dx != 0:
		point_form(clampi(level + dx, 1, _forms.size()))


func _accept() -> void:
	if _busy or _sent or _skip_reveal():
		return
	if circle > 0:
		if level == 0:
			point_form(_want)
		else:
			form(level).activate()
	elif not _shown:
		_point(cursor, true)
	elif cursor == ON_RESUME:
		_resume_now()
	else:
		_by_keys = true
		case_card(cursor).activate()
		_by_keys = false


## Wskaźnik tablicy (klawiatura, pad albo najechanie myszą) – zawsze jeden; `on` false – wskazanie z `n` schodzi.
func _point(n: int, on: bool) -> void:
	if not on and n != cursor:
		return
	cursor = n
	_shown = on
	for c in _cases:
		c.point(on and c.circle == n)
	if _resume != null:
		_resume.queue_redraw()
