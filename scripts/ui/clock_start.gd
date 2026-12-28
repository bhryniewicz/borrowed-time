# Start zegara piętra (autor 27.12.2026: „pokazuje się na środku, ile jest, i go wrzuca do timerka”).
# Hak FloorClock: `floor_clock_ready` → na środku pola staje czas piętra (cyfry licznika z panelu, obok zegarek),
# stoi `ui.clock_start.hold_seconds`, potem maleje i łukiem wpada do licznika; przy lądowaniu akcja `start_floor_clock`
# puszcza zegar, a licznik błyska (HourglassNiche.land). Całość trwa `seconds` ze zdarzenia. Łuk idzie górą,
# ale poniżej paska trasy. „Ogranicz ruch”: czas stoi do końca i znika bez lotu.
# Czeka, aż zejdzie plansza piętra (`busy`); w menu pauzy stoi. Myszy nie łapie, ekranu nie przyciemnia.
# `floor_clock_started` spoza tej animacji (start fali, bezpiecznik), koniec życia, wczytanie zapisu – znika od razu.
extends Control

const NICHE := preload("res://scripts/ui/j4/hourglass_niche.gd")
const ACTION := &"start_floor_clock"
const WATCH := &"reel_sym_hourglass"
const WATCH_K := 2.0  # px ekranu na px pliku (pixel art) przy pełnym czasie
const WATCH_GAP := 20.0
const WATCH_INK := 78.0  # szerokość zegarka w pliku razem z marginesem przy cyfrach
const BIG := 4.0  # razy większe cyfry niż w liczniku
const MAX_STEP := 1.0 / 15.0
const POP_FROM := 1.3  # wbija się z większego
const BOW := Vector2(0.6, -280.0)  # punkt łuku: część drogi w bok, px od wysokości startu
const FONT_STEP := 2.0  # rozmiary fontu co 1/2 kroju licznika – resztę robi skala
const SOUND := "alarm_enter"  # tyknięcie starego zegara (szyna Clock); tylko na środku, lot i lądowanie są ciche

## Ekran jeszcze zasłonięty (plansza piętra).
var busy := func() -> bool: return false

var _niche: NICHE
var _field: Control
var _watch: Texture2D
var _text := ""
var _t := -1.0
var _s := 0.0
var _hold := 0.0
var _in := 0.0
var _said := false


func _init() -> void:
	name = "ClockStart"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	hide()


func setup(field: Control, niche: NICHE) -> void:
	_field = field
	_niche = niche
	_watch = UiAssets.texture(WATCH)
	EventBus.floor_clock_ready.connect(_on_ready_clock)
	for s: Signal in [EventBus.floor_clock_started, EventBus.life_started, EventBus.life_ended, EventBus.run_loaded]:
		s.connect(func(_p: Dictionary) -> void: drop())


func active() -> bool:
	return _t >= 0.0


func drop() -> void:
	_t = -1.0
	hide()


## 0 – stoi na środku, 1 – w liczniku.
func flight() -> float:
	if Settings.reduce_motion or _s <= _hold:
		return 0.0
	return clampf((_t - _hold) / (_s - _hold), 0.0, 1.0)


## Środek cyfr na ekranie dla części drogi `u`.
func digits_at(u: float) -> Vector2:
	var a := start_at()
	var b := _target().get_center()
	var c := Vector2(lerpf(a.x, b.x, BOW.x), a.y + BOW.y)
	return a.lerp(c, u).lerp(c.lerp(b, u), u)


## Środek cyfr na początku: razem z zegarkiem stoją na środku pola.
func start_at() -> Vector2:
	var mid := _to_me(_field) * (_field.size * 0.5)
	return mid + Vector2((WATCH_INK * WATCH_K + WATCH_GAP) * 0.5, 0.0)


func _on_ready_clock(p: Dictionary) -> void:
	_text = Hourglass.format_mmss(DB.balance.s_to_ticks(float(p.get("time_s", 0.0))))
	_s = float(p.get("seconds", 0.0))
	_hold = minf(_s, float(DB.balance.get_value("ui.clock_start.hold_seconds", 0.0)))
	_in = float(DB.balance.get_value("ui.clock_start.pop_seconds", 0.0))
	_t = 0.0
	_said = false


func _process(delta: float) -> void:
	if not active():
		return
	visible = not GameAPI.menu_open and not busy.call()
	if not visible:
		return
	if not _said:
		_said = true
		AudioHub.play(SOUND)
	else:
		_t += minf(delta, MAX_STEP)
	if _t >= _s:
		_land()
		return
	queue_redraw()


func _land() -> void:
	drop()
	GameAPI.decide({"id": ACTION})
	if not Settings.reduce_motion:
		_niche.land()


## Tabliczka licznika w układzie tej warstwy.
func _target() -> Rect2:
	return _to_me(_niche) * _niche.timer_rect


func _to_me(c: Control) -> Transform2D:
	return get_global_transform().affine_inverse() * c.get_global_transform()


func _draw() -> void:
	var u := flight()
	u = u * u * (3.0 - 2.0 * u)
	var k := lerpf(BIG, _to_me(_niche).get_scale().y, u)
	if not Settings.reduce_motion and _t < _in:
		k *= lerpf(POP_FROM, 1.0, _t / _in)
	var at := digits_at(u)
	var fk := maxf(1.0, ceilf(k * FONT_STEP) / FONT_STEP)
	draw_set_transform(at, 0.0, Vector2.ONE * (k / fk))
	NICHE.paint_time(self, _text, Vector2.ZERO, fk, Pal.BONE)
	var wk := WATCH_K * k / BIG
	var left := NICHE.time_width(_text) * k * 0.5 + (WATCH_GAP + WATCH_INK * WATCH_K * 0.5) * k / BIG
	draw_set_transform(at - Vector2(left, 0.0), 0.0, Vector2.ONE * wk)
	draw_texture(_watch, -_watch.get_size() * 0.5)
	draw_set_transform(Vector2.ZERO)
