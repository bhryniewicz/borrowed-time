# ReelWinBoard – pole wygranych u góry ekranu, na środku pola gry („wygrane v2”). Autor 18.12.2026: „wygrana tylko
# w tym panelu na górze ekranu” – TYLKO nabijana kwota z podpisem / ikoną waluty (Krew – czerwienie, Dusze – zieleń
# łaski, piasek), bez okrzyku (okrzyk – ReelWinShout na nadprożu maszyny) i bez mocnego wariantu „WIELKI STRZAŁ!”.
# Kilka linii / walut: każda waluta ma stałe miejsce w rzędzie (układ liczony raz z kwot końcowych – nic nie skacze);
# każdy pokaz linii dolicza swoją kwotę do bieżącej sumy waluty, w fazie sumy liczba dochodzi do `total` z payloadu.
# Tabliczka dopasowana do treści: `reel_winfx_board` cięta w poziomie na 3 części (końce bez zniekształceń, środek
# rozciągnięty) i przeskalowana do wysokości BOARD_H; brak tekstury – zapas kodem (ReelWinFxKit.draw_plaque).
# Glify `reel_winfx_glyphs_s`, podpisy `reel_winfx_unit_*` / `icon_sand`; brak – krój BTSilkscreenPL + tr().
# „Gorąca seria” (payload `hot_streak`): kwota linii skacze do kwoty z mnożnikiem, pod tabliczką dopisek z „×N” i premią.
# Widoczne tylko w czasie pokazu (wjazd z góry, wyjazd w górę). Czasy z osi ReelPlay; dane tylko z payloadu
# `reels_spun` (ReelGrid.play()) – UI nic nie liczy. „Ogranicz ruch”: zanik bez zjazdu, od razu kwoty końcowe pokazu.
class_name ReelWinBoard
extends Control

const K := preload("res://scripts/ui/j4/reel_win_fx_kit.gd")
const ID_BOARD := &"reel_winfx_board"
const TEX_SIZE := Vector2(760, 170)  # tekstura: tabliczka 720×150 + margines na ostrza i cień
const TEX_CAP := 92.0  # szerokość końca (ostrze + nity) w px tekstury
const TEX_MID_Y := 0.44  # środek wnętrza tabliczki (część wysokości tekstury)
const BOARD_H := 96.0
const MIN_W := 300.0
const MAX_W := 760.0
const PAD_X := 66.0  # od treści do krawędzi (z ostrzem)
const GAP_X := 34.0  # między walutami
const IN_S := 0.22
const OUT_S := 0.25
const RM_FADE_S := 0.15
## pokaz przerwany pociągnięciem wajchy (ReelGrid.skippable / skip_play): kwoty od razu końcowe, zanik
const CUT_S := 0.15
const COUNT_S: Array[float] = [0.40, 0.55]
## „Gorąca seria”: doliczenie premii tyle po starcie ostatniej linii (najpóźniej w fazie sumy); dopisek (y, środek)
const HOT_AT_S := 0.85
const HOT_TAG_Y := 112.0
const HOT_FONT := 24
const AMOUNT_FONT := 32
const AMOUNT_SCALE := 1.0
const ORDER: Array[String] = ["blood", "souls", "sand", "survivor"]
const RES_KEY := {"blood": "blood", "souls": "souls", "sand": "sand", "survivor": "survivor"}

## prawy panel (SidePanelJ4) – bębny i środek pola gry
var panel: Control

var _play: ReelPlay
var _t := 0.0
var _cx := 700.0
var _w := MIN_W
var _slots: Array[Dictionary] = []  # {raw, x (lewy brzeg, względem środka), w, final, steps: [{t, v0, v1, strong}]}
var _texts: Array[ReelWinFxText] = []
var _parts: ReelWinFxParts
var _hot_tag: ReelPlaque  # „×3 · +48 KRWI” (Gorąca seria)
var _hot_t := INF  # chwila doliczenia premii
var _fired: Dictionary = {}
var _lang := "en"
var _cut := -1.0  # czas od przerwania pokazu (-1 – pokaz trwa / brak)


func _init() -> void:
	name = "ReelWinBoard"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = ReelGrid.LAYER_SIZE  # prostokąt widoczności
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _ready() -> void:
	_parts = ReelWinFxParts.new()
	add_child(_parts)
	_hot_tag = ReelPlaque.new()
	_hot_tag.border = Pal.ALARM
	_hot_tag.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_hot_tag)
	EventBus.life_started.connect(func(_p: Dictionary) -> void: _end())
	visible = false


func _grid() -> ReelGrid:
	return panel.call(&"reels") as ReelGrid if panel != null and panel.has_method(&"reels") else null


# --- start / koniec ---

func _process(delta: float) -> void:
	var g := _grid()
	var p := g.play() if g != null else null
	if not ReelWinFx.owns(p):
		if _play != null:
			_cut_step(delta)
		return
	if p != _play:
		_begin(p)
	_t = g.play_time()
	_tick()


func _begin(p: ReelPlay) -> void:
	_end()
	while _texts.size() < ORDER.size():  # węzły kwot (SubViewport) dopiero przy pierwszej wygranej
		var w := ReelWinFxText.new()
		w.visible = false
		add_child(w)
		_texts.append(w)
		move_child(_parts, -1)
	_play = p
	_fired.clear()
	_lang = "pl" if TranslationServer.get_locale().begins_with("pl") else "en"
	_parts.salt = int(p.payload.get("spin_n", 0)) + 77
	var pr := panel.get_global_rect().position.x - get_global_rect().position.x
	_cx = roundf(pr * 0.5)
	var plan := ReelShout.plan_for(p.payload)
	_setup_hot(p)
	# kroki nabijania: każdy pokaz dolicza swoją kwotę do waluty; faza sumy – do `total` (Krew, Dusze, piasek)
	var by_raw := {}
	for sh in p.shows:
		var raw := str(sh["res"])
		if not RES_KEY.has(raw):
			continue
		var k := int(sh["k"])
		var strong := k < plan.size() and int(plan[k]["lvl"]) >= 3
		var amt := maxf(1.0, float(sh["amount"])) if raw == "survivor" else float(sh["amount"])
		if not by_raw.has(raw):
			by_raw[raw] = {"raw": raw, "steps": [], "sum": 0.0}
		var d: Dictionary = by_raw[raw]
		var v0 := float(d["sum"])
		d["sum"] = v0 + amt
		(d["steps"] as Array).append({"t": float(sh["t0"]) + 0.10, "v0": v0, "v1": v0 + amt, "strong": strong})
	_slots.clear()
	var content := 0.0
	for raw in ORDER:
		if not by_raw.has(raw):
			continue
		var d: Dictionary = by_raw[raw]
		var fin := float(d["sum"])
		if raw in ["blood", "souls", "sand"] and p.total_of(raw) > 0.0:
			fin = p.total_of(raw)
			if absf(fin - float(d["sum"])) >= 0.5:
				(d["steps"] as Array).append({"t": minf(p.tw0, _hot_t), "v0": float(d["sum"]), "v1": fin, "strong": false})
		var tx := _texts[_slots.size()]
		var col := _scheme(raw)
		tx.colors(Pal.BONE, Pal.BONE_SHADE, col[0], col[1], col[2])
		tx.set_row(_row(raw, fin))
		var w := tx.letters().x * AMOUNT_SCALE
		_slots.append({"raw": raw, "w": w, "final": fin, "steps": d["steps"], "x": 0.0})
		content += w
	content += GAP_X * maxf(0.0, float(_slots.size() - 1))
	_w = clampf(content + PAD_X * 2.0, MIN_W, MAX_W)
	var x := -content * 0.5
	for i in _slots.size():
		_slots[i]["x"] = x
		x += float(_slots[i]["w"]) + GAP_X
		_texts[i].set_burn(K.hash01(i, _parts.salt) * 50.0, 0.0)
	visible = true


## Koniec pokazu: naturalny – od razu; przerwany wajchą przed końcem osi – kwoty skaczą na końcowe i gasną w CUT_S.
func _cut_step(delta: float) -> void:
	if _cut < 0.0:
		if _t >= _play.end_s - CUT_S:
			_end()
			return
		_cut = 0.0
		for i in _slots.size():
			var tx := _texts[i]
			tx.set_row(_row(str(_slots[i]["raw"]), float(_slots[i]["final"])))
			tx.visible = true
			tx.main_scale = AMOUNT_SCALE
			tx.main_off = Vector2.ZERO
			tx.position.x = _cx + float(_slots[i]["x"]) + tx.letters().x * AMOUNT_SCALE * 0.5
			tx.look(0.0, -1.0, 0.45)
	_cut += delta
	if _cut >= CUT_S:
		_end()
		return
	var a := _board_a() * (1.0 - _cut / CUT_S)
	for i in _slots.size():
		_texts[i].alpha = a
	_hot_tag.modulate.a = a
	queue_redraw()


func _end() -> void:
	_play = null
	_cut = -1.0
	visible = false
	_hot_tag.visible = false
	position = Vector2.ZERO
	for w in _texts:
		w.visible = false
	if _parts != null:
		_parts.clear()


# --- oś ---

func _t_in() -> float:
	return float(_play.shows[0]["t0"]) - 0.05


func _board_y() -> float:
	if Settings.reduce_motion:
		return 0.0
	var tin := K.out_cubic(K.seg(_t, _t_in(), _t_in() + IN_S))
	var tout := K.in_cubic(K.seg(_t, _play.end_s - OUT_S, _play.end_s))
	return -(BOARD_H + 10.0) * (1.0 - tin) - (BOARD_H + 10.0) * tout


func _board_a() -> float:
	if not Settings.reduce_motion:
		return 1.0
	return K.seg(_t, _t_in(), _t_in() + RM_FADE_S) * (1.0 - K.seg(_t, _play.end_s - RM_FADE_S, _play.end_s))


func _tick() -> void:
	var rm := Settings.reduce_motion
	var cy := _board_y() + BOARD_H * TEX_MID_Y + 2.0
	var a := _board_a()
	for i in _texts.size():
		var tx := _texts[i]
		if i >= _slots.size():
			tx.visible = false
			continue
		var s := _slots[i]
		var steps: Array = s["steps"]
		if steps.is_empty() or _t < float((steps[0] as Dictionary)["t"]):
			tx.visible = false
			continue
		# bieżący krok nabijania
		var v := 0.0
		var hit := 0.0
		var fin_t := -1.0
		var strong := false
		for st: Dictionary in steps:
			var t0 := float(st["t"])
			if _t < t0:
				break
			var lv := 1 if bool(st["strong"]) else 0
			var cnt := COUNT_S[lv]
			var k := 1.0 if rm else K.out_cubic(K.seg(_t - t0, 0.06, 0.06 + cnt))
			v = lerpf(float(st["v0"]), float(st["v1"]), k)
			fin_t = t0 + 0.06 + cnt
			strong = bool(st["strong"])
			hit = t0
		tx.set_row(_row(str(s["raw"]), v))
		tx.visible = true
		var half := tx.letters().x * AMOUNT_SCALE * 0.5
		tx.position = Vector2(_cx + float(s["x"]) + half, cy)  # lewy brzeg stały – liczba rośnie w prawo
		var ts := _t - hit
		var flick := 0.06 if not rm and _t < fin_t and int(ts * 60.0) % 4 < 2 else 0.0
		var pop := 0.0 if rm else K.punch(ts, 0.0, 0.18, 0.08)  # wpadnięcie kwoty linii
		tx.main_off = Vector2.ZERO
		tx.main_scale = AMOUNT_SCALE * (1.0 + (0.0 if rm else pop + K.punch(_t, fin_t, 0.26 if strong else 0.18,
			0.09) + flick))
		tx.alpha = a * (1.0 if rm else K.seg(_t, float((steps[0] as Dictionary)["t"]),
			float((steps[0] as Dictionary)["t"]) + 0.06))
		tx.look(0.0 if rm else K.punch(_t, fin_t, 1.0, 0.07), -1.0, 0.45)
		if not rm and _t >= fin_t and _once("fin_%d_%.3f" % [i, fin_t]):
			_parts.burst(&"ember", tx.position, 16 if strong else 10, Vector2.UP, PI, Vector2(80, 260),
				Vector2(0.4, 0.9), Vector2(3, 6), Vector2(half * 0.6, 6))
	_hot_tag.visible = _t >= _hot_t
	if _hot_tag.visible:
		_hot_tag.modulate.a = a
		_hot_tag.border = Pal.ALARM if rm or int((_t - _hot_t) / 0.12) % 2 == 0 or _t > _hot_t + 0.6 else Pal.BONE
		_hot_tag.queue_redraw()
		_hot_tag.place(Vector2(_cx, HOT_TAG_Y + _board_y()))
	queue_redraw()


# --- „Gorąca seria” ---

## Mnożnik serii na tym pociągnięciu (1.0 – bez premii).
static func hot_mult(p: ReelPlay) -> float:
	var h: Dictionary = p.payload.get("hot_streak", {})
	return 1.0 if (h.get("extra", {}) as Dictionary).is_empty() else float(h.get("mult", 1.0))


func _setup_hot(p: ReelPlay) -> void:
	_hot_t = INF
	if hot_mult(p) <= 1.0:
		return
	var h: Dictionary = p.payload["hot_streak"]
	_hot_t = minf(p.tw0, float(p.shows[-1]["t0"]) + HOT_AT_S)
	var parts := PackedStringArray()
	var ex: Dictionary = h["extra"]
	if int(ex.get("blood", 0)) > 0:
		parts.append(tr("HUD_REEL_WIN_BLOOD_FMT").format({"n": UiBits.short_num(int(ex["blood"]))}))
	if int(ex.get("souls", 0)) > 0:
		var n := int(ex["souls"])
		parts.append(tr(TextFmt.plural_key("HUD_REEL_WIN_SOULS", n, true)).format({"n": UiBits.short_num(n)}))
	_hot_tag.set_lines([[tr("UI_HOT_PAY_FMT").format({"mult": ReelHotView.mult_text(float(h["mult"])),
		"extra": " · ".join(parts)}), HOT_FONT, Pal.BONE]])


# --- teksty ---

## Kwota jednego zasobu jako wiersz (glify + podpis / ikona; zapas – krój). Kwoty przez UiBits.short_num /
## Hourglass.format_seconds.
func _row(raw: String, v: float) -> Array:
	var res := str(RES_KEY.get(raw, "blood"))
	var num := ""
	match raw:
		"sand":
			num = "+" + Hourglass.format_seconds(roundi(v))
		"survivor":
			num = "+%d" % roundi(v)
		_:
			num = "+" + UiBits.short_num(roundi(v))
	var unit := StringName("reel_winfx_unit_%s_%s" % [res, _lang])
	if res == "sand":
		unit = &"reel_winfx_icon_sand"
	if ReelWinFxText.glyphs_ok("s", num) and UiAssets.has_file(unit):
		return [{"glyph": "s", "text": num}, {"tex": UiAssets.texture(unit)}]
	var u := tr("HUD_REEL_FX_UNIT_%s" % res.to_upper())
	return [{"font": AMOUNT_FONT, "text": num + ("" if u.is_empty() or res == "sand" else " " + u)}]


## Barwy zasobu (tokeny): [dół wypełnienia, poświata, obrys przy rozżarzeniu]. Dusze i Ocaleni – zieleń łaski.
static func _scheme(raw: String) -> Array:
	match raw:
		"souls", "survivor":
			return [Pal.GRACE, Pal.GRACE_DARK, Pal.GRACE]
		"sand":
			return [Pal.FLESH, Pal.FLESH_DARK, Pal.BONE_SHADE]
	return [Pal.BLOOD, Pal.BLOOD, Pal.ALARM]


func _once(key: String) -> bool:
	if _fired.has(key):
		return false
	_fired[key] = true
	return true


# --- rysowanie (tabliczka dopasowana do kwoty) ---

func _draw() -> void:
	if _play == null:
		return
	var a := _board_a() * (1.0 - clampf(_cut / CUT_S, 0.0, 1.0) if _cut >= 0.0 else 1.0)
	var top := _board_y()
	if not UiAssets.has_file(ID_BOARD):
		K.draw_plaque(self, Vector2(_cx, top + BOARD_H * 0.5 - 4.0), _w - 40.0, BOARD_H - 16.0, 16.0, 1.0, a)
		return
	var tex := UiAssets.texture(ID_BOARD)
	var sc := BOARD_H / TEX_SIZE.y
	var cap := TEX_CAP * sc
	var x0 := _cx - _w * 0.5
	var mod := Color(1, 1, 1, a)
	var mid_w := maxf(0.0, _w - cap * 2.0)
	draw_texture_rect_region(tex, Rect2(x0, top, cap, BOARD_H), Rect2(0, 0, TEX_CAP, TEX_SIZE.y), mod)
	draw_texture_rect_region(tex, Rect2(x0 + cap, top, mid_w, BOARD_H),
		Rect2(TEX_CAP, 0, TEX_SIZE.x - TEX_CAP * 2.0, TEX_SIZE.y), mod)
	draw_texture_rect_region(tex, Rect2(x0 + cap + mid_w, top, cap, BOARD_H),
		Rect2(TEX_SIZE.x - TEX_CAP, 0, TEX_CAP, TEX_SIZE.y), mod)
