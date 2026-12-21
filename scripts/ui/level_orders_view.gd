# LevelOrdersView – układ D ekranu wyboru poziomu (makieta 21.12.2026, „bardziej jak w Slotbound” – struktura, nie
# styl): dwa kroki w jednym ekranie.
#   krok 1 „tablica Kręgów” – 9 teczek (LevelCaseCard, 5 + 4), zaplombowane bez nazwy i obrazka,
#   krok 2 „zlecenia” – trzy druki obok siebie (LevelOrderForm) na przygaszonym mini arcie Kręgu, DESCEND w prawym
#   dolnym rogu. BACK / Esc cofa o krok, z kroku 1 – `back_pressed`.
# Na dole opcjonalny pasek wznowienia przerwanej gry (`resume_pressed`).
# Przejście: teczki gasną, mini art wchodzi z lekkiego zbliżenia, druki wsuwają się od dołu po kolei (STEP_S);
# „Ogranicz ruch” – od razu. Bez GameAPI; sygnały przekazuje LevelSelectScreen.
class_name LevelOrdersView
extends Control

signal chosen(level: int)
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

# ROBOCZE – przykładowe rekordy i zapis (treść makiety).
const BEST: Dictionary = {1: {"t": "14:32", "wave": 21}, 2: {"t": "9:05", "wave": 13}, 3: {"t": "6:48", "wave": 9}}
const SAVE: Dictionary = {"circle": 1, "level": 2, "wave": 7}

var circle := 0  # 0 = krok 1
var level := 0  # 0 = nic nie wybrane
var _args: Dictionary = {}
var _open := 1
var _closed: Array[int] = []
var _locked: Array[int] = []
var _busy := false
var _banner: ScreenBanner
var _art: TextureRect
var _shade: ColorRect
var _board: Control
var _desk: Control
var _cases: Array[LevelCaseCard] = []
var _forms: Array[LevelOrderForm] = []
var _begin: PlaqueButton


## `circles_open`, `closed` [zamknięte poziomy Kręgu I], `locked` (puste = z reguły: poprzedni zamknięty), `selected`,
## `step` 1|2, `resume` bool.
func setup(p_args: Dictionary) -> void:
	_args = p_args


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_open = clampi(int(_args.get("circles_open", 1)), 1, CIRCLES)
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
	if int(_args.get("step", 1)) == 2:
		_open_circle(1, false)
	else:
		_show_step(false)
	ScreenFit.attach(self)


func case_card(n: int) -> Control:
	return _cases[n - 1]


## Druk poziomu `n`; w kroku 1 – null.
func form(n: int) -> Control:
	return _forms[n - 1] if n <= _forms.size() else null


func pick(n: int) -> void:
	if n < 1 or n > _forms.size() or _forms[n - 1].locked:
		return
	level = n
	for f in _forms:
		f.select(f.level == n)
	_fill_begin()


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
	var none: Array[int] = []
	for i in CIRCLES:
		var row := 0 if i < ROW else 1
		var count := ROW if row == 0 else CIRCLES - ROW
		var w := count * LevelCaseCard.SIZE.x + (count - 1) * GAP
		var c := LevelCaseCard.new()
		c.setup(i + 1, i < _open, _closed if i == 0 else none)
		c.position = Vector2(roundf((1920.0 - w) * 0.5) + (i - row * ROW) * (LevelCaseCard.SIZE.x + GAP),
			BOARD_Y + row * ROW_H)
		c.picked.connect(_open_circle.bind(true))
		_board.add_child(c)
		_cases.append(c)


func _build_orders() -> void:
	UiBits.clear(_desk)
	_forms.clear()
	var closed: Array[int] = []
	if circle == 1:
		closed = _closed
	var w := 3 * LevelOrderForm.SIZE.x + 2 * ORDER_GAP
	for lv: Dictionary in LevelSelectScreen.LEVELS:
		var n := int(lv["n"])
		var f := LevelOrderForm.new()
		f.setup(lv, {"circle": circle, "locked": _is_locked(n, closed), "closed": closed.has(n),
			"best": BEST[n] if closed.has(n) else {}})
		f.position = Vector2(roundf((1920.0 - w) * 0.5) + (n - 1) * (LevelOrderForm.SIZE.x + ORDER_GAP), ORDERS_Y)
		f.picked.connect(pick)
		_desk.add_child(f)
		_forms.append(f)


## Poziom 1 zawsze otwarty; następny po zamknięciu poprzedniego. `--locked` sondy nadpisuje regułę.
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
	_begin.size = _begin.get_combined_minimum_size().max(BEGIN_SIZE)
	_begin.position = Vector2(1920 - MARGIN, 1080 - MARGIN) - _begin.size
	ScreenFit.mark(_begin, &"end", &"end")
	add_child(_begin)


func _fill_begin() -> void:
	_begin.visible = circle > 0
	_begin.disabled = level == 0


## Pasek wznowienia: ciemna listwa z opisem zapisu i przyciskiem RESUME.
func _build_resume() -> void:
	var bar := Control.new()
	bar.name = "Resume"
	bar.position = RESUME.position
	bar.size = RESUME.size
	var r := Rect2(Vector2.ZERO, RESUME.size)
	bar.add_child(LevelPaper.rect(Rect2(Vector2(6, 6), r.size), Pal.INK))
	bar.add_child(LevelPaper.rect(r, Pal.INK))
	bar.add_child(LevelPaper.rect(r.grow(-3), Pal.VOID_2))
	bar.add_child(LevelPaper.rect(Rect2(3, 3, 8, r.size.y - 6), Pal.BLOOD))
	var text := tr("UI_LEVEL_SAVE_FMT").format({"circle": LevelPaper.circle_part(int(SAVE["circle"]), 0),
		"level": tr("UI_LEVEL_%d_NAME" % int(SAVE["level"])), "n": int(SAVE["wave"])})
	bar.add_child(LevelPaper.ink(text, 24, Pal.BONE, Rect2(30, 17, r.size.x - 290, 30)))
	var b := PlaqueButton.make(tr("UI_LEVEL_RESUME"), Vector2(230, 64))
	b.name = "ResumeButton"
	b.seal = false
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func() -> void: resume_pressed.emit())
	bar.add_child(b)
	b.size = b.get_combined_minimum_size().max(Vector2(230, 64))
	b.position = Vector2(r.size.x - b.size.x, 0)
	ScreenFit.mark(bar, &"center", &"end")
	add_child(bar)


# --- kroki ---

func _open_circle(n: int, animate: bool) -> void:
	if _busy:
		return
	circle = n
	level = 0
	_art.texture = UiAssets.texture(StringName("circle_art_%d" % n), Vector2i(1920, 1080))
	_build_orders()
	var want := int(_args.get("selected", 0))
	for f in _forms:  # bez wskazania: pierwszy otwarty, jeszcze niezamknięty poziom
		if want == 0 and not f.locked and not (n == 1 and _closed.has(f.level)):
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
	_fill_begin()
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


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or event.is_echo() or not event.is_pressed():
		return
	var k := event as InputEventKey
	if k == null:
		return
	match k.keycode:
		KEY_LEFT, KEY_A:
			pick(level - 1)
		KEY_RIGHT, KEY_D:
			pick(level + 1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_confirm()
		KEY_ESCAPE:
			_back()
		_:
			return
	get_viewport().set_input_as_handled()
