# Wybór poziomu (ScreenLevelSelect, wybór autora 21.12.2026): dwa kroki w jednym ekranie.
#   krok 1 „tablica Kręgów” – 9 teczek (LevelCaseCard, 5 + 4); zamknięty Krąg = teczka z kłódką, bez nazwy i obrazka,
#   krok 2 „zlecenia” – trzy druki obok siebie (LevelOrderForm) na przygaszonym mini arcie Kręgu, DESCEND w prawym
#   dolnym rogu. BACK / `ui_cancel` cofa o krok, z kroku 1 – `back_pressed`.
# Klawiatura i pad: `ui_left/right/up/down` (i WASD) – teczka albo druk, `ui_accept` – otwórz / zejdź.
# Na dole opcjonalny pasek wznowienia przerwanej gry (`resume_pressed`; z klawiatury strzałką w dół z drugiego rzędu).
# Reguły: poziom 1 otwarty, następny po zamknięciu poprzedniego; Krąg otwiera się po zamknięciu 3 poziomów
# poprzedniego, więc każdy Krąg przed ostatnim otwartym jest zrobiony w całości.
# Przejście: teczki gasną, mini art wchodzi z lekkiego zbliżenia, druki wsuwają się od dołu po kolei (STEP_S);
# „Ogranicz ruch” – od razu. Niepodpięte do GameAPI: LEVELS, BEST i SAVE to treść PRZYKŁADOWA do czasu danych Mechanika.
class_name LevelSelectScreen
extends Control

signal chosen(level: int)  # Krąg w `circle`
signal back_pressed
signal resume_pressed

const CIRCLES := 9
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
const SLIDE := 90.0
const MARGIN := 32.0
const BACK_SIZE := Vector2(240, 75)
const BEGIN_SIZE := Vector2(400, 75)
const RESUME := Rect2(320, 980, 1120, 64)
const ON_RESUME := CIRCLES + 1  # wskaźnik na pasku wznowienia
const DIRS: Dictionary = {&"ui_left": Vector2i.LEFT, &"ui_right": Vector2i.RIGHT, &"ui_up": Vector2i.UP,
	&"ui_down": Vector2i.DOWN}
const WASD: Dictionary = {KEY_A: Vector2i.LEFT, KEY_D: Vector2i.RIGHT, KEY_W: Vector2i.UP, KEY_S: Vector2i.DOWN}

const LEVELS: Array[Dictionary] = [
	{"n": 1, "sand": 1.0, "wave": 0, "pay": 1.0},
	{"n": 2, "sand": 1.2, "wave": 1, "pay": 1.5},
	{"n": 3, "sand": 1.4, "wave": 2, "pay": 2.0},
]
const BEST: Dictionary = {1: {"t": "14:32", "wave": 21}, 2: {"t": "9:05", "wave": 13}, 3: {"t": "6:48", "wave": 9}}
const SAVE: Dictionary = {"circle": 1, "level": 2, "wave": 7}

var circle := 0  # 0 = krok 1
var level := 0  # 0 = nic nie wybrane
var cursor := 1  # wskazana teczka 1…9 albo ON_RESUME
var _args: Dictionary = {}
var _open := 1  # ostatni otwarty Krąg
var _all_done := 0  # Kręgi 1…n zrobione w całości
var _closed: Array[int] = []  # zamknięte poziomy ostatniego otwartego Kręgu
var _locked: Array[int] = []
var _busy := false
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


## `circles_open` (ostatni otwarty Krąg), `all_done` (Kręgi 1…n zrobione w całości), `closed` [zamknięte poziomy
## ostatniego otwartego Kręgu], `locked` (puste = z reguły), `selected` (poziom), `step` 1|2, `circle` (krok 2;
## domyślnie ostatni otwarty), `resume` bool.
func setup(p_args: Dictionary) -> void:
	_args = p_args


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_all_done = clampi(int(_args.get("all_done", 0)), 0, CIRCLES)
	_open = clampi(maxi(int(_args.get("circles_open", 1)), _all_done + 1), 1, CIRCLES)
	for v: Variant in _args.get("closed", []):
		_closed.append(int(v))
	for v: Variant in _args.get("locked", []):
		_locked.append(int(v))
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
	if bool(_args.get("resume", false)):
		_build_resume()
	_banner = ScreenBanner.attach(self, "UI_LEVEL_BOARD_TITLE")
	_point(_open)
	if int(_args.get("step", 1)) == 2:
		_open_circle(clampi(int(_args.get("circle", _open)), 1, _open), false)
	else:
		_show_step(false)
	ScreenFit.attach(self)


func case_card(n: int) -> LevelCaseCard:
	return _cases[n - 1]


## Druk poziomu `n`; w kroku 1 – null.
func form(n: int) -> LevelOrderForm:
	return _forms[n - 1] if n <= _forms.size() else null


func pick(n: int) -> void:
	if n < 1 or n > _forms.size() or _forms[n - 1].locked:
		return
	level = n
	for f in _forms:
		f.select(f.level == n)


## Zamknięte poziomy Kręgu `n`.
func closed_levels(n: int) -> Array[int]:
	if n < _open or n <= _all_done:
		return [1, 2, 3]
	if n == _open:
		return _closed
	return []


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
	for i in CIRCLES:
		var row := 0 if i < ROW else 1
		var count := ROW if row == 0 else CIRCLES - ROW
		var w := count * LevelCaseCard.SIZE.x + (count - 1) * GAP
		var c := LevelCaseCard.new()
		c.setup(i + 1, i < _open, closed_levels(i + 1))
		c.position = Vector2(roundf((1920.0 - w) * 0.5) + (i - row * ROW) * (LevelCaseCard.SIZE.x + GAP),
			BOARD_Y + row * ROW_H)
		c.picked.connect(_open_circle.bind(true))
		c.hovered.connect(_point)
		_board.add_child(c)
		_cases.append(c)


func _build_orders() -> void:
	UiBits.clear(_desk)
	_forms.clear()
	var closed := closed_levels(circle)
	var w := 3 * LevelOrderForm.SIZE.x + 2 * ORDER_GAP
	for lv: Dictionary in LEVELS:
		var n := int(lv["n"])
		var f := LevelOrderForm.new()
		f.setup(lv, {"circle": circle, "locked": _is_locked(n, closed), "closed": closed.has(n),
			"best": BEST[n] if closed.has(n) else {}})
		f.position = Vector2(roundf((1920.0 - w) * 0.5) + (n - 1) * (LevelOrderForm.SIZE.x + ORDER_GAP), ORDERS_Y)
		f.picked.connect(pick)
		_desk.add_child(f)
		_forms.append(f)


func _is_locked(n: int, closed: Array[int]) -> bool:
	if not _locked.is_empty():
		return _locked.has(n)
	return n > 1 and not closed.has(n - 1)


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
	_begin = PlaqueButton.make(tr("UI_LEVEL_BEGIN"), BEGIN_SIZE, true)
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
	var text := tr("UI_LEVEL_SAVE_FMT").format({"circle": LevelPaper.circle_part(int(SAVE["circle"]), 0),
		"level": tr("UI_LEVEL_%d_NAME" % int(SAVE["level"])), "n": int(SAVE["wave"])})
	_resume.add_child(LevelPaper.ink(text, 24, Pal.BONE, Rect2(30, 17, r.size.x - 290, 30)))
	var b := PlaqueButton.make(tr("UI_LEVEL_RESUME"), Vector2(230, 64))
	b.name = "ResumeButton"
	b.seal = false
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(resume_pressed.emit)
	b.mouse_entered.connect(_point.bind(ON_RESUME))
	_resume.add_child(b)
	b.size = b.get_combined_minimum_size().max(Vector2(230, 64))
	b.position = Vector2(r.size.x - b.size.x, 0)
	ScreenFit.mark(_resume, &"center", &"end")
	add_child(_resume)


# --- kroki ---

func _open_circle(n: int, animate: bool) -> void:
	if _busy:
		return
	circle = n
	level = 0
	_point(n)
	_art.texture = UiAssets.texture(StringName("circle_art_%d" % n), Vector2i(1920, 1080))
	_build_orders()
	var want := int(_args.get("selected", 0))
	for f in _forms:  # bez wskazania: pierwszy otwarty, jeszcze niezamknięty poziom
		if want == 0 and not f.locked and not closed_levels(n).has(f.level):
			want = f.level
	pick(maxi(1, want))
	_show_step(animate)


func _back() -> void:
	if _busy:
		return
	if circle == 0:
		back_pressed.emit()
		return
	circle = 0
	level = 0
	_show_step(true)


func _confirm() -> void:
	if circle > 0 and level > 0 and not _busy:
		chosen.emit(level)


func _show_step(animate: bool) -> void:
	var orders := circle > 0
	_banner.set_title("UI_CIRCLE_TITLE_%d" % circle if orders else "UI_LEVEL_BOARD_TITLE")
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
		if _busy:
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
		to = clampi(cursor + d.x, 1, CIRCLES)
	elif d.y > 0 and cursor <= ROW:
		to = mini(cursor + ROW, CIRCLES)
	elif d.y > 0 and _resume != null:
		to = ON_RESUME
	elif d.y < 0 and cursor > ROW:
		to = cursor - ROW
	_point(to)


## Druk obok; zablokowany nie daje się wybrać – szarpie pasem z kłódką.
func _step_orders(dx: int) -> void:
	var f := form(level + dx) if dx != 0 and level + dx >= 1 else null
	if f == null:
		return
	if f.locked:
		f.refuse()
	else:
		pick(f.level)


func _accept() -> void:
	if _busy:
		return
	if circle > 0:
		_confirm()
	elif cursor == ON_RESUME:
		resume_pressed.emit()
	else:
		case_card(cursor).activate()


## Wskaźnik tablicy (klawiatura, pad albo najechanie myszą) – zawsze jeden.
func _point(n: int) -> void:
	cursor = n
	for c in _cases:
		c.point(c.circle == n)
	if _resume != null:
		_resume.queue_redraw()
