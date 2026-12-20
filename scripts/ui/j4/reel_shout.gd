# ReelShout – okrzyki nad maszyną przy zwykłej wygranej (życzenie autora 16.12.2026: „napisy nad maszyną, które zaraz
# znikają”; eskalacja 17.12.2026: „basic fajnie wygląda – zrób to ciekawiej, jeżeli wygramy więcej”). Kontrakt:
# art/anim_v3/reels_bonus_src/okrzyki/README.md (sekcja „Eskalacja”) – taśmy assets/anim/reels_shouts/ (wpisy
# `reel_shout_<poziom>_<zasób>_<lang>`, `reel_shout_streak_<lang>`, `reel_shout_mult_<N>` i `_static`: anchor, place,
# display_scale ×2 NEAREST, text_w_px, stamp_at, amount_at, hit2_frame, plate_w_px, badge_w_px).
#
# Reguły liczy ReelSystem – UI czyta pola payloadu `reels_spun`: `shout_tier` (0 – bez okrzyków: Wielki Strzał / bonus;
# 1–3 – poziom; 4 – eskalacja), `shout_mult` (0 – bez pieczęci, inaczej „×N”), `shout_streak` (okrzyk „SERIA!”),
# `streak` (liczba wygranych spinów pod rząd – pieczęć serii). Rozkład na pokazy linii (`plan_for`):
# * poziomy 1–3 każdego pokazu – jak dotąd z `grade` wpisu `wins` (tier 2 – 3; pieczęcie `bonus` → „SĄD!”;
#   Ocalony – 3);
# * `shout_tier` 4 – ostatni pokaz dostaje poziom 4 (tabliczka z kolcami, hit2, kwota „+N [ikona]” glifami
#   `reel_plaque_glyphs` pod okrzykiem przy jednej linii – wtedy plakietka kwoty ReelHud jest schowana) i pieczęć
#   `reel_shout_mult_<shout_mult>` w `stamp_at`;
# * `shout_streak` – po okrzyku ostatniego pokazu (od jego `exit_frame`) „SERIA!” + pieczęć ×<streak> (9+ → ×9).
# Brak pól (starszy payload / wczytany zapis) – zachowanie sprzed eskalacji: poziomy 1–3, bez Wielkiego Strzału.
# Jeden okrzyk linii naraz (następny pokaz zastępuje poprzedni), węzeł pod plakietkami ReelHud.
# Pamięć: tylko PNG okrzyków bieżącego pociągnięcia i języka (w tle od pociągnięcia), zwalniane po pokazie.
# „Ogranicz ruch”: obrazy `_static` na czas taśmy, zanik RM_FADE_S, bez wstrząsu, hit-stopu i dźwięków uderzeń.
class_name ReelShout
extends Control

## uderzenie na hit2 poziomu 4 (ReelHud dokłada wstrząs panelu): czas osi pociągnięcia, amplituda px makiety, czas s
signal impact(at_t: float, amp: float, dur: float)

const START_S := 0.05
const RM_FADE_S := 0.1
const EDGE_R := 12.0  # margines od prawej krawędzi okna (README: x ≤ 1908 − połowa szerokości)
const L3_PLATE_LP := 30.0  # poziom 3: tabliczka szersza od słowa (px grafiki)
const RES_KEY := {"blood": "blood", "souls": "souls", "sand": "sand", "bonus": "seal", "survivor": "survivor"}
const MULT_MAX := 9  # pieczęcie ×2…×9 (grafika)
## Okrzyk „SERIA! ×N” wyłączony z wyglądu (autor 18.12.2026: „na razie nie widzę potrzeby”) – kod,
## taśmy i pola payloadu (`streak`, `shout_streak`) zostają; true przywraca okrzyk. Przy false poziom 4
## zostaje (tabliczka, hit2, kwota), ale pieczęć ×N znika, gdy jej źródłem jest seria
## (`shout_mult_src` == "streak") – bez SERII nic jej nie tłumaczy.
const SHOW_STREAK := false
## oś poziomu 4 (README „Zalecana oś czasu”, klatki taśmy 30 fps): kwota od hit2 + 2, glify `hot` 3 klatki,
## pieczęć od hit2 + 4; seria: pieczęć od kl. 6 taśmy serii
const STAMP_AFTER_HIT2 := 4
const AMOUNT_AFTER_HIT2 := 2
const AMOUNT_HOT_F := 3
const AMOUNT_COUNT_S := 0.25
const STREAK_STAMP_F := 6
const STAMP_OVERLAP := 0.15  # część szerokości pieczęci, która może zachodzić na słowo
const HIT_STOP_S := 0.08
const HIT2_SHAKE := 3.5  # px makiety (ReelHud × SHAKE_SCALE ≈ 2 px)
const HIT2_SHAKE_S := 0.12
const STAMP_SND_F := 2  # hit_frame pieczęci
const GLYPHS_ID := &"reel_plaque_glyphs"
const SND_HIT2 := "counter_buy"
const SND_STAMP := "tick"

var grid: ReelGrid

var _tex: Dictionary = {}  # ścieżka → Texture2D (null – w toku)
var _plan: Array[Dictionary] = []  # per pokaz (k): {lvl, res, mult, streak, amount, raw_res}
var _items: Array[Dictionary] = []  # rysowane taśmy: {id, t0, at: Vector2 (środek, px panelu), hold, stamp}
var _amount: Dictionary = {}  # {res, value, t0, t1, at}
var _plaque_off := Vector2(-1, -1)  # przedział osi, w którym plakietka kwoty ReelHud jest schowana
var _hit2_t := -1.0
var _hit2_done := false


func _init() -> void:
	name = "Shout"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = ReelGrid.LAYER_SIZE  # prostokąt widoczności (panel drży)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	EventBus.reels_spun.connect(_on_spun)
	EventBus.life_started.connect(func(_p: Dictionary) -> void: _clear())
	grid.cue.connect(_on_cue)


# --- plan (statyczne – testy) ---

## Poziom 1–3 okrzyku pokazu `sh` przy tier spinu (0 – bez okrzyku).
static func base_level(sh: Dictionary, tier: int) -> int:
	var res := str(RES_KEY.get(str(sh.get("res", "")), ""))
	if res == "":
		return 0
	return 3 if tier >= 2 or res == "seal" or res == "survivor" else clampi(int(sh.get("grade", 1)), 1, 3)


## Plan okrzyków pociągnięcia z payloadu `reels_spun`: słownik na wpis `wins` – {lvl, res, mult (0 – bez pieczęci),
## streak (0 – bez okrzyku serii po tym pokazie), amount, raw_res}. Pusty – bez okrzyków.
static func plan_for(p: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if str(p.get("mode", "normal")) == "bonus":
		return out
	var st := int(p.get("shout_tier", -1))  # -1 – payload bez pól okrzyku (zgodność wstecz)
	# WIELKI STRZAŁ wyłączony (ReelBigShot.BIG_SHOT_ON): wielka wygrana (shout_tier 0 przy tier ≥ 3, bez wejścia
	# w bonus) dostaje okrzyki linii jak każda inna – poziom 3 z base_level
	var huge := st == 0 and not ReelBigShot.BIG_SHOT_ON and int(p.get("tier", 0)) >= ReelSystem.TIER_HUGE \
		and not bool(p.get("bonus_triggered", false))
	if (st == 0 and not huge) or (st < 0 and ReelBigShot._wants(p)):
		return out
	var wins: Array = p.get("wins", [])
	var tier := int(p.get("tier", 0))
	var n := wins.size()
	for k in n:
		var w: Dictionary = wins[k]
		var lvl := base_level(w, tier)
		var mult := 0
		if st > 0 and k == n - 1 and lvl > 0:  # ostatni pokaz niesie poziom spinu (eskalacja – pieczęć ×N)
			lvl = st
			mult = int(p.get("shout_mult", 0)) if st >= 4 else 0
			if not SHOW_STREAK and str(p.get("shout_mult_src", "")) == ReelSystem.SHOUT_SRC_STREAK:
				mult = 0  # pieczęć z serii (źródło z payloadu) – schowana razem z okrzykiem SERIA!
		out.append({"lvl": lvl, "res": str(RES_KEY.get(str(w.get("res", "")), "")),
			"mult": clampi(mult, 0, MULT_MAX), "streak": 0, "amount": float(w.get("amount", 0.0)),
			"raw_res": str(w.get("res", ""))})
	if SHOW_STREAK and n > 0 and bool(p.get("shout_streak", false)):
		out[n - 1]["streak"] = clampi(int(p.get("streak", 2)), 2, MULT_MAX)
	return out


## Id wpisu okrzyku poziomu `lvl` zasobu `res` (pusty – brak grafiki; brak poziomu → najbliższy niższy).
static func shout_id(lvl: int, res: String, lang: String, still := false) -> StringName:
	if lvl <= 0 or res == "":
		return &""
	var sfx := "_static" if still else ""
	for l in range(lvl, 0, -1):
		var id := StringName("reel_shout_%d_%s_%s%s" % [l, res, lang, sfx])
		if UiAssets.has(id):
			return id
	return &""


static func stamp_id(n: int, still := false) -> StringName:
	if n < 2:
		return &""
	var id := StringName("reel_shout_mult_%d%s" % [mini(n, MULT_MAX), "_static" if still else ""])
	return id if UiAssets.has(id) else &""


static func streak_id(lang: String, still := false) -> StringName:
	var id := StringName("reel_shout_streak_%s%s" % [lang, "_static" if still else ""])
	return id if UiAssets.has(id) else &""


static func _lang() -> String:
	return "pl" if TranslationServer.get_locale().begins_with("pl") else "en"


static func _path(id: StringName) -> String:
	var f := str(UiAssets.entry(id).get("file", ""))
	return "res://" + f if f != "" else ""


## Plakietka kwoty ReelHud schowana w chwili `t` osi pociągnięcia (kwota jest pod okrzykiem poziomu 4).
func hides_plaque(t: float) -> bool:
	return t >= _plaque_off.x and t < _plaque_off.y


# --- zdarzenia ---

func _on_spun(p: Dictionary) -> void:
	_clear()
	_plan = plan_for(p)
	var rm := Settings.reduce_motion
	var lang := _lang()
	var ids: Array[StringName] = []
	for pl in _plan:
		ids.append(shout_id(int(pl["lvl"]), str(pl["res"]), lang, rm))
		ids.append(stamp_id(int(pl["mult"]), rm))
		if int(pl["streak"]) > 0:
			ids.append(streak_id(lang, rm))
			ids.append(stamp_id(int(pl["streak"]), rm))
	for id in ids:
		var path := _path(id) if id != &"" else ""
		if path != "" and not _tex.has(path) and ResourceLoader.exists(path):
			_tex[path] = null
			ResourceLoader.load_threaded_request(path, "Texture2D")


func _on_cue(n: StringName, d: Dictionary) -> void:
	var p := grid.play()
	match n:
		&"show":
			if p == null or p.big_shot or ReelWinFx.owns(p):
				return  # wygrane v2 – okrzyk na nadprożu (ReelWinShout), kwota w polu wygranych (ReelWinBoard)
			var sh: Dictionary = d["show"]
			var k := int(sh.get("k", 0))
			if k < _plan.size():
				_start_show(_plan[k], float(sh["t0"]) + START_S, p.shows.size() == 1)
		&"end":
			_clear()


func _start_show(pl: Dictionary, t0: float, single: bool) -> void:
	var rm := Settings.reduce_motion
	var lang := _lang()
	_items.clear()  # jeden okrzyk linii naraz
	_amount.clear()
	_hit2_t = -1.0
	_hit2_done = false
	var id := shout_id(int(pl["lvl"]), str(pl["res"]), lang, rm)
	if id == &"":
		return
	var base := _tape_entry(id)
	var fps := maxf(1.0, float(base.get("fps", 30)))
	var stamp := stamp_id(int(pl["mult"]), rm)
	var at := _at(base, stamp)
	var hold := 0.0 if rm else HIT_STOP_S
	var ds := UiAssets.display_scale(id)
	_items.append({"id": id, "t0": t0, "at": at, "hold": hold})
	var t_exit := t0 + float(base.get("exit_frame", base.get("frames", 0))) / fps
	if base.has("hit2_frame"):
		var t_hit2 := t0 + float(base["hit2_frame"]) / fps
		_hit2_t = t_hit2
		t_exit += hold
		if stamp != &"":
			_items.append({"id": stamp, "t0": t_hit2 + hold + float(STAMP_AFTER_HIT2) / fps,
				"at": at + stamp_off(base, stamp) * ds, "hold": 0.0, "stamp": true})
		var amt := float(pl["amount"])
		if single and base.has("amount_at") and amt > 0.0:
			var aa: Array = base["amount_at"]
			_amount = {"res": str(pl["raw_res"]), "value": amt,
				"t0": t_hit2 + hold + float(AMOUNT_AFTER_HIT2) / fps, "t1": t_exit,
				"at": at + Vector2(float(aa[0]), float(aa[1])) * ds}
			_plaque_off = Vector2(t0, t0 + _length(base) + hold)
	var sn := int(pl["streak"])
	var sid := streak_id(lang, rm)
	if sn > 0 and sid != &"":
		var se := _tape_entry(sid)
		var sst := stamp_id(sn, rm)
		var s_at := _at(se, sst)
		_items.append({"id": sid, "t0": t_exit, "at": s_at, "hold": 0.0})
		if sst != &"":
			_items.append({"id": sst, "t0": t_exit + float(STREAK_STAMP_F) / maxf(1.0, float(se.get("fps", 30))),
				"at": s_at + stamp_off(se, sst) * UiAssets.display_scale(sid), "hold": 0.0, "stamp": true})
	queue_redraw()


## Zwolnienie węzła: wczytania w tle w toku trzeba odebrać (inaczej żeton ResourceLoader zostaje – wyciek przy wyjściu).
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_collect()


func _clear() -> void:
	_items.clear()
	_amount.clear()
	_hit2_t = -1.0
	_plaque_off = Vector2(-1, -1)
	_collect()
	queue_redraw()


## Odbiór wczytań w tle w toku (wątek trzyma zasób, dopóki nikt go nie odbierze).
func _collect() -> void:
	for path: String in _tex:
		var st := ResourceLoader.load_threaded_get_status(path)
		if _tex[path] == null and st != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_get(path)
	_tex.clear()


func _texture(id: StringName) -> Texture2D:
	var path := _path(id)
	if path == "":
		return null
	if _tex.get(path) == null:
		var st := ResourceLoader.load_threaded_get_status(path)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS or st == ResourceLoader.THREAD_LOAD_LOADED:
			_tex[path] = ResourceLoader.load_threaded_get(path)
		elif ResourceLoader.exists(path):
			_tex[path] = load(path)
	return _tex.get(path) as Texture2D


## Wpis taśmy (czasy, zaczepy) – dla `_static` jego taśma.
static func _tape_entry(id: StringName) -> Dictionary:
	return UiAssets.entry(StringName(String(id).trim_suffix("_static")))


static func _length(e: Dictionary) -> float:
	var ticks := 0.0
	for x: Variant in e.get("durations", []):
		ticks += float(x)
	if ticks <= 0.0:
		ticks = float(e.get("frames", 1))
	return ticks / maxf(1.0, float(e.get("fps", 30)))


func _process(_delta: float) -> void:
	if _items.is_empty() and _amount.is_empty():
		return
	if grid.play() != null and not Settings.reduce_motion:
		var t := grid.play_time()
		if _hit2_t >= 0.0 and not _hit2_done and t >= _hit2_t:
			_hit2_done = true
			AudioHub.play(SND_HIT2)
			if Settings.screen_shake:
				impact.emit(_hit2_t, HIT2_SHAKE, HIT2_SHAKE_S)
		for it in _items:
			if bool(it.get("stamp", false)) and not it.has("snd") and t >= float(it["t0"]) + STAMP_SND_F / 30.0:
				it["snd"] = true
				AudioHub.play(SND_STAMP)
	queue_redraw()


# --- rysowanie ---

func _draw() -> void:
	if grid.play() == null:
		return
	var t := grid.play_time()
	for it in _items:
		_draw_tape(it, t)
	_draw_amount(t)


func _draw_tape(it: Dictionary, t: float) -> void:
	var id: StringName = it["id"]
	var a := t - float(it["t0"])
	if a < 0.0:
		return
	var e := UiAssets.entry(id)
	var base := _tape_entry(id)
	var fps := maxf(1.0, float(base.get("fps", 30)))
	var hold := float(it.get("hold", 0.0))
	if hold > 0.0 and base.has("hit2_frame"):
		var h2 := float(base["hit2_frame"]) / fps
		if a >= h2:
			a = h2 if a < h2 + hold else a - hold  # hit-stop: klatka hit2 stoi
	var length := _length(base)
	if a >= length:
		return
	var tex := _texture(id)
	if tex == null:
		return
	var fs: Array = e.get("size", [tex.get_width(), tex.get_height()])
	var fw := float(fs[0])
	var fh := float(fs[1])
	var src := Rect2(0, 0, fw, fh)
	var mod := Color.WHITE
	if Settings.reduce_motion or str(id).ends_with("_static"):
		mod.a = clampf(minf(a, length - a) / RM_FADE_S, 0.0, 1.0)
	else:
		var du: Array = base.get("durations", [])
		var i := 0
		var acc := 0.0
		while i < du.size() - 1 and a >= (acc + float(du[i])) / fps:
			acc += float(du[i])
			i += 1
		var cols := maxi(1, int(tex.get_width() / fw))
		src.position = Vector2(float(i % cols) * fw, float(i / cols) * fh)
	var ds := UiAssets.display_scale(id)
	var an: Array = e.get("anchor", [fw * 0.5, fh * 0.5])
	var at: Vector2 = it["at"]
	draw_texture_rect_region(tex, Rect2((at - Vector2(float(an[0]), float(an[1])) * ds).round(),
		Vector2(fw, fh) * ds), src, mod)


## Kwota „+N [ikona]” glifami reel_plaque_glyphs pod okrzykiem poziomu 4 (wiersz `hot` przez AMOUNT_HOT_F klatek,
## potem `bone`; liczenie od 0 w AMOUNT_COUNT_S; gaśnie, gdy okrzyk zaczyna znikać).
func _draw_amount(t: float) -> void:
	if _amount.is_empty():
		return
	var a := t - float(_amount["t0"])
	if a < 0.0 or t >= float(_amount["t1"]):
		return
	var g := UiAssets.entry(GLYPHS_ID)
	var tex := UiAssets.texture(GLYPHS_ID)
	if g.is_empty() or tex == null:
		return
	var rm := Settings.reduce_motion
	var gm: Dictionary = g.get("glyphs", {})
	var rows: Dictionary = g.get("rows", {})
	var cell: Array = g.get("cell", [16, 16])
	var cs := Vector2(float(cell[0]), float(cell[1]))
	var space := float(g.get("space_advance", 4))
	var ds := UiAssets.display_scale(GLYPHS_ID)
	var res := str(_amount["res"])
	var v := float(_amount["value"])
	if not rm:
		v = roundf(v * clampf(a / AMOUNT_COUNT_S, 0.0, 1.0))
	var glyphs: Array[String] = []
	for ch in "+" + (Hourglass.format_seconds(roundi(v)) if res == "sand" else str(int(v))):
		glyphs.append(ch)
	if gm.has(res):
		glyphs.append(" ")
		glyphs.append(res)
	var w := 0.0
	for ch in glyphs:
		w += float((gm.get(ch, {}) as Dictionary).get("advance", space))
	var row := int(rows.get("hot" if not rm and a < float(AMOUNT_HOT_F) / 30.0 else "bone", 0))
	var mod := Color.WHITE
	if rm:
		mod.a = clampf(minf(a, float(_amount["t1"]) - t) / RM_FADE_S, 0.0, 1.0)
	var top: Vector2 = _amount["at"]
	var pen := roundf(-w * 0.5)
	for ch in glyphs:
		var gd: Dictionary = gm.get(ch, {})
		if not gd.is_empty():
			var src := Rect2(Vector2(float(gd.get("col", 0)) * cs.x, float(row) * cs.y), cs)
			draw_texture_rect_region(tex, Rect2((top + Vector2(pen - 1.0, 0.0) * ds).round(), cs * ds), src, mod)
		pen += float(gd.get("advance", space))


## Środek pieczęci `stamp` względem zaczepu taśmy `e` (px grafiki): `stamp_at` z wpisu, dosunięty w prawo tak, żeby
## pieczęć zachodziła na koniec słowa najwyżej o STAMP_OVERLAP szerokości (inaczej zakrywa ostatnie litery).
static func stamp_off(e: Dictionary, stamp: StringName) -> Vector2:
	var sa: Array = e.get("stamp_at", [0, 0])
	var off := Vector2(float(sa[0]), float(sa[1]))
	var bw := float(UiAssets.entry(stamp).get("badge_w_px", 0))
	off.x = maxf(off.x, float(e.get("text_w_px", 0)) * 0.5 + bw * (0.5 - STAMP_OVERLAP))
	return off


## Zaczepienie (px panelu): oś łuku; szerokie słowo (z pieczęcią) dosunięte tak, by nie wyszło za prawą krawędź okna.
func _at(e: Dictionary, stamp: StringName = &"") -> Vector2:
	var pos: Array = (e.get("place", {}) as Dictionary).get("pos", [0, 0])
	var at := Vector2(float(pos[0]), float(pos[1]))
	var ds := float(e.get("display_scale", 1))
	var half := 0.0
	if stamp != &"" and e.has("stamp_at"):
		half = (stamp_off(e, stamp).x + float(UiAssets.entry(stamp).get("badge_w_px", 0)) * 0.5) * ds
	elif e.has("plate_w_px"):
		half = float(e["plate_w_px"]) * ds * 0.5
	else:
		half = (float(e.get("text_w_px", 0)) + (L3_PLATE_LP if int(e.get("level", 1)) >= 3 else 0.0)) * ds * 0.5
	var right := get_viewport_rect().size.x - EDGE_R - get_global_transform_with_canvas().origin.x
	at.x = minf(at.x, right - half)
	return at
