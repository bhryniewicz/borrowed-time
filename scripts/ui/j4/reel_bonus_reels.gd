# ReelBonusReels – 3 wysokie bębny maszyny bonusowej (życzenie autora 17.12.2026: „złączyć kamienie” – trzy wnęki
# kolumny ramy `side_panel_bonus_top` to jeden bęben, art/v3/gen_reel_bonus_assets.py) z symbolami nagród, spin
# i pokaz nagród. Oś czasu – ReelBonusTime (payload `reels_bonus_spun`: grid = 3 id, nagroda na bęben, triple,
# jackpot); UI nic nie liczy – kwoty, mnożniki, id schematów są z payloadu.
# * Spoczynek: tło okna bębna + pętla `idle_<sym>` w środku (dopóki się nie wczyta – statyczne `reel_sym_<sym>`),
#   nad i pod nim przygaszone kawałki sąsiednich symboli (podziałka PITCH).
# * Spin: cięższe bębny (VREF symboli/s, długie cofnięcie i hamowanie), start razem, zatrzymania L→P 1,2 / 1,7 /
#   2,4 s z dobiciem, zgrane z dźwiękiem `reel_bonus_spin`; napięcie – dwa pierwsze takie same: trzeci zwalnia
#   i staje w TENSE_STOP_S (ramka trzeciego bębna i pasujących pulsuje). Rozmycie ruchu i przyciemnienie brzegów.
# * Pokaz: bębny po kolei (co 1,0 s; taśmy `win_<sym>` 2,0 s nachodzą) w powiększeniu WIN_K; trójka – jeden pokaz
#   całej maszyny (bębny co 2 tiki, przy jackpocie wariant `_big` + promienie, rama całej maszyny, iskry, mocniejszy
#   wstrząs), tabliczka nagrody na łańcuchach pod nadprożem (ReelBonusPlaque, taśmy reels_plaque): bęben – kwota
#   glifami + ikona zasobu (kolejne bębny liczą na tej samej płycie); trójka/jackpot – tytuł z taśmy, mnożnik i kwota;
#   schemat – „NOWY SCHEMAT” + nazwa Maszyny; nagrody lecą do liczników (Krew, Dusze, timer) i licznik dolicza
#   w chwili przylotu (hold/release). Tabliczka zrywa się, gdy na środku wchodzi ogłoszenie wygranej
#   (ReelBonusPrize); po nim tabliczka sumy „OSTATECZNA PRÓBA”.
# Warstwy: komórki (maska ściętych rogów) → `_rays` (×2 NEAREST) → `_over` → `_over` ×2 NEAREST → ramki UI → HUD
# (plakietki, żetony, iskry – ten ostatni dodaje ReelBonus na wierzch panelu).
# „Ogranicz ruch”: wynik od razu, bez taśm i lotów – symbole statyczne, plakietka sumy.
class_name ReelBonusReels
extends Control

signal play_finished

const COLS := 3
const PITCH := 150.0  # px między symbolami na taśmie bębna (sąsiednie widać nad i pod środkowym)
const WIN_K := 1.3  # powiększenie taśm wygranej na bębnie
const WIN_ZOOM_S := 0.16
const NEIGH_DIM := 0.5  # przygaszenie sąsiednich symboli w spoczynku
const TENSE_BLINK_S := 0.10
const WIN_INSET := 5.0
const CHAMFER := 7.0
const SEAM_HI := 2.0
const SHUTTER := 0.72
const BLUR_FPS := 60.0
const BLUR_MAX := 8
const BANDS := [[0.84, 0.56], [0.91, 0.70], [0.96, 0.82], [1.0, 0.91]]
const BAND_H := 3.6
const SPIN_DIM := 0.16
const DIM_OTHER := 0.55
const LAYER := Vector2(1920, 1080)
const FRAME_TOP := &"side_panel_bonus_top"
const IDLE_ID := &"reel_bonus_idle_big_blood"  # wpis z ścieżką SpriteFrames pętli spoczynku (wspólna dla symboli)
const SPARKS := 90
const BOARD_LEAD_S := 7.0 / 30.0  # nowa tabliczka wchodzi od kl. 7 wyjścia poprzedniej
const BOARD_OUT_S := 0.8  # plate_*_out (24 kl. @30)

var frames: ReelBonusFrames
var sfx: ReelSfx
var res_row: ResourceRowJ4
var niche: HourglassNiche
## ogłoszenie wygranej na środku pola gry (ReelBonus; czas podajemy z osi spinu)
var prize: ReelBonusPrize
## HUD na wierzchu panelu (plakietki, żetony, iskry) – dodaje ReelBonus
var hud: Control

var _rects: Array[Rect2] = []
var _tiles: Array[AtlasTexture] = []
var _cells: Array[Control] = []
var _tapes: Array[Control] = []
var _symbols: Array[String] = []
var _tex: Dictionary = {}
var _accent: Dictionary = {}
var _fixed: Array[Dictionary] = [{}, {}, {}]
var _mot: Array = [null, null, null]  # Vector4/Dictionary ruchu kolumny
var _play: ReelBonusTime
var _t := 0.0
var _idle_t := 0.0
var _spin_n := 0
var _shown: Dictionary = {}  # k pokazu → dźwięk zagrany
var _tokens: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []
var _names: Dictionary = {}  # id schematu → nazwa
var _board: ReelBonusPlaque
var _fx_lin: Control
var _ray_l: Control
var _over_l: Control
var _near_l: Control
var _ui: Control
var _hud_fx: Control
var _shake := Vector2.ZERO


func _init() -> void:
	name = "BonusReels"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var frame := UiAssets.texture(FRAME_TOP)
	for i in COLS:
		var r := SidePanelSlots.rect("reel_%d" % i).merge(SidePanelSlots.rect("reel_%d" % (i + 2 * COLS)))
		r = r.grow(-WIN_INSET)
		r = Rect2(r.position.round(), r.size.round())
		_rects.append(r)
		var c := Control.new()
		c.name = "Cell%d" % i
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.position = r.position
		c.size = r.size
		c.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
		c.draw.connect(_draw_mask.bind(c))
		add_child(c)
		_cells.append(c)
		var tape := Control.new()
		tape.name = "Tape"
		tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tape.size = r.size
		tape.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		tape.draw.connect(_draw_tape.bind(i))
		c.add_child(tape)
		_tapes.append(tape)
		var at := AtlasTexture.new()
		at.atlas = frame
		at.region = r
		_tiles.append(at)
	_fx_lin = _layer("ShowBody", _draw_body, CanvasItem.TEXTURE_FILTER_LINEAR, self)
	_ray_l = _layer("ShowRays", _draw_strips.bind("rays"), CanvasItem.TEXTURE_FILTER_NEAREST, self)
	_over_l = _layer("ShowOver", _draw_strips.bind("over"), CanvasItem.TEXTURE_FILTER_LINEAR, self)
	_near_l = _layer("ShowNear", _draw_strips.bind("near"), CanvasItem.TEXTURE_FILTER_NEAREST, self)
	_ui = _layer("Frames", _draw_frames, CanvasItem.TEXTURE_FILTER_NEAREST, self)


## HUD (plakietki, żetony) – w węźle `parent` nad całym panelem.
func make_hud(parent: Control) -> void:
	hud = Control.new()
	hud.name = "BonusHud"
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.size = LAYER
	parent.add_child(hud)
	_hud_fx = _layer("Fx", _draw_hud_fx, CanvasItem.TEXTURE_FILTER_LINEAR, hud)
	_board = ReelBonusPlaque.new()
	hud.add_child(_board)


func _layer(n: String, f: Callable, filt: CanvasItem.TextureFilter, parent: Control) -> Control:
	var l := Control.new()
	l.name = n
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size = LAYER
	l.texture_filter = filt
	l.draw.connect(f)
	parent.add_child(l)
	return l


## Siatka spoczynku: ostatni wynik bonusu albo deterministyczny układ symboli nagród.
func reset(rs: Dictionary) -> void:
	_symbols.clear()
	for s: Variant in rs.get("bonus_symbols", []):
		_symbols.append(str(s))
	for s in _symbols:
		_load_sym(s)
	var g := _row((rs.get("last_bonus", {}) as Dictionary).get("grid", []))
	if g.size() != COLS:
		g = []
		for c in COLS:
			g.append(_symbols[(2 * c + 1) % _symbols.size()] if not _symbols.is_empty() else "")
	for s: Variant in g:
		_load_sym(str(s))
	_set_rest(g)
	_play = null
	_clear_hud()
	_redraw()


## 3 bębny; stary zapis (siatka 3×3) – środkowy rząd. Od 24.12.2026 logika losuje jedną nagrodę (grid = 1 id): do
## czasu wielkiego bębna wszystkie trzy pokazują ją samą.
static func _row(g: Array) -> Array:
	if g.size() == 1:
		return [g[0], g[0], g[0]]
	return g.slice(COLS, 2 * COLS) if g.size() == COLS * 3 else g


func _set_rest(g: Array) -> void:
	for c in COLS:
		_mot[c] = null
		_fixed[c] = {0: str(g[c])}


func _load_sym(id: String) -> void:
	if id == "" or _tex.has(id):
		return
	var aid := StringName("reel_sym_%s" % id)
	_tex[id] = UiAssets.texture(aid) if UiAssets.has(aid) else UiAssets.missing(aid, Vector2i(64, 64))
	_accent[id] = UiAssets.token_color(aid)


func accent(sym: String) -> Color:
	return _accent.get(sym, Pal.BONE)


## Id taśm potrzebnych do pokazu payloadu (wczytanie w tle od chwili wyniku).
static func strip_ids(p: Dictionary) -> Array:
	var out: Array = [IDLE_ID]
	var jsym := str(DB.balance.get_value("reels.bonus.jackpot_sym", ""))
	for pr: Variant in p.get("prizes", []):
		var d := pr as Dictionary
		var sym := str(d.get("sym", ""))
		var big := bool(p.get("jackpot", false)) or (bool(p.get("triple", false)) and sym == jsym)
		var id := StringName("reel_bonus_win_%s%s" % [sym, "_big" if big else ""])
		if UiAssets.has(id) and not out.has(id):
			out.append(id)
	return out


## Spin (zdarzenie reels_bonus_spun).
func start(p: Dictionary) -> void:
	var g := _row(p.get("grid", []))
	if g.size() != COLS:
		return
	for s: Variant in g:
		_load_sym(str(s))
	_spin_n = int(p.get("spin_n", 0))
	_play = ReelBonusTime.spin(p)
	_t = 0.0
	_shown.clear()
	_clear_hud()
	_names = _schematic_names(p)
	if prize != null:
		prize.prepare(_play.prize, _names)
	_plan_board()
	if Settings.reduce_motion:
		_set_rest(g)
	else:
		for c in COLS:
			var m := _motion(c)
			_mot[c] = m
			_fixed[c] = {0: str(_fixed[c].get(0, "")), -int(m["n"]): str(g[c])}
		var tot: Dictionary = p.get("total", {})
		res_row.hold(&"blood", int(tot.get("blood", 0)))
		res_row.hold(&"souls", int(tot.get("souls", 0)))
		niche.hold_ticks(DB.balance.s_to_ticks(float(tot.get("sand", 0.0))))
	_redraw()


func busy() -> bool:
	return _play != null


func _clear_hud() -> void:
	_tokens.clear()
	_sparks.clear()
	if _board != null:
		_board.clear()


## Nazwy odblokowanych schematów (z pól snapshotu – tekst gry: nazwa Maszyny).
func _schematic_names(p: Dictionary) -> Dictionary:
	var want: Array = (p.get("total", {}) as Dictionary).get("schematics", [])
	var out := {}
	if want.is_empty() or not Run.is_alive:
		return out
	var nodes: Array = (Run.snapshot().get("schematics", {}) as Dictionary).get("nodes", [])
	for n: Variant in nodes:
		var d := n as Dictionary
		if want.has(str(d.get("id", ""))):
			out[str(d["id"])] = tr(str(d.get("name_key", "")))
	return out


# --- ruch kolumny (analitycznie: cofnięcie, rozpęd, pełna prędkość, hamowanie, przeskok) ---

func _motion(c: int) -> Dictionary:
	var t0 := 0.0  # bębny ruszają razem
	var t1: float = _play.stops[c]
	var tense := _play.tension and c == COLS - 1
	var dec := ReelBonusTime.TENSE_DEC if tense else ReelBonusTime.T_DEC
	var v_end := ReelBonusTime.TENSE_V_END if tense else ReelBonusTime.V_END
	var d := t1 - t0 - ReelBonusTime.T_ANT
	var eff := d - ReelBonusTime.T_ACC * 0.5 - dec * 0.5
	var n := maxi(2, roundi(ReelBonusTime.VREF * eff))
	var v := (float(n) + ReelBonusTime.OVERSHOOT - v_end * dec * 0.5) / eff
	return {"t0": t0, "t1": t1, "d": d, "n": n, "v": v, "dec": dec, "v_end": v_end}


func _offset(m: Dictionary, t: float) -> float:
	var t0 := float(m["t0"])
	var t1 := float(m["t1"])
	var n := float(m["n"])
	if t <= t0:
		return 0.0
	if t < t0 + ReelBonusTime.T_ANT:
		return -ReelBonusTime.ANT_ROWS * sin(PI * (t - t0) / ReelBonusTime.T_ANT)
	if t >= t1:
		var x := (t - t1) / ReelBonusTime.T_SETTLE
		if x >= 1.0:
			return n
		return n + ReelBonusTime.OVERSHOOT * exp(-4.2 * x) * cos(1.5 * PI * x) * (1.0 - x)
	var s := t - t0 - ReelBonusTime.T_ANT
	var v := float(m["v"])
	var d := float(m["d"])
	var ta := ReelBonusTime.T_ACC
	var td := float(m["dec"])
	if s < ta:
		return v * s * s / (2.0 * ta)
	var o := v * ta * 0.5
	if s < d - td:
		return o + v * (s - ta)
	o += v * (d - td - ta)
	var u := s - (d - td)
	return o + v * u - (v - float(m["v_end"])) * u * u / (2.0 * td)


func _speed(m: Dictionary, t: float) -> float:
	var t0 := float(m["t0"]) + ReelBonusTime.T_ANT
	if t <= t0 or t >= float(m["t1"]):
		return 0.0
	var s := t - t0
	var v := float(m["v"])
	var d := float(m["d"])
	var td := float(m["dec"])
	if s < ReelBonusTime.T_ACC:
		return v * s / ReelBonusTime.T_ACC
	if s < d - td:
		return v
	return lerpf(v, float(m["v_end"]), (s - (d - td)) / td)


func _moving(c: int) -> bool:
	return _play != null and _mot[c] != null and _t < float(_mot[c]["t1"]) + ReelBonusTime.T_SETTLE


# --- czas ---

func advance(delta: float) -> void:
	_idle_t += delta
	if _play == null:
		if not Settings.reduce_motion and frames.ready(IDLE_ID):
			for t in _tapes:
				t.queue_redraw()
		return
	var t_prev := _t
	_t += delta
	if _play.tension and sfx != null and not Settings.reduce_motion:  # napięcie: dźwięk cichnie i wraca na stop
		if t_prev < ReelBonusTime.TENSE_HUSH_S and _t >= ReelBonusTime.TENSE_HUSH_S:
			sfx.stop("reel_bonus_spin")
		var at := float(_play.stops[COLS - 1]) - (ReelBonusTime.STOPS_S[COLS - 1] - ReelBonusTime.TENSE_SND_FROM)
		if t_prev < at and _t >= at:
			sfx.play("reel_bonus_spin", ReelBonusTime.TENSE_SND_FROM)
	var stop_t: float = _play.stops[COLS - 1] + ReelBonusTime.T_SETTLE
	if _t >= stop_t and _mot[0] != null:
		_set_rest(_row(_play.grid))
	for sh in _play.shows:
		var k := int(sh["k"])
		if _t >= float(sh["t0"]) and not _shown.has(k):
			_shown[k] = true
			_on_show(sh)
	if prize != null and _play.prize_t0 >= 0.0:
		if prize.take_skip():
			_t = maxf(_t, _play.prize_t0 + prize.skip_to())
		prize.update(_t - _play.prize_t0)
	_fly()
	if _t >= _play.end_s:
		_play = null
		if prize != null:
			prize.stop()
		res_row.clear_held()
		niche.clear_held()
		_clear_hud()
		_redraw()
		play_finished.emit()
		return
	_texts()
	_redraw()


func _on_show(sh: Dictionary) -> void:
	var sym := str(sh["sym"])
	var snd := "reel_bonus_win_%s" % sym
	if sfx != null:
		sfx.play(snd)
	if Settings.reduce_motion:
		return
	var hit := _hit_s(sh)
	var cells: Array = sh["cells"]
	# żetony do liczników
	var res := str(sh["res"])
	if res in ["blood", "souls", "sand"]:
		var whole := DB.balance.s_to_ticks(float(sh["amount"])) if res == "sand" else int(sh["amount"])
		var n := clampi(whole if res != "sand" else 6, 1, 10)
		for j in n:
			var share := whole / n + (1 if j < whole % n else 0)
			var from := _rects[int(cells[j % cells.size()])].get_center()
			var side := -1.0 if j % 2 else 1.0
			_tokens.append({"res": res, "share": share, "from": from, "ta": float(sh["t0"]) + hit + 0.25 + 0.06 * j,
				"ctrl": from + Vector2(side * (20.0 + 30.0 * _h(j, k_of(sh))), -40.0 - 40.0 * _h(j, 7)), "done": false,
				"sym": sym})
	if int(sh["line"]) >= 0 or sym == str(DB.balance.get_value("reels.bonus.jackpot_sym", "")):
		var c := Vector2.ZERO
		for i: int in cells:
			c += _rects[i].get_center()
		c /= float(cells.size())
		var cnt := SPARKS if int(sh["line"]) >= 0 else SPARKS / 3
		if int(sh["line"]) >= 0 and not _play.is_jackpot_line(sh):
			cnt = SPARKS / 2
		for i in cnt:
			var ang := -PI * 0.5 + (_h(i, 3) - 0.5) * TAU
			var sp := 120.0 + 300.0 * _h(i, 4)
			_sparks.append({"t": float(sh["t0"]) + hit + 0.04 * _h(i, 5), "p": c, "life": 0.6 + 0.7 * _h(i, 6),
				"v": Vector2(cos(ang), sin(ang)) * sp + Vector2(0, -80), "sz": 2.0 + floorf(_h(i, 8) * 3.0),
				"col": Pal.BONE if i % 3 == 0 else accent(sym)})


static func k_of(sh: Dictionary) -> int:
	return int(sh["k"]) + 11


## Chwila uderzenia taśmy pokazu (hit_frame) od jego startu.
func _hit_s(sh: Dictionary) -> float:
	var e := UiAssets.entry(_body_id(sh))
	var hf: Variant = e.get("hit_frame", null)
	var du: Array = e.get("durations", [])
	if hf == null or du.is_empty():
		return 0.3
	var ticks := 0.0
	for i in mini(int(hf), du.size()):
		ticks += float(du[i])
	return ticks / maxf(1.0, float(e.get("fps", 30)))


func _body_id(sh: Dictionary) -> StringName:
	var big := _play != null and _play.is_jackpot_line(sh)
	return StringName("reel_bonus_win_%s%s" % [sh["sym"], "_big" if big else ""])


func _fly() -> void:
	for tk in _tokens:
		if not bool(tk["done"]) and _t >= float(tk["ta"]):
			tk["done"] = true
			if str(tk["res"]) == "sand":
				niche.release_ticks(int(tk["share"]))
			else:
				res_row.release(StringName(str(tk["res"])), int(tk["share"]))


func shake() -> Vector2:
	if _play == null or Settings.reduce_motion or not Settings.screen_shake:
		return Vector2.ZERO
	var d := Vector2.ZERO
	for c in COLS:  # dobicie bębnów
		var a: float = _t - float(_play.stops[c])
		if a >= 0.0 and a < 0.16:
			d.y += roundf((3.0 if c < 2 else 5.0) * (1.0 - a / 0.16) * (1.0 if int(a * 60.0) % 2 == 0 else -0.6))
	d += _board.shake()
	for sh in _play.shows:
		var a2 := _t - float(sh["t0"]) - _hit_s(sh)
		var big := _play.is_jackpot_line(sh)
		var tri := int(sh["line"]) >= 0
		var dur := 0.35 if tri else 0.18
		if a2 >= 0.0 and a2 < dur:
			var amp := (8.0 if big else (5.0 if tri else 3.0)) * pow(1.0 - a2 / dur, 2.0)
			var ang := _h(int(a2 * 60.0), int(sh["k"])) * TAU
			d += (Vector2(cos(ang), sin(ang)) * amp).round()
	return d


static func _h(a: int, b: int) -> float:
	var h := (a * 73856093) ^ (b * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return float(posmod(h, 10007)) / 10007.0


# --- tabliczka nagrody (ReelBonusPlaque) ---

## Karty tabliczki z osi pokazu: bęben/trójka od uderzenia taśmy, zerwanie przy ogłoszeniu na środku, suma po nim.
func _plan_board() -> void:
	var rm := Settings.reduce_motion
	for sh in _play.shows:
		_board.push(_kind_of(sh), float(sh["t0"]) + _hit_s(sh), _title_of(sh), _line_of(sh), rm)
	if not _play.shows.is_empty():
		_board.close_at(_play.prize_t0 if _play.prize_t0 >= 0.0 else _play.t_sum - BOARD_LEAD_S)
	var tot: Dictionary = _play.payload.get("total", {})
	var line := _total_line(tot)
	if line.is_empty():
		return
	var title := {"text": tr("HUD_REEL_BONUS_SUM")}
	if _board.items_w(line) > _board.rect_w("wide", "line"):  # za długi wiersz – połowa w miejscu tytułu
		var half := _total_line(tot, true)
		title = {"items": half}
		line = line.slice(half.size())
	_board.push("wide", _play.t_sum, title, line, rm)
	if not rm:
		_board.close_at(_play.end_s - BOARD_OUT_S)


func _kind_of(sh: Dictionary) -> String:
	if _play.is_jackpot_line(sh):
		return "jackpot"
	if int(sh["line"]) >= 0:
		return "triple"
	return "wide" if str(sh["res"]) == "schematic" else "narrow"


func _title_of(sh: Dictionary) -> Dictionary:
	if _play.is_jackpot_line(sh):
		return {"anim": &"title_jackpot"}
	if int(sh["line"]) >= 0:
		return {"anim": &"title_triple"}
	if str(sh["res"]) == "schematic":
		return {"text": tr("HUD_REEL_BONUS_SCHEMATIC")}
	return {}


func _line_of(sh: Dictionary) -> Array:
	var out: Array = []
	if int(sh["line"]) >= 0:
		var m := _num(float(sh["mult"]))
		out.append({"label": tr("HUD_REEL_PRIZE_MULT_FMT").format({"n": m})} if m.contains(".") else {"glyphs": "×" + m})
	var res := str(sh["res"])
	if res == "schematic":
		out.append({"icon": "schematic"})
		var names: Array = []
		for id: Variant in sh["ids"]:
			names.append(str(_names.get(str(id), str(id))))
		out.append({"label": ", ".join(names)})
	elif res in ["blood", "souls", "sand"]:
		out.append({"num": roundi(float(sh["amount"])), "time": res == "sand"})
		out.append({"icon": res})
	return out


## Wiersz sumy: kwoty + ikony zasobów, schematy ikoną (nazwa tylko, gdy nie ma kwot). first_half – pierwsza połowa.
func _total_line(tot: Dictionary, first_half := false) -> Array:
	var groups: Array = []
	for res: String in ["blood", "souls", "sand"]:
		if float(tot.get(res, 0)) > 0.0:
			groups.append([{"num": roundi(float(tot[res])), "time": res == "sand"}, {"icon": res}])
	var sch: Array = tot.get("schematics", [])
	for id: Variant in sch:
		var g: Array = [{"icon": "schematic"}]
		if groups.is_empty() and sch.size() == 1:
			g.append({"label": str(_names.get(str(id), str(id)))})
		groups.append(g)
	if first_half:
		groups = groups.slice(0, (groups.size() + 1) / 2)
	var out: Array = []
	for g: Array in groups:
		out.append_array(g)
	return out


static func _num(x: float) -> String:
	return str(int(x)) if is_equal_approx(x, roundf(x)) else "%.1f" % x


func _texts() -> void:
	_board.update(_t)


static func _ease_out_back(x: float, s := 2.2) -> float:
	return 1.0 + (s + 1.0) * pow(x - 1.0, 3.0) + s * pow(x - 1.0, 2.0)


# --- rysowanie ---

func _redraw() -> void:
	for t in _tapes:
		t.queue_redraw()
	for l: Control in [_fx_lin, _ray_l, _over_l, _near_l, _ui]:
		l.queue_redraw()
	if _hud_fx != null:
		_hud_fx.queue_redraw()


func _draw_mask(c: Control) -> void:
	var w := c.size.x
	var h := c.size.y
	var k := CHAMFER
	c.draw_colored_polygon(PackedVector2Array([Vector2(k, 0), Vector2(w - k, 0), Vector2(w, k), Vector2(w, h - k),
		Vector2(w - k, h), Vector2(k, h), Vector2(0, h - k), Vector2(0, k)]), Pal.INK)


func _sym(c: int, k: int) -> String:
	var f: Dictionary = _fixed[c]
	if f.has(k):
		return str(f[k])
	if _symbols.is_empty():
		return ""
	return _symbols[posmod(k * 7 + c * 5 + _spin_n * 3, _symbols.size())]


## Symbol w środku bębna.
func _cell_sym(i: int) -> String:
	return _sym(i, -(int(_mot[i]["n"]) if _mot[i] != null else 0))


## Pokaz aktywny na bębnie? (jego symbol rysuje taśma pokazu)
func _active_show(i: int) -> Dictionary:
	if _play == null or Settings.reduce_motion:
		return {}
	for sh in _play.shows:
		var j := (sh["cells"] as Array).find(i)
		var stag := ReelBonusTime.LINE_CELL_STAGGER_S * j if int(sh["line"]) >= 0 else 0.0
		if j >= 0 and _t >= float(sh["t0"]) + stag and _t < float(sh["strip_end"]) and frames.ready(_body_id(sh)):
			return sh
	return {}


func _draw_tape(i: int) -> void:
	var tape := _tapes[i]
	tape.draw_texture(_tiles[i], Vector2.ZERO)
	var m: Variant = _mot[i]
	var moving := _moving(i)
	var v := absf(_speed(m, _t)) if moving else 0.0
	var speed := minf(1.0, v / ReelBonusTime.VREF)
	if not moving:
		_draw_rest(tape, i)
	else:
		var u := _offset(m, _t)
		var blur := v * PITCH / BLUR_FPS * SHUTTER
		var n := clampi(ceili(blur / 2.0), 1, BLUR_MAX)
		for j in n:
			var dy := blur * ((float(j) + 0.5) / float(n) - 0.5) if n > 1 else 0.0
			_draw_items(tape, i, u, dy, 1.0 / float(j + 1))
	var bands := BANDS.size() * 2
	for b in bands:  # przyciemnienie brzegów bębna (krzywizna) – mocniejsze w ruchu
		var k := float(b) / float(bands)
		var f := lerpf(lerpf(0.55, 0.30, speed), 1.0, k)
		if f >= 1.0:
			continue
		var col := Color(Pal.VOID_DEEP, 1.0 - f)
		tape.draw_rect(Rect2(0, b * BAND_H * 2.0, tape.size.x, BAND_H * 2.0), col)
		tape.draw_rect(Rect2(0, tape.size.y - (b + 1) * BAND_H * 2.0, tape.size.x, BAND_H * 2.0), col)
	if speed > 0.0:
		tape.draw_rect(Rect2(Vector2.ZERO, tape.size), Color(Pal.VOID_DEEP, SPIN_DIM * speed))
	if moving or m == null or _play == null:
		return
	var d := _t - float(m["t1"])
	if d >= 0.0 and d < 0.14:  # błysk bębna przy zatrzymaniu
		tape.draw_rect(Rect2(Vector2.ZERO, tape.size), Color(Pal.BONE, 0.10 * (1.0 - d / 0.14)))


## Symbole taśmy w ruchu: symbol k w y = środek + (k + u)·PITCH, między nimi szew taśmy.
func _draw_items(tape: Control, c: int, u: float, dy: float, alpha: float) -> void:
	var mid := tape.size * 0.5
	var reach := ceili(mid.y / PITCH) + 1
	var k0 := floori(-u) - reach
	for k in range(k0, k0 + 2 * reach + 2):
		var y := mid.y + (float(k) + u) * PITCH + dy
		if y < -PITCH or y > tape.size.y + PITCH:
			continue
		var seam := roundf(y - PITCH * 0.5)
		tape.draw_rect(Rect2(4, seam - SEAM_HI, tape.size.x - 8, SEAM_HI), Color(Pal.SCAB_DARK, alpha))
		tape.draw_rect(Rect2(4, seam, tape.size.x - 8, 1), Color(Pal.VOID_DEEP, alpha))
		var id := _sym(c, k)
		if _tex.has(id):
			var tex := _tex[id] as Texture2D
			tape.draw_texture(tex, (Vector2(mid.x, y) - tex.get_size() * 0.5).round(), Color(Color.WHITE, alpha))


func _draw_rest(tape: Control, i: int) -> void:
	var mid := (_rects[i].size * 0.5).round()
	var dim := _dim_of(i)
	# sąsiednie symbole taśmy – kawałki nad i pod środkowym
	var k0 := -(int(_mot[i]["n"]) if _mot[i] != null else 0)
	for dk: int in [-1, 1]:
		var nid := _sym(i, k0 + dk)
		var yy := mid.y + float(dk) * PITCH
		var seam := roundf(mid.y + float(dk) * PITCH * 0.5)
		tape.draw_rect(Rect2(4, seam - SEAM_HI, tape.size.x - 8, SEAM_HI), Pal.SCAB_DARK)
		tape.draw_rect(Rect2(4, seam, tape.size.x - 8, 1), Pal.VOID_DEEP)
		if _tex.has(nid):
			var nt := _tex[nid] as Texture2D
			tape.draw_texture(nt, (Vector2(mid.x, yy) - nt.get_size() * 0.5).round(), Color.WHITE.darkened(NEIGH_DIM))
	var id := _cell_sym(i)
	if not _tex.has(id):
		return
	if dim > 0.0:
		tape.draw_rect(Rect2(Vector2.ZERO, tape.size), Color(Pal.VOID_DEEP, dim))
	if not _active_show(i).is_empty():
		return
	var mod := Color.WHITE
	if dim > 0.0:
		mod = Color.WHITE.darkened(dim * 0.8)
	var idle_id := StringName("reel_bonus_idle_%s" % id)
	if _play == null and not Settings.reduce_motion and frames.ready(IDLE_ID) and UiAssets.has(idle_id):
		var e := frames.ends(idle_id)
		if not e.is_empty():
			var period := e[e.size() - 1]
			var ph := fposmod(float(i) * 0.618034 + float(i * i) * 0.137, 1.0) * period
			ReelBonusFrames.draw(tape, idle_id, frames.frame(idle_id, _idle_t + ph, true), mid)
			return
	var tex := _tex[id] as Texture2D
	tape.draw_texture_rect(tex, Rect2((mid - tex.get_size() * 0.5).round(), tex.get_size()), false, mod)


## Przygaszenie pola w czasie pokazu (pola spoza bieżącego pokazu).
func _dim_of(i: int) -> float:
	if _play == null or _play.shows.is_empty() or Settings.reduce_motion:
		return 0.0
	var t0 := float(_play.shows[0]["t0"])
	if _t < t0 or _t >= _play.t_sum:
		return 0.0
	for sh in _play.shows:
		if (sh["cells"] as Array).has(i) and _t >= float(sh["t0"]) and _t < float(sh["strip_end"]):
			return 0.0
	var e := minf(1.0, (_t - t0) / 0.12)
	return DIM_OTHER * ceilf(e * 4.0) / 4.0


## Taśmy pokazu na poziomie pól (body).
func _draw_body() -> void:
	if _play == null or Settings.reduce_motion:
		return
	for sh in _play.shows:
		_strip_cells(_fx_lin, sh, _body_id(sh))


func _draw_strips(kind: String) -> void:
	if _play == null or Settings.reduce_motion:
		return
	var l: Control = {"rays": _ray_l, "over": _over_l, "near": _near_l}[kind]
	for sh in _play.shows:
		var base := String(_body_id(sh))
		var over := StringName(base + "_over")
		var over_near := str(UiAssets.entry(over).get("filter", "")) == "nearest"
		var ids: Array[StringName] = []
		match kind:
			"rays":
				ids.append(StringName(base + "_rays"))
			"over":
				if not over_near:
					ids.append(over)
			"near":
				if over_near:
					ids.append(over)  # `_over` ×2 NEAREST (blizna)
		for id in ids:
			if UiAssets.has(id):
				_strip_cells(l, sh, id)


## Taśma pokazu na bębnach pokazu – w powiększeniu WIN_K (wjazd z 1,0 w WIN_ZOOM_S).
func _strip_cells(ci: CanvasItem, sh: Dictionary, id: StringName) -> void:
	var cells: Array = sh["cells"]
	var stag := ReelBonusTime.LINE_CELL_STAGGER_S if int(sh["line"]) >= 0 else 0.0
	for j in cells.size():
		var ts := _t - float(sh["t0"]) - stag * j
		if ts < 0.0:
			continue
		var tex := frames.frame(id, ts, false, true)
		if tex != null:
			var k := lerpf(1.0, WIN_K, _ease_out_back(clampf(ts / WIN_ZOOM_S, 0.0, 1.0), 1.4))
			ReelBonusFrames.draw(ci, id, tex, _rects[int(cells[j])].get_center().round(), k)


## Ramki bębnów (UI, tokeny Pal): napięcie (dwa pasujące + trzeci w ruchu), pokaz bębna, trójka – rama całej
## maszyny i cięcie przez bębny; suma – mrugające ramki nagród.
func _draw_frames() -> void:
	if _play == null:
		return
	if _play.tension and _moving(COLS - 1) and _t >= float(_play.stops[1]):
		var on := Settings.reduce_motion or int((_t - float(_play.stops[1])) / TENSE_BLINK_S) % 2 == 0
		for c in COLS - 1:
			_frame(c, Pal.BONE_SHADE if on else Pal.SCAB, false)
		_frame(COLS - 1, Pal.BLOOD if on else Pal.BONE, true)
	var sh := _play.show_at(_t)
	if _t >= _play.t_sum:
		var on2 := Settings.reduce_motion or int(_t / 0.12) % 2 == 0
		for s in _play.shows:
			for c: int in s["cells"]:
				_frame(c, Pal.BONE if on2 else Pal.BLOOD, false)
		return
	if sh.is_empty():
		return
	var tau := _t - float(sh["t0"])
	var blink := Settings.reduce_motion or int(tau / 0.12) % 2 == 0
	var tri := int(sh["line"]) >= 0
	var big := _play.is_jackpot_line(sh)
	var col := Pal.BONE if blink else (Pal.BLOOD if tri else Pal.BONE_SHADE)
	var cells: Array = sh["cells"]
	for c: int in cells:
		_frame(c, col, tri)
	if tri:
		var all := _rects[0].merge(_rects[COLS - 1]).grow(10.0)
		var w := 4.0 if big else 3.0
		_ui.draw_rect(all.grow(2.0), Pal.INK, false, w + 2.0)
		_ui.draw_rect(all, Pal.BLOOD if blink else Pal.BONE, false, w)
		_ui.draw_rect(all.grow(-w - 1.0), Pal.SCAB_DARK, false, 1.0)
		if not Settings.reduce_motion:
			var hit := tau - _hit_s(sh)
			if hit >= 0.0 and hit < 0.18:  # błysk całej maszyny w chwili uderzenia
				var a := (0.28 if big else 0.18) * (1.0 - floorf(hit / 0.06) / 3.0)
				_ui.draw_rect(all, Color(Pal.BONE, a))
			var pts: Array[Vector2] = []
			for c2: int in cells:
				pts.append(_rects[c2].get_center())
			ReelFx.draw_slash(_ui, pts, tau - _hit_s(sh), accent(str(sh["sym"])), big)


func _frame(c: int, col: Color, double: bool) -> void:
	ReelCellShape.frame(_ui, c, col, double, ReelCellShape.BONUS)


## Żetony nagród lecące do liczników i iskry jackpota (nad panelem).
func _draw_hud_fx() -> void:
	if _play == null or Settings.reduce_motion:
		return
	for s in _sparks:
		var a := _t - float(s["t"])
		if a < 0.0 or a > float(s["life"]):
			continue
		var u := a / float(s["life"])
		if u > 0.75 and int(a * 60.0) % 2:
			continue
		var pos: Vector2 = s["p"] + (s["v"] as Vector2) * a + Vector2(0, 240.0 * a * a)
		var sz := float(s["sz"]) * (1.0 if u < 0.5 else 0.6)
		_hud_fx.draw_rect(Rect2(pos - Vector2.ONE * (sz * 0.5 + 1.0), Vector2.ONE * (sz + 2.0)), Pal.INK)
		_hud_fx.draw_rect(Rect2(pos - Vector2.ONE * sz * 0.5, Vector2.ONE * sz), s["col"])
	for tk in _tokens:
		var td := float(tk["ta"]) - ReelBonusTime.FLY_S
		if _t < td or _t > float(tk["ta"]) + 0.16:
			continue
		var res := str(tk["res"])
		var tgt := _target(res)
		if _t <= float(tk["ta"]):
			var u := (_t - td) / ReelBonusTime.FLY_S
			var tex := _tex.get(str(tk["sym"])) as Texture2D
			for j in range(5, 0, -1):
				var uj := u - j * 0.035
				if uj > 0.0:
					var q := _bez(tk, uj)
					var s2 := 6.0 - 4.0 * float(j) / 5.0
					_hud_fx.draw_rect(Rect2(q - Vector2(s2, s2) * 0.5, Vector2(s2, s2)),
						Color(accent(str(tk["sym"])), 1.0 - float(j) / 6.0))
			if tex != null:
				var sc := 0.36 * (1.3 if u < 0.3 else 1.0)
				var sz := tex.get_size() * sc
				_hud_fx.draw_texture_rect(tex, Rect2(_bez(tk, u) - sz * 0.5, sz), false)
		else:
			var d := (_t - float(tk["ta"])) / 0.16
			for q in 6:
				var ang := float(q) * 1.05
				var pos2 := tgt + Vector2(cos(ang), sin(ang) * 1.1) * (8.0 + 22.0 * d)
				_hud_fx.draw_rect(Rect2(pos2 - Vector2.ONE, Vector2(2, 2)), Pal.BONE if d < 0.5 else Pal.BONE_SHADE)


func _bez(tk: Dictionary, u: float) -> Vector2:
	var e := pow(clampf(u, 0.0, 1.0), 1.5)
	var a: Vector2 = tk["from"]
	var c: Vector2 = tk["ctrl"]
	var b := _target(str(tk["res"]))
	return a * (1.0 - e) * (1.0 - e) + c * 2.0 * (1.0 - e) * e + b * e * e


func _target(res: String) -> Vector2:
	match res:
		"blood":
			return SidePanelSlots.rect("cur_blood").get_center()
		"souls":
			return SidePanelSlots.rect("cur_souls").get_center()
	return SidePanelSlots.rect("timer").get_center()
