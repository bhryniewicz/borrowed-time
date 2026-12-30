# ReelHotView – „Gorąca seria” na automacie: sam mnożnik „×N” na prawym górnym rogu pola bębnów (decyzja autora
# 24.12.2026: bez nazwy, opisu, żarników i ognia; tylko postać z tą cechą – Hazardzista; bez serii nie ma nic).
# Dane: snapshot `reels.hot_streak` (ReelHotStreak.to_json) – UI nic nie liczy i nie słucha reels_hot_*: przychodzą od
# razu po pociągnięciu. Stan na maszynie (`shown`) zmienia się dopiero po pokazie zakręcenia (ReelNearMiss.secret,
# ReelGrid.busy) – do tej chwili panel wygląda tak samo przy każdym wyniku.
# * napis = rodzina kwot wygranej (ReelWinFxText, glify `reel_winfx_glyphs_l`), pod kątem, zachodzi na ramę;
# * start – „×2” wbija się w róg; wzrost – przysiad, stara cyfra wylatuje górą, nowa wskakuje, dwa pompnięcia, iskry;
#   każdy stopień większy i czerwieńszy; premia doliczona do wygranej – krótkie pompnięcie;
# * koniec – napis pęka po skosie i rozpada się w popiół;
# * szczeliny wokół pól lekko czerwienieją ze stopniem (ReelCellShape), bez migotania.
# „Ogranicz ruch”: cyfra i barwa od razu, bez iskier. W maszynie bonusowej (inna rama) całość schowana.
class_name ReelHotView
extends Control

enum Fx { NONE, START, STEP, END }

const K := preload("res://scripts/ui/j4/reel_win_fx_kit.gd")
const HEATS := 4  # stopnie wyglądu; więcej stopni w danych rozkłada się na te cztery
## środek napisu (px panelu v6): prawy górny róg pola bębnów, napis zachodzi na ramę
const AT := Vector2(420, 229)
const TILT := -0.15  # rad – prawa strona w górę
const GLYPHS := "l"
const PAY_AT_S := 0.85  # od startu ostatniej linii (najpóźniej w fazie sumy)
const FONT_PX := 64  # zapas bez atlasu glifów
const SIZE_OF: Array[float] = [0.70, 0.70, 0.78, 0.86, 0.95]  # skala napisu na stopniu
const RED_OF: Array[float] = [0.0, 0.30, 0.52, 0.74, 0.95]  # czerwień lica
const GLOW_OF: Array[float] = [0.0, 0.25, 0.40, 0.55, 0.70]
# --- czasy (s) ---
const START_S := 0.7
const STEP_S := 0.75
const END_S := 1.0
const SQUAT_S := 0.07  # przysiad przed skokiem
const HIT_S := 0.17  # nowa cyfra siada
const PUMP2_S := 0.40  # drugie, mniejsze pompnięcie
const SLAM_S := 0.18
const CRACK_S := 0.10
const FALL_S := 0.34
const TINT_S := 0.35
const HIDE_S := 0.25
const HOP := 18.0
const SHOW_DIM := 0.55  # szczeliny słabsze w czasie pokazu linii – symbole ważniejsze

const SND_START := "hot_start"
const SND_STEP := "hot_step"
const SND_END := "hot_end"
const SND_STEP_PITCH := 0.09  # każdy kolejny stopień serii gra `hot_step` o tyle wyżej

## szczeliny stopnia: [barwa w szczelinie, brzeg kamienia, siła]
const SEAMS: Array[Array] = [
	[Pal.SCAB_DARK, Pal.SCAB_DARK, 0.0],
	[Pal.SCAB_DARK, Pal.SCAB_DARK, 0.55],
	[Pal.SCAB, Pal.SCAB_DARK, 0.60],
	[Pal.SCAB, Pal.SCAB, 0.75],
	[Pal.BLOOD, Pal.SCAB, 0.80],
]

var grid: ReelGrid
var bonus: ReelBonus

## Stan na maszynie = ostatni pokazany snapshot `reels.hot_streak`.
var shown: Dictionary = {}

var _dirty := true
var _force := true
var _fx := Fx.NONE
var _fx_t := 0.0
var _heat := 0  # stopień wyglądu; po końcu serii zostaje na czas pękania
var _from := 0  # stopień przed zmianą
var _glow := 0.0  # barwa szczelin (płynnie do `_heat`)
var _drawn := -1.0
var _vis := 1.0
var _clock := 0.0
var _pay_t := 99.0  # od doliczenia premii do wygranej
var _paid: ReelPlay
var _fired := false
var _seams: Control
var _pivot: Node2D
var _whole: ReelWinFxText  # „×3” w spoczynku i przy końcu
var _cross: ReelWinFxText  # „×” na czas wymiany cyfry
var _digit: ReelWinFxText
var _old: ReelWinFxText
var _sparks: ReelWinFxParts
var _text := ""
var _old_text := ""


func _init() -> void:
	name = "ReelHotView"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_seams = Control.new()
	_seams.name = "Seams"
	_seams.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seams.size = ReelGrid.LAYER_SIZE
	_seams.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_seams.draw.connect(_draw_seams)
	add_child(_seams)
	_pivot = Node2D.new()
	_pivot.position = AT
	_pivot.rotation = TILT
	add_child(_pivot)
	add_to_group(ReelNearMiss.SECRET_GROUP)
	EventBus.reels_spun.connect(func(_p: Dictionary) -> void: refresh())
	for s: Signal in [EventBus.life_started, EventBus.life_ended, EventBus.run_loaded]:
		s.connect(func(_p: Dictionary) -> void:
			_force = true
			refresh())
	_sync()


## Węzły napisu (SubViewport) dopiero przy pierwszej serii.
func _make_texts() -> void:
	if _whole != null:
		return
	_old = _word()
	_cross = _word()
	_digit = _word()
	_whole = _word()
	_sparks = ReelWinFxParts.new()
	add_child(_sparks)


func _word() -> ReelWinFxText:
	var w := ReelWinFxText.new()
	w.colors(Pal.BONE, Pal.BONE_SHADE, Pal.BLOOD, Pal.BLOOD, Pal.ALARM)
	w.visible = false
	_pivot.add_child(w)
	return w


## Stan gry mógł się zmienić – przejęcie w najbliższej klatce po końcu pokazu (grupa ReelNearMiss.SECRET_GROUP).
func refresh() -> void:
	_dirty = true


## Wygląd dla testów: to, co gracz może z niego odczytać.
func look() -> Array:
	return [visible, shown.get("active", false), shown.get("level", 0), _text, _fx, _heat]


# --- stan ---

func _waiting() -> bool:
	return ReelNearMiss.secret or (grid != null and grid.busy() and not Settings.reduce_motion) or _in_bonus()


func _in_bonus() -> bool:
	return bonus != null and bonus.state != ReelBonus.St.IDLE


func _process(delta: float) -> void:
	if _dirty and (_force or not _waiting()):
		_sync()
	if not visible:
		return
	_clock += delta
	_fx_t += delta
	_pay_t += delta
	if _fx != Fx.NONE and _fx_t >= [0.0, START_S, STEP_S, END_S][_fx]:
		_set_fx(Fx.NONE, heat_of(shown))
	var goal := 0.0 if _fx == Fx.END else float(_heat)
	_glow = goal if Settings.reduce_motion else move_toward(_glow, goal, delta / TINT_S * maxf(1.0, float(_from)))
	var hide_to := 0.0 if _in_bonus() and bonus.state != ReelBonus.St.PENDING else 1.0
	_vis = hide_to if Settings.reduce_motion else move_toward(_vis, hide_to, delta / HIDE_S)
	modulate.a = _vis
	_watch_pay()
	_pose()
	var k := _glow * (SHOW_DIM if grid != null and grid.busy() and not grid.spinning else 1.0)
	if not is_equal_approx(k, _drawn):
		_drawn = k
		_seams.queue_redraw()


func _sync() -> void:
	_dirty = false
	var jump := _force
	_force = false
	apply(Run.reels.hot.to_json(Run.reels.streak) if Run.is_alive and Run.reels != null else {}, jump)


## Jedyne wejście stanu: snapshot `reels.hot_streak`; `jump` – od razu, bez ruchu (nowe życie, wczytanie gry).
func apply(state: Dictionary, jump := false) -> void:
	var was := shown
	shown = state
	var on := bool(shown.get("active", false))
	var was_on := bool(was.get("active", false))
	jump = jump or not bool(shown.get("available", false))
	if jump or on == was_on and int(shown.get("level", 0)) == int(was.get("level", 0)):
		if jump:
			_text = mult_text(float(shown["mult"])) if on else ""
			_glow = float(heat_of(shown))
			_from = heat_of(shown)
			_set_fx(Fx.NONE, heat_of(shown))
		return
	_from = _heat
	_old_text = _text
	if on:
		_text = mult_text(float(shown["mult"]))
		_set_fx(Fx.STEP if was_on else Fx.START, heat_of(shown))
		if was_on:
			AudioHub.play(SND_STEP, {"pitch": 1.0 + SND_STEP_PITCH * maxi(0, int(shown["level"]) - 2)})
		else:
			AudioHub.play(SND_START)
	else:
		_set_fx(Fx.END, _heat)
		AudioHub.play(SND_END)


func _set_fx(fx: Fx, heat: int) -> void:
	if fx != Fx.NONE and Settings.reduce_motion:
		fx = Fx.NONE
		heat = heat_of(shown)
	_fx = fx
	_fx_t = 0.0
	_fired = false
	_heat = heat
	_drawn = -1.0
	visible = heat > 0
	if heat <= 0:
		_text = ""
		return
	_make_texts()
	_set_text(_whole, _text)
	if fx == Fx.STEP:
		_set_text(_cross, _text.left(1))
		_set_text(_digit, _text.substr(1))
		_set_text(_old, _old_text.substr(1))
	if fx == Fx.END:
		_sparks.salt = int(_clock * 60.0)
		_whole.set_burn(K.hash01(_sparks.salt, 7) * 50.0, 0.0)
	_pose()


static func _set_text(w: ReelWinFxText, s: String) -> void:
	w.set_row([{"glyph": GLYPHS, "text": s} if ReelWinFxText.glyphs_ok(GLYPHS, s) else {"font": FONT_PX, "text": s}])


## Stopień wyglądu 0..HEATS: pierwszy stopień serii = 1, najwyższy = HEATS.
static func heat_of(s: Dictionary) -> int:
	if not bool(s.get("active", false)):
		return 0
	var top := int(s.get("max_level", 1))
	return HEATS if top <= 1 else 1 + roundi(float(int(s["level"]) - 1) * float(HEATS - 1) / float(top - 1))


## „×3” z mnożnika.
static func mult_text(m: float) -> String:
	return "×%s" % DB.whole_num(m)


## Mnożnik serii na tym pociągnięciu (1.0 – bez premii).
static func hot_mult(p: ReelPlay) -> float:
	var h: Dictionary = p.payload.get("hot_streak", {})
	return 1.0 if (h.get("extra", {}) as Dictionary).is_empty() else float(h.get("mult", 1.0))


## Premia serii w ostatniej linii pokazu – napis odpowiada pompnięciem.
func _watch_pay() -> void:
	var p := grid.play() if grid != null else null
	if p == null or p == _paid or not ReelWinFx.owns(p) or hot_mult(p) <= 1.0:
		return
	if grid.play_time() >= minf(p.tw0, float(p.shows[-1]["t0"]) + PAY_AT_S):
		_paid = p
		if not Settings.reduce_motion:
			_pay_t = 0.0


# --- napis ---

func _pose() -> void:
	var sc := SIZE_OF[_heat]
	var at := AT
	var tilt := TILT
	var hot := K.punch(_pay_t, 0.0, 0.8, 0.09)
	var swap := _fx == Fx.STEP and _fx_t < HIT_S
	_whole.visible = not swap
	_whole.alpha = 1.0
	_whole.split(false)
	for w: ReelWinFxText in [_cross, _digit, _old]:
		w.visible = swap
	var burn := 0.0
	var red := RED_OF[_heat]
	match _fx:
		Fx.NONE:
			sc *= 1.0 + K.punch(_pay_t, 0.0, 0.26, 0.09)
		Fx.START:
			var p := K.out_cubic(_fx_t / SLAM_S)
			sc *= 1.0 + 1.3 * (1.0 - p) + K.punch(_fx_t, SLAM_S, 0.30, 0.08) + K.punch(_fx_t, PUMP2_S, 0.12, 0.08)
			tilt += 0.35 * (1.0 - p)
			_whole.alpha = K.seg(_fx_t, 0.0, 0.05)
			hot = K.punch(_fx_t, SLAM_S * 0.7, 1.0, 0.10)
			_spark_once(SLAM_S)
		Fx.STEP:
			var grow := K.seg(_fx_t, SQUAT_S, HIT_S)
			sc = lerpf(SIZE_OF[_from], sc, grow)
			red = lerpf(RED_OF[_from], red, grow)
			sc *= 1.0 - 0.16 * sin(PI * K.seg(_fx_t, 0.0, SQUAT_S + 0.03))
			sc *= 1.0 + K.punch(_fx_t, HIT_S, 0.46, 0.085) + K.punch(_fx_t, PUMP2_S, 0.17, 0.08)
			at.y -= HOP * sin(PI * K.seg(_fx_t, SQUAT_S, SQUAT_S + 0.24))
			tilt -= 0.10 * sin(PI * K.seg(_fx_t, SQUAT_S, SQUAT_S + 0.24))
			hot = K.punch(_fx_t, HIT_S - 0.02, 1.0, 0.09)
			_pose_swap(sc, red)
			_spark_once(HIT_S)
		Fx.END:
			hot = K.punch(_fx_t, 0.0, 0.9, 0.05)
			if _fx_t < CRACK_S:
				at.x += 3.0 if int(_fx_t * 60.0) % 4 < 2 else -3.0
			else:
				var open := K.out_expo((_fx_t - CRACK_S) / 0.10)
				var fall := K.seg(_fx_t, FALL_S, END_S)
				_whole.split(true, Vector2(7, -5) * open + Vector2(14, 6) * fall,
					Vector2(-7, 5) * open + Vector2(-12, 46) * K.in_cubic(fall))
				burn = fall * 1.15
				red *= 1.0 - 0.8 * fall
			_spark_once(CRACK_S)
	_pivot.position = at
	_pivot.rotation = tilt
	_whole.main_scale = sc
	_whole.tint(Pal.ALARM, red)
	_whole.look(minf(hot, 1.0), -1.0, 0.0 if _fx == Fx.END and _fx_t > CRACK_S else GLOW_OF[_heat], burn)
	for w: ReelWinFxText in [_whole, _cross, _digit, _old]:
		w.place_now()


## Wymiana cyfry: „×” stoi, stara cyfra wylatuje górą, nowa wskakuje od dołu.
func _pose_swap(sc: float, red: float) -> void:
	var u := K.seg(_fx_t, SQUAT_S, HIT_S)
	var adv := Vector2(_cross.letters().x, _digit.letters().x) * sc * 0.5
	_cross.main_off = Vector2(-adv.y, 0)
	var y_new := 40.0 * (1.0 - K.out_cubic(u))
	_digit.main_off = Vector2(adv.x, y_new)
	_digit.alpha = K.seg(u, 0.0, 0.35)
	_old.main_off = Vector2(adv.x, -52.0 * K.out_cubic(u))
	_old.alpha = 1.0 - K.in_cubic(u)
	for w: ReelWinFxText in [_cross, _digit, _old]:
		w.main_scale = sc
		w.tint(Pal.ALARM, red)
		w.look(u if w != _old else 0.0, -1.0, GLOW_OF[_from])


func _spark_once(at_s: float) -> void:
	if _fired or _fx_t < at_s:
		return
	_fired = true
	var half := _whole.letters() * SIZE_OF[_heat] * 0.4
	if _fx == Fx.END:
		_sparks.burst(&"ash", AT, 16, Vector2(0.1, -1), 1.4, Vector2(20, 110), Vector2(0.5, 1.0), Vector2(3, 7), half)
		_sparks.burst(&"blood", AT, 8, Vector2.UP, 1.5, Vector2(60, 190), Vector2(0.3, 0.6), Vector2(4, 7), half)
		return
	_sparks.salt = int(shown.get("level", 1)) * 13
	_sparks.burst(&"spark", AT, 5 + 2 * _heat, Vector2.UP, PI, Vector2(170, 380), Vector2(0.18, 0.38), Vector2(3, 5),
		half)
	_sparks.burst(&"ember", AT, 6 + 3 * _heat, Vector2.UP, 1.9, Vector2(60, 210), Vector2(0.4, 0.8), Vector2(3, 6),
		half)


# --- szczeliny między kamieniami ---

func _draw_seams() -> void:
	if _drawn <= 0.0:
		return
	var dim := _drawn / maxf(_glow, 0.001)
	var lo := clampi(floori(_glow), 0, HEATS)
	var a: Array = SEAMS[lo]
	var b: Array = SEAMS[mini(lo + 1, HEATS)]
	var u := _glow - float(lo)
	var k := lerpf(float(a[2]), float(b[2]), u) * dim
	for i in ReelGrid.COLS * ReelGrid.ROWS:
		ReelCellShape.draw(_seams, i, ReelCellShape.Part.HALO, Color((a[0] as Color).lerp(b[0], u), k))
		ReelCellShape.draw(_seams, i, ReelCellShape.Part.GLOW, Color((a[1] as Color).lerp(b[1], u), k))
