# Wybór poziomu (ScreenLevelSelect, wybór autora 21.12.2026): dwa kroki w jednym ekranie.
#   krok 1 „tablica Kręgów” – 9 teczek (LevelCaseCard, 5 + 4); zamknięty Krąg = teczka z kłódką, bez nazwy i obrazka,
#   krok 2 „zlecenia” – trzy druki obok siebie (LevelOrderForm) na przygaszonym mini arcie Kręgu, DESCEND w prawym
#   dolnym rogu. BACK / `ui_cancel` cofa o krok, z kroku 1 – `back_pressed`.
# Klawiatura i pad: `ui_left/right/up/down` (i WASD) – teczka albo druk, `ui_accept` – otwórz / zejdź.
# Na dole opcjonalny pasek wznowienia przerwanej gry (`resume_pressed`; z klawiatury strzałką w dół z drugiego rzędu).
# Reguły (co otwarte, zamknięte, zrobione) i liczby daje logika – `snapshot().levels` (LevelEnterFlow.levels()); ekran
# tylko pokazuje. Zatwierdzenie druku wysyła `chosen` raz i blokuje wejście, dopóki przepływ (LevelEnterFlow:
# pieczątka → begin_life) nie zdejmie ekranu albo nie zawoła `release()`.
# Pierwsze wejście po odblokowaniu Kręgu: zdjęcie na jego teczce maluje się pędzlem (LevelEnterFlow.unseen_circle).
# Przejście: teczki gasną, mini art wchodzi z lekkiego zbliżenia, druki wsuwają się od dołu po kolei (STEP_S);
# „Ogranicz ruch” – od razu.
class_name LevelSelectScreen
extends Control

signal chosen(level: int)  # Krąg w `circle`
signal back_pressed
signal resume_pressed

const ROW := 5
const GAP := 24.0
const BOARD_Y := 134.0
const ROW_H := 408.0
const ORDERS_Y := 162.0
const ORDER_GAP := 44.0
const BOARD_DIM := 0.1
const ART_DIM := 0.4
const STEP_S := 0.32
const STAGGER_S := 0.07
const FADE_IN_S := 0.25  # wyjście z czerni po zasłonie wyboru postaci
const SLIDE := 90.0
const MARGIN := 32.0
const BACK_SIZE := Vector2(240, 75)
const BEGIN_SIZE := Vector2(400, 75)
const RESUME := Rect2(320, 980, 1120, 64)
const ON_RESUME := 100  # wskaźnik na pasku wznowienia
const DIRS: Dictionary = {&"ui_left": Vector2i.LEFT, &"ui_right": Vector2i.RIGHT, &"ui_up": Vector2i.UP,
	&"ui_down": Vector2i.DOWN}
const WASD: Dictionary = {KEY_A: Vector2i.LEFT, KEY_D: Vector2i.RIGHT, KEY_W: Vector2i.UP, KEY_S: Vector2i.DOWN}

var circle := 0  # 0 = krok 1
var level := 0  # 0 = nic nie wybrane
var cursor := 1  # wskazana teczka 1…9 albo ON_RESUME
var _args: Dictionary = {}
var _data: Dictionary = {}  # snapshot().levels
var _busy := false
var _sent := false  # druk zatwierdzony – pieczątka w toku, ekran nie przyjmuje wejścia
var _stick := {}  # akcja → gałka wychylona (jeden krok na wychylenie)
var _banner: ScreenBanner
var _art: TextureRect
var _shade: ColorRect
var _board: Control
var _desk: Control
var _resume: Control
var _cases: Array[LevelCaseCard] = []
var _forms: Array[LevelOrderForm] = []
var _begin: PlaqueButton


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
	_build_board()
	_build_buttons()
	if not _resume_data().is_empty():
		_build_resume()
	_banner = ScreenBanner.attach(self, "UI_LEVEL_BOARD_TITLE")
	_point(clampi(int(_data.get("circle", 1)), 1, maxi(1, _cases.size())))
	if int(_args.get("step", 1)) == 2:
		_open_circle(int(_args.get("circle", cursor)), false)
	else:
		_show_step(false)
		_paint_new()
	ScreenFit.attach(self)


func case_card(n: int) -> LevelCaseCard:
	return _cases[n - 1]


## Druk poziomu `n`; w kroku 1 – null.
func form(n: int) -> LevelOrderForm:
	return _forms[n - 1] if n <= _forms.size() else null


func pick(n: int) -> void:
	if _sent or n < 1 or n > _forms.size() or _forms[n - 1].locked:
		return
	level = n
	for f in _forms:
		f.select(f.level == n)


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
	black.z_index = CharEnterCurtain.Z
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


func _build_board() -> void:
	var circles: Array = _data.get("circles", [])
	for i in circles.size():
		var row := 0 if i < ROW else 1
		var count := mini(ROW, circles.size()) if row == 0 else circles.size() - ROW
		var w := count * LevelCaseCard.SIZE.x + (count - 1) * GAP
		var c := LevelCaseCard.new()
		c.setup(circles[i])
		c.position = Vector2(roundf((1920.0 - w) * 0.5) + (i - row * ROW) * (LevelCaseCard.SIZE.x + GAP),
			BOARD_Y + row * ROW_H)
		c.picked.connect(_open_circle.bind(true))
		c.hovered.connect(_point)
		_board.add_child(c)
		_cases.append(c)


## Nowy Krąg na tablicy: jego teczka maluje się raz.
func _paint_new() -> void:
	var n := LevelEnterFlow.unseen_circle(_data)
	if n >= 1 and n <= _cases.size():
		LevelEnterFlow.mark_seen(n)
		_cases[n - 1].paint()


func _build_orders() -> void:
	UiBits.clear(_desk)
	_forms.clear()
	var levels: Array = circle_data(circle).get("levels", [])
	var w := levels.size() * (LevelOrderForm.SIZE.x + ORDER_GAP) - ORDER_GAP
	for i in levels.size():
		var f := LevelOrderForm.new()
		f.setup(circle, StringName(str(circle_data(circle).get("art_id", ""))), levels[i], levels[0])
		f.position = Vector2(roundf((1920.0 - w) * 0.5) + i * (LevelOrderForm.SIZE.x + ORDER_GAP), ORDERS_Y)
		f.picked.connect(pick)
		_desk.add_child(f)
		_forms.append(f)


func _build_buttons() -> void:
	var back := PlaqueButton.make(tr("UI_BACK"), BACK_SIZE)
	back.name = "Back"
	back.seal = false
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(_back)
	back.size = back.get_combined_minimum_size().max(BACK_SIZE)
	back.position = Vector2(MARGIN, 1080 - MARGIN - back.size.y)
	ScreenFit.mark(back, &"start", &"end")
	add_child(back)
	_begin = PlaqueButton.make(tr("UI_BEGIN"), BEGIN_SIZE, true)
	_begin.name = "Begin"
	_begin.focus_mode = Control.FOCUS_NONE
	_begin.pressed.connect(_confirm)
	ScreenFit.mark(_begin, &"end", &"end")
	add_child(_begin)
	_begin.minimum_size_changed.connect(func() -> void: _place_begin.call_deferred())
	_place_begin()


## Prawy dolny róg ekranu – także po zmianie treści przy innych proporcjach (nadwyżka ScreenFit, jak
## LifeSummaryScreen._place_buttons).
func _place_begin() -> void:
	if not is_inside_tree():
		return
	var sz := _begin.get_combined_minimum_size().max(BEGIN_SIZE)
	sz.x = maxf(sz.x, _begin.needed_width())
	var r := Rect2(Vector2(1920 - MARGIN, 1080 - MARGIN) - sz, sz)
	_begin.set_meta(ScreenFit.META_R, r)
	_begin.size = sz
	_begin.position = r.position + ScreenFit.extra(self)


## Pasek wznowienia: ciemna listwa z opisem zapisu i przyciskiem RESUME.
func _build_resume() -> void:
	_resume = Control.new()
	_resume.name = "Resume"
	_resume.position = RESUME.position
	_resume.size = RESUME.size
	var r := Rect2(Vector2.ZERO, RESUME.size)
	_resume.draw.connect(func() -> void:
		if cursor == ON_RESUME:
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
	b.mouse_entered.connect(_point.bind(ON_RESUME))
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
	_point(n)
	_art.texture = UiAssets.texture(StringName(str(c.get("art_id", ""))), Vector2i(1920, 1080))
	_build_orders()
	var last := int(_data.get("level", 0)) if n == int(_data.get("circle", 0)) else 0  # ostatnio wybrany
	var want := int(_args.get("level", last))
	for f in _forms:  # bez wskazania: pierwszy otwarty, jeszcze niezamknięty poziom
		if want == 0 and not f.locked and not f.closed:
			want = f.level
	pick(maxi(1, want))
	_show_step(animate)


func _back() -> void:
	if _busy or _sent:
		return
	if circle == 0:
		back_pressed.emit()
		return
	circle = 0
	level = 0
	_show_step(true)


func _confirm() -> void:
	if circle > 0 and level > 0 and not _busy and not _sent:
		_sent = true
		chosen.emit(level)


func _resume_now() -> void:
	if not _busy and not _sent:
		_sent = true
		resume_pressed.emit()


func _show_step(animate: bool) -> void:
	var orders := circle > 0
	_banner.set_title(str(circle_data(circle).get("name_key", "")) if orders else "UI_LEVEL_BOARD_TITLE")
	_begin.visible = orders
	_place_begin()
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
			f.position.y = ORDERS_Y + SLIDE
			f.modulate.a = 0.0
			var d := STEP_S * 0.3 + i * STAGGER_S
			tw.tween_property(f, "position:y", ORDERS_Y, STEP_S).set_delay(d)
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
	if cursor == ON_RESUME:
		to = ROW + 1 if d == Vector2i.UP else cursor
	elif d.x != 0:
		to = clampi(cursor + d.x, 1, _cases.size())
	elif d.y > 0 and cursor <= ROW:
		to = mini(cursor + ROW, _cases.size())
	elif d.y > 0 and _resume != null:
		to = ON_RESUME
	elif d.y < 0 and cursor > ROW:
		to = cursor - ROW
	_point(to)


## Druk obok; zablokowany nie daje się wybrać – szarpie kłódką.
func _step_orders(dx: int) -> void:
	var f := form(level + dx) if dx != 0 and level + dx >= 1 else null
	if f == null:
		return
	if f.locked:
		f.refuse()
	else:
		pick(f.level)


func _accept() -> void:
	if _busy or _sent:
		return
	if circle > 0:
		_confirm()
	elif cursor == ON_RESUME:
		_resume_now()
	else:
		case_card(cursor).activate()


## Wskaźnik tablicy (klawiatura, pad albo najechanie myszą) – zawsze jeden.
func _point(n: int) -> void:
	cursor = n
	for c in _cases:
		c.point(c.circle == n)
	if _resume != null:
		_resume.queue_redraw()
