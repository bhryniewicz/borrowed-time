# ReelWinShout – okrzyk wygranej NA MASZYNIE („wygrane v2”; autor 18.12.2026: „napis typu RZEŹ ma być na maszynie,
# a wygrana tylko w panelu na górze ekranu”). Słowo (`reel_winfx_shout_<poziom>_<zasób>_<lang>`, zapas – krój
# BTSilkscreenPL + tr()) na nadprożu okna bębnów (ReelHud.LINTEL), w obrębie prawego panelu (węzeł przycina rysowanie
# do szerokości panelu – smugi, linie uderzenia i popiół nie wychodzą poza maszynę). Każdy pokaz linii ma swój okrzyk:
# wjazd (poz. 1–2 – z lewej ze smugą krwi; 3–4 – wbicie z głębi ze smugą strupu i liniami uderzenia), rozżarzenie,
# połysk, dryf w górę; wyjście – rozcięcie po skosie (1–2) / rozpad w popiół (3–4) przed następnym pokazem.
# Pieczęć „×N” (eskalacja) obok słowa; w „Gorącej serii” bez niej – róg zajmuje ReelHotView. Kwota – ReelWinBoard
# (góra ekranu). Czasy z osi ReelPlay; dane tylko z payloadu `reels_spun` (ReelGrid.play()) – UI nic nie liczy.
# „Ogranicz ruch”: zanik bez wjazdu, smug i cząstek.
class_name ReelWinShout
extends Control

const K := preload("res://scripts/ui/j4/reel_win_fx_kit.gd")
const ID_SPEED := &"reel_winfx_fx_speed"
## środek słowa (px panelu): nadproże nad bębnami, lekko w górę – dolna krawędź słowa ledwie dotyka górnego rzędu
const AT := Vector2(0, 2)
## margines od krawędzi panelu i maks. wysokość słowa (poz. 1–2 / 3–4) – słowa 3–4 mieszczą się w szerokości panelu
const MARGIN := 34.0
const WORD_H: Array[float] = [60.0, 82.0]
const EXIT_S: Array[float] = [0.28, 0.42]
const LEAD_S := 0.14  # start okrzyku od początku pokazu linii
const GAP_S := 0.02  # wyjście kończy się przed wjazdem następnego okrzyku
const RM_FADE_S := 0.1
const FONT_SIZES: Array[int] = [40, 40, 48, 56, 64]
## linie uderzenia mocnego okrzyku (`fx_speed`, elipsa wokół słowa) – skala tekstury 1024 px; przycięte do panelu
const SPEED_SC := Vector2(0.44, 0.17)

var grid: ReelGrid

var _play: ReelPlay
var _t := 0.0
var _w := 519.0
var _shows: Array[Dictionary] = []  # {k, t_s, t_x, lvl, strong, res, raw, mult}
var _cur := -1
var _word: ReelWinFxText
var _mult: ReelWinFxText
var _parts: ReelWinFxParts
var _lang := "en"
var _hot := false  # wypłata w „Gorącej serii” – słowo kończy się przed „×N” na rogu pola
var _fired: Dictionary = {}  # klucz → pociągnięcie, w którym już odpalono


func _init() -> void:
	name = "WinShout"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true  # okrzyk, smugi i cząstki tylko w obrębie maszyny
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _ready() -> void:
	_w = float(SidePanelJ4.frame_width())
	size = Vector2(_w, ReelGrid.LAYER_SIZE.y)
	_parts = ReelWinFxParts.new()
	add_child(_parts)
	EventBus.life_started.connect(func(_p: Dictionary) -> void: _end())
	visible = false


func _text() -> ReelWinFxText:
	var w := ReelWinFxText.new()
	w.colors(Pal.BONE, Pal.BONE_SHADE, Pal.BLOOD, Pal.BLOOD, Pal.ALARM)
	w.visible = false
	add_child(w)
	return w


func _slot() -> Vector2:
	var at := ReelHud.LINTEL + AT
	return Vector2((MARGIN + ReelHotView.WORD_RIGHT) * 0.5, at.y) if _hot else at


# --- start / koniec ---

func _process(_delta: float) -> void:
	var p := grid.play() if grid != null else null
	if not ReelWinFx.owns(p):
		if _play != null:
			_end()
		return
	if p != _play:
		_begin(p)
	_t = grid.play_time()
	_tick()


func _begin(p: ReelPlay) -> void:
	_end()
	if _word == null:  # węzły napisów (SubViewport) dopiero przy pierwszej wygranej
		_word = _text()
		_mult = _text()
		move_child(_parts, -1)
	_play = p
	_lang = "pl" if TranslationServer.get_locale().begins_with("pl") else "en"
	_parts.salt = int(p.payload.get("spin_n", 0)) + 31
	var plan := ReelShout.plan_for(p.payload)
	_shows.clear()
	_hot = float((p.payload.get("hot_streak", {}) as Dictionary).get("mult", 1.0)) > 1.0
	var n := p.shows.size()
	for sh in p.shows:
		var k := int(sh["k"])
		var pl: Dictionary = plan[k] if k < plan.size() else {}
		var lvl := maxi(1, int(pl.get("lvl", 1)))
		var strong := lvl >= 3 or p.board_big
		var ex := EXIT_S[1 if strong else 0]
		var t_s := float(sh["t0"]) + LEAD_S
		var t_x := (p.end_s - 0.05 - ex) if k == n - 1 else (float(sh["t1"]) + LEAD_S - GAP_S - ex)
		_shows.append({"k": k, "t_s": t_s, "t_x": maxf(t_x, t_s + 0.3), "lvl": lvl, "strong": strong,
			"res": str(ReelWinBoard.RES_KEY.get(str(sh["res"]), "blood")), "raw": str(sh["res"]),
			"mult": "×%d" % int(pl["mult"]) if int(pl.get("mult", 0)) >= 2 and not _hot else ""})
	_cur = -1
	visible = true


func _end() -> void:
	_play = null
	_cur = -1
	visible = false
	for w: ReelWinFxText in [_word, _mult]:
		if w != null:
			w.visible = false
			w.ghosts = []
	if _parts != null:
		_parts.clear()


# --- oś ---

func _tick() -> void:
	var rm := Settings.reduce_motion
	var cur := -1
	for i in _shows.size():
		if _t >= float(_shows[i]["t_s"]):
			cur = i
	if cur != _cur:
		_cur = cur
		if cur >= 0:
			_setup_word(_shows[cur])
	if cur < 0:
		_word.visible = false
		_mult.visible = false
	else:
		var s := _shows[cur]
		_anim_word(s, float(s["t_s"]), float(s["t_x"]), rm)
		_anim_mult(s, rm)
	queue_redraw()


func _setup_word(s: Dictionary) -> void:
	var lvl := int(s["lvl"])
	var res := str(s["res"])
	var id := _shout_id(lvl, res)
	var col := ReelWinBoard._scheme(str(s["raw"]))
	_word.colors(Pal.BONE, Pal.BONE_SHADE, col[0], col[1], col[2])
	if id != &"":
		var face := StringName(String(id) + "_face")
		_word.set_texture(UiAssets.texture(id), UiAssets.texture(face) if UiAssets.has_file(face) else null)
	else:
		_word.set_font_lines([[_shout_word(lvl, res), FONT_SIZES[clampi(lvl, 1, 4)]]])
	_word.set_burn(K.hash01(int(s["k"]), _parts.salt) * 50.0, 0.0)
	_word.visible = true


func _fit(w: ReelWinFxText, strong: bool) -> float:
	var l := w.letters()
	if l.x <= 0.0 or l.y <= 0.0:
		return 1.0
	var right := ReelHotView.WORD_RIGHT if _hot else _w - MARGIN
	return minf(1.0, minf(WORD_H[1 if strong else 0] / l.y, (right - MARGIN) / l.x))


## Okrzyk: wjazd, rozżarzenie, połysk, dryf w górę; wyjście: rozcięcie po skosie (1–2) / rozpad w popiół (3–4).
func _anim_word(s: Dictionary, t_s: float, t_x: float, rm: bool) -> void:
	var w := _word
	var strong := bool(s["strong"])
	var slot := _slot()
	var ts := _t - t_s
	var fit := _fit(w, strong)
	w.position = slot
	w.ghosts = []
	w.split(false)
	if ts < 0.0:
		w.alpha = 0.0
		return
	if rm:
		w.main_scale = fit
		w.main_off = Vector2.ZERO
		w.alpha = K.seg(ts, 0.0, RM_FADE_S) * (1.0 - K.seg(_t, t_x, t_x + RM_FADE_S))
		w.look(0.0, -1.0, 0.5)
		return
	if _t >= t_x:
		_word_exit(strong, K.seg(_t, t_x, t_x + EXIT_S[1 if strong else 0]), fit, slot)
		return
	var drift := -5.0 * K.out_cubic(K.seg(ts, 0.15, 1.4))
	var hot := 0.0
	if not strong:
		var p := K.out_expo(ts / 0.16)
		w.main_off = Vector2(-60.0 * (1.0 - p), drift)
		w.main_scale = fit * (1.0 + 0.25 * (1.0 - p))
		w.alpha = K.seg(ts, 0.0, 0.05)
		for g in range(3, 0, -1):
			var pg := K.out_expo((ts - 0.018 * g) / 0.16)
			if ts >= 0.018 * g and pg < 0.999:
				w.ghosts.append({"pos": Vector2(-60.0 * (1.0 - pg) - 8.0 * g, -4.0 * (1.0 - pg)),
					"sc": fit * (1.0 + 0.25 * (1.0 - pg)), "col": Color(Pal.BLOOD, 0.22 * w.alpha * (1.0 - pg) / g)})
		hot = K.punch(ts, 0.10, 1.0, 0.06)
	else:
		var p := K.out_expo(ts / 0.14)
		w.main_off = Vector2(0, drift)
		w.main_scale = fit * (1.0 + 0.9 * (1.0 - p)) * (1.0 + K.punch(ts, 0.13, 0.08, 0.08))
		w.alpha = K.seg(ts, 0.0, 0.04)
		for g in range(4, 0, -1):
			var pg := K.out_expo((ts - 0.02 * g) / 0.14)
			if ts >= 0.02 * g and pg < 0.999:
				w.ghosts.append({"pos": Vector2.ZERO, "sc": fit * (1.0 + 0.9 * (1.0 - pg) + 0.12 * g),
					"col": Color(Pal.SCAB, 0.25 * w.alpha * (1.0 - pg))})
		hot = K.punch(ts, 0.13, 1.0, 0.06)
		if _once_at(ts, 0.13, "land_%d" % int(s["k"])):
			_parts.burst(&"ember", slot + Vector2(0, 10), 10, Vector2.UP, 1.3, Vector2(80, 260), Vector2(0.4, 0.9),
				Vector2(3, 6), Vector2(w.letters().x * fit * 0.4, 8))
	var sw := -1.0
	if ts > 0.35 and hot < 0.05:
		var ph := fmod(ts - 0.35, 1.6)
		if ph < 0.5:
			sw = ph / 0.5
	w.look(hot, sw, 0.55 + 0.25 * K.heartbeat(ts) + 0.6 * minf(hot, 1.0))


func _word_exit(strong: bool, u: float, fit: float, slot: Vector2) -> void:
	var w := _word
	w.main_scale = fit
	if u >= 1.0:
		w.alpha = 0.0
		return
	w.alpha = 1.0
	if not strong:
		var e := K.out_cubic(u)
		w.main_off = Vector2(0, -5)
		w.split(true, Vector2(22, -9) * e, Vector2(-22, 9) * e)
		w.alpha = 1.0 - K.in_cubic(u)
		w.look(0.0, -1.0, 0.0)
		return
	w.main_off = Vector2(0, -5.0 - 10.0 * u)
	w.look(0.0, -1.0, 0.0, u * 1.15)
	if int(_t * 60.0) % 2 == 0:
		var half := w.letters() * fit * 0.5
		var x := slot.x - half.x + 2.0 * half.x * u
		_parts.burst(&"ash" if int(_t * 60.0) % 4 == 0 else &"ember", Vector2(x, slot.y - 6.0), 4, Vector2(0.4, -1.0),
			0.8, Vector2(30, 120), Vector2(0.5, 1.2), Vector2(3, 6), Vector2(half.x * 0.3, half.y * 0.6))


## Pieczęć „×N” (eskalacja) – przy prawym górnym rogu słowa, w obrębie panelu.
func _anim_mult(s: Dictionary, rm: bool) -> void:
	var m := str(s["mult"])
	if m == "" or not ReelWinFxText.glyphs_ok("s", m):
		_mult.visible = false
		return
	_mult.set_row([{"glyph": "s", "text": m}])
	var ts := _t - (float(s["t_s"]) + 0.2)
	_mult.visible = ts >= 0.0
	var sc := 1.15
	var half := _mult.letters().x * sc * 0.5
	var wr := _word.letters().x * _word.main_scale * 0.5
	var x := minf(_word.position.x + wr + half - 6.0, _w - MARGIN * 0.5 - half)
	_mult.position = Vector2(x, _word.position.y + _word.main_off.y - 26.0)
	_mult.main_scale = sc * (1.0 if rm else 1.0 + 0.6 * (1.0 - K.out_expo(ts / 0.12)))
	_mult.alpha = _word.alpha * K.seg(ts, 0.0, 0.05)
	_mult.look(0.0 if rm else K.punch(ts, 0.06, 1.0, 0.08), -1.0, 0.5)


func _shout_id(lvl: int, res: String) -> StringName:
	for l in range(clampi(lvl, 1, 4), 0, -1):
		var id := StringName("reel_winfx_shout_%d_%s_%s" % [l, res, _lang])
		if UiAssets.has_file(id):
			return id
	for l in range(clampi(lvl, 1, 4) + 1, 5):
		var id := StringName("reel_winfx_shout_%d_%s_%s" % [l, res, _lang])
		if UiAssets.has_file(id):
			return id
	return &""


func _shout_word(lvl: int, res: String) -> String:
	for l in range(clampi(lvl, 1, 4), 0, -1):
		var key := "HUD_REEL_FX_SHOUT_%d_%s" % [l, res.to_upper()]
		if tr(key) != key:
			return tr(key)
	return tr("HUD_REEL_FX_SHOUT_3_%s" % res.to_upper())


func _once_at(ts: float, at: float, key: String) -> bool:
	if ts < at or _fired.get(key, null) == _play:
		return false
	_fired[key] = _play
	return true


# --- rysowanie (linie uderzenia, kreska rozcięcia) ---

func _draw() -> void:
	if _play == null or Settings.reduce_motion or _cur < 0 or not _word.visible:
		return
	var s := _shows[_cur]
	if bool(s["strong"]):
		_draw_impact_lines(float(s["t_s"]))
	else:
		_draw_slice_line(float(s["t_x"]))


## Linie uderzenia przy wbiciu mocnego okrzyku (`fx_speed` w krwi, elipsa wokół słowa) – węzeł przycina do panelu.
func _draw_impact_lines(t_s: float) -> void:
	if not UiAssets.has_file(ID_SPEED):
		return
	var u := K.seg(_t - t_s, 0.12, 0.45)
	if u <= 0.0 or u >= 1.0:
		return
	var tex := UiAssets.texture(ID_SPEED)
	var sz := tex.get_size() * SPEED_SC * (1.0 + 0.5 * K.out_cubic(u))
	draw_texture_rect(tex, Rect2(_word.position - sz * 0.5, sz), false, Color(Pal.BLOOD, 0.6 * (1.0 - u)))


## Kreska rozcięcia okrzyku poz. 1–2 (pierwsze 35% wyjścia).
func _draw_slice_line(t_x: float) -> void:
	var u := K.seg(_t, t_x, t_x + EXIT_S[0])
	if u <= 0.0 or u >= 0.35:
		return
	var half := _word.letters() * _word.main_scale * 0.5 + Vector2(40, 0)
	half.x = minf(half.x, _w * 0.5 - 8.0)
	var c := _word.position + Vector2(0, -5)
	var p0 := c + Vector2(-half.x, -half.x * 0.18)
	var p1 := c + Vector2(half.x, half.x * 0.18)
	var f := 1.0 - u / 0.35
	draw_line(p0, p1, Color(Pal.BLOOD, 0.5 * f), 9.0, true)
	draw_line(p0, p1, Color(Pal.BONE, f), 3.0, true)
