# ReelBonusPlaque – tabliczka wygranej maszyny bonusowej (zastępuje płaską ReelPlaque na bonusie, 17.12.2026).
# Taśmy Animatora `assets/anim/reels_plaque/` (kontrakt art/anim_v3/reels_bonus_src/tabliczka/README.md): płyta
# przykuta łańcuchami do spodu nadproża (zaczep z manifestu `place.pos`, px panelu), 1 lp = 2 px, NEAREST.
# * Kwoty i mnożniki – arkusz glifów (wiersz `bone`; zmieniona cyfra – `hot` 2 tiki + `glyph_pop`), słowo zasobu
#   → ikona glifu; tytuły trójki/jackpota – taśmy `title_*` (PL/EN); pozostałe napisy (OSTATECZNA PRÓBA, NOWY SCHEMAT,
#   nazwy Maszyn) – Silkscreen 8 ×2 (ziarno płyty), tr(), tokeny Pal.
# * Oś: `plate_<rodzaj>_in` (hit-stop HIT_STOP_S na klatce brzdęku) → tekst od `text_from` → liczenie COUNT_S
#   (krok co 2 tiki, tick) → wszystko `hot` 3 tiki + `flash_<rodzaj>` → `_loop` → `_out` (nowa tabliczka wchodzi
#   od kl. 7 wyjścia). Kolejne pojedyncze bębny (rodzaj `narrow`) liczą na tej samej płycie – bez zrywania łańcuchów.
# Czas i karty podaje ReelBonusReels (kwoty z payloadu – UI nic nie liczy). „Ogranicz ruch”: pętla kl. 0, gotowa
# kwota, bez in/out/flash/pop i dźwięków.
class_name ReelBonusPlaque
extends Control

const K := 2.0  # 1 lp = 2 px ekranu
const PLACE_ID := &"reel_plaque_plate_narrow_in"
const GLYPHS_ID := &"reel_plaque_glyphs"
const TICK := 1.0 / 30.0
const HIT_STOP_S := 0.08
const COUNT_STEPS := 16  # 0,5 s liczenia przy kroku co 2 tiki
const STEP_TICKS := 2
const HOT_END_TICKS := 3
const POP_FRAMES := 7
const OUT_LEAD_FRAMES := 7
const FONT_SIZE := 8  # Silkscreen 8 ×2 = ziarno płyty
const FONT_PATH := "res://assets/fonts/silkscreen.tres"
const TITLE_BLINK_FPS := 2.5
const SND_HIT := "counter_buy"
const SND_COUNT := "tick"

var _cards: Array[Dictionary] = []
var _t := 0.0
var _rm := false
var _sf: SpriteFrames
var _sf_title: SpriteFrames
var _glyphs: Texture2D
var _gmap: Dictionary = {}
var _rows: Dictionary = {}
var _space := 4.0
var _font: Font
var _place := Vector2(259, 221)
var _meta: Dictionary = {}  # rodzaj → {anchor, rects, off_in, off_loop, off_out, text_from, text_hide, hit}


func _init() -> void:
	name = "BonusPlaque"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size = Vector2(1920, 1080)


func _ready() -> void:
	_sf = UiAssets.sprite_frames(PLACE_ID)
	var lang := "pl" if TranslationServer.get_locale().begins_with("pl") else "en"
	_sf_title = UiAssets.sprite_frames(StringName("reel_plaque_title_triple_%s" % lang))
	_glyphs = UiAssets.texture(GLYPHS_ID)
	var g := UiAssets.entry(GLYPHS_ID)
	_gmap = g.get("glyphs", {})
	_rows = g.get("rows", {"bone": 0, "blood": 1, "hot": 2})
	_space = float(g.get("space_advance", 4))
	_font = load(FONT_PATH) as Font
	var pos: Variant = (UiAssets.entry(PLACE_ID).get("place", {}) as Dictionary).get("pos", null)
	if pos is Array and (pos as Array).size() == 2:
		_place = Vector2(float(pos[0]), float(pos[1]))
	for kind: String in ["narrow", "wide", "triple", "jackpot"]:
		var e_in := UiAssets.entry(StringName("reel_plaque_plate_%s_in" % kind))
		var e_loop := UiAssets.entry(StringName("reel_plaque_plate_%s_loop" % kind))
		var e_out := UiAssets.entry(StringName("reel_plaque_plate_%s_out" % kind))
		var anc: Array = e_in.get("anchor", [0, 0])
		_meta[kind] = {"anchor": Vector2(float(anc[0]), float(anc[1])), "rects": e_in.get("text_rects", {}),
			"off_in": e_in.get("plate_offset", []), "off_loop": e_loop.get("plate_offset", []),
			"off_out": e_out.get("plate_offset", []), "text_from": int(e_in.get("text_from", 5)),
			"text_hide": int(e_out.get("text_hide", 7)), "hit": int(e_in.get("hit_frame", 6))}


# --- karty ---

func clear() -> void:
	_cards.clear()
	queue_redraw()


## Nowa wygrana od chwili `t` (uderzenie taśmy bębna). title: {} | {"anim": &"title_triple"} | {"text": s} |
## {"items": [...]}; line: pozycje {"glyphs": "×3"} | {"num": n, "time": bool} | {"icon": "blood"} | {"label": s}.
## Kolejny `narrow` liczy na tej samej płycie; inny rodzaj zrywa poprzednią (wyjście od kl. 7 przed `t`).
func push(kind: String, t: float, title: Dictionary, line: Array, rm := false) -> void:
	_rm = rm
	if kind == "narrow" and items_w(line) > rect_w("narrow", "line"):
		kind = "wide"
	if not _cards.is_empty():
		var last := _cards[_cards.size() - 1]
		if kind == "narrow" and str(last["kind"]) == "narrow" and t < float(last["t_out"]):
			(last["texts"] as Array).append({"t": t, "title": title, "line": line, "re": true})
			return
		close_at(t - OUT_LEAD_FRAMES * TICK)
	var m: Dictionary = _meta.get(kind, {})
	var t_txt := t + float(m.get("text_from", 5)) * TICK
	_cards.append({"kind": kind, "t_in": t, "t_out": INF, "snd": {},
		"texts": [{"t": t_txt, "title": title, "line": line, "re": false}]})


## Ostatnia tabliczka zaczyna wyjście w `t` (nie wcześniej niż jest).
func close_at(t: float) -> void:
	if _cards.is_empty():
		return
	var last := _cards[_cards.size() - 1]
	last["t_out"] = maxf(float(last["t_in"]), minf(float(last["t_out"]), t))


func rect_w(kind: String, which: String) -> float:
	var r: Array = ((_meta.get(kind, {}) as Dictionary).get("rects", {}) as Dictionary).get(which, [0, 0, 0, 0])
	return float(r[2])


## Szerokość wiersza w lp (Σ advance, spacje między pozycjami, +1).
func items_w(items: Array) -> float:
	var w := 0.0
	for i in items.size():
		w += _item_w(items[i] as Dictionary, true) + (_space if i > 0 else 0.0)
	return w + 1.0


func _item_w(it: Dictionary, final := true, v := 0) -> float:
	if it.has("glyphs"):
		return _str_w(str(it["glyphs"]))
	if it.has("num"):
		return _str_w(_num_str(it, int(it["num"]) if final else v))
	if it.has("icon"):
		return float((_gmap.get(str(it["icon"]), {}) as Dictionary).get("advance", 12))
	if it.has("label") and _font != null:
		return ceilf(_font.get_string_size(str(it["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x)
	return 0.0


func _str_w(s: String) -> float:
	var w := 0.0
	for ch in s:
		w += float((_gmap.get(ch, {}) as Dictionary).get("advance", _space))
	return w


func _num_str(it: Dictionary, v: int) -> String:
	return "+" + (Hourglass.format_seconds(v) if bool(it.get("time", false)) else str(v))


# --- czas ---

func update(t: float) -> void:
	var prev := _t
	_t = t
	if not _rm:
		for c in _cards:
			_sounds(c, prev)
	queue_redraw()


func _sounds(c: Dictionary, prev: float) -> void:
	var m: Dictionary = _meta.get(str(c["kind"]), {})
	var hit_t := float(c["t_in"]) + float(m.get("hit", 6)) * TICK
	if prev < hit_t and _t >= hit_t and _t < float(c["t_out"]):
		AudioHub.play(SND_HIT)
	for tx: Dictionary in c["texts"]:
		if not _has_num(tx):
			continue
		var q0 := floori((prev - float(tx["t"])) / TICK / STEP_TICKS)
		var q1 := floori((_t - float(tx["t"])) / TICK / STEP_TICKS)
		if q1 > q0 and q1 >= 1 and q1 * STEP_TICKS <= COUNT_STEPS and q1 % 2 == 0:
			AudioHub.play(SND_COUNT)


static func _has_num(tx: Dictionary) -> bool:
	for it: Dictionary in tx["line"]:
		if it.has("num"):
			return true
	return false


## Wstrząs ≤ 1 px na klatce brzdęku łańcuchów.
func shake() -> Vector2:
	if _rm or not Settings.screen_shake:
		return Vector2.ZERO
	for c in _cards:
		var hit_t := float(c["t_in"]) + float((_meta.get(str(c["kind"]), {}) as Dictionary).get("hit", 6)) * TICK
		if _t >= hit_t and _t < hit_t + HIT_STOP_S and _t < float(c["t_out"]):
			return Vector2(0, 1)
	return Vector2.ZERO


# --- rysowanie ---

func _draw() -> void:
	if _sf == null:
		return
	for c in _cards:
		_draw_card(c)
	draw_set_transform(Vector2.ZERO)


## Faza karty w chwili _t: {anim, frame, off (Vector2 albo null – bez tekstu)}; {} – niewidoczna.
func _phase(c: Dictionary) -> Dictionary:
	var kind := str(c["kind"])
	var m: Dictionary = _meta[kind]
	var a := _t - float(c["t_in"])
	if a < 0.0:
		return {}
	if _t >= float(c["t_out"]) and not _rm:
		var an_o := StringName("plate_%s_out" % kind)
		var fo := floori((_t - float(c["t_out"])) * _sf.get_animation_speed(an_o))
		if fo >= _sf.get_frame_count(an_o):
			return {}
		return {"anim": an_o, "frame": fo, "off": _off(m["off_out"], fo) if fo < int(m["text_hide"]) else null}
	if _rm:
		return {"anim": StringName("plate_%s_loop" % kind), "frame": 0, "off": _off(m["off_loop"], 0)}
	var hit_s := float(m["hit"]) * TICK
	var ae := a if a < hit_s else maxf(hit_s, a - HIT_STOP_S)  # hit-stop na klatce brzdęku
	var an_i := StringName("plate_%s_in" % kind)
	var n_in := _sf.get_frame_count(an_i)
	var fi := floori(ae * _sf.get_animation_speed(an_i))
	if fi < n_in:
		return {"anim": an_i, "frame": fi, "off": _off(m["off_in"], fi) if fi >= int(m["text_from"]) else null}
	var an_l := StringName("plate_%s_loop" % kind)
	var lt := ae - float(n_in) / _sf.get_animation_speed(an_i)
	var fl := posmod(floori(lt * _sf.get_animation_speed(an_l)), _sf.get_frame_count(an_l))
	return {"anim": an_l, "frame": fl, "off": _off(m["off_loop"], fl)}


static func _off(arr: Array, i: int) -> Variant:
	if i < 0 or i >= arr.size() or arr[i] == null:
		return Vector2.ZERO if arr.is_empty() else null
	return Vector2(float(arr[i][0]), float(arr[i][1]))


func _draw_card(c: Dictionary) -> void:
	var ph := _phase(c)
	if ph.is_empty():
		return
	var kind := str(c["kind"])
	var m: Dictionary = _meta[kind]
	draw_set_transform(_place - Vector2(m["anchor"]) * K, 0.0, Vector2(K, K))
	var tex := _sf.get_frame_texture(ph["anim"], int(ph["frame"]))
	if tex != null:
		draw_texture(tex, Vector2.ZERO)
	if ph["off"] == null:
		return
	var off: Vector2 = ph["off"]
	var tx := _text_at(c)
	if tx.is_empty():
		return
	var rects: Dictionary = m["rects"]
	var title: Dictionary = tx["title"]
	var line: Array = tx["line"]
	var tr_rect: Variant = rects.get("title", null)
	if tr_rect != null and not title.is_empty():
		_draw_title(title, _r(tr_rect as Array, off), tx)
	var lr: Array = rects.get("line", [0, 0, 0, 0])
	var pops := _draw_line(line, _r(lr, off), tx)
	if _rm:
		return
	# koniec liczenia → flash nad tekstem
	var fa := _t - float(tx["t"]) - float(_count_end_ticks(tx)) * TICK
	var an_f := StringName("flash_%s" % kind)
	if fa >= 0.0:
		var ff := floori(fa * _sf.get_animation_speed(an_f))
		if ff < _sf.get_frame_count(an_f):
			draw_texture(_sf.get_frame_texture(an_f, ff), off)
	for p: Array in pops:  # iskry przy zmienionych cyfrach
		var pt := _sf.get_frame_texture(&"glyph_pop", int(p[1]))
		if pt != null:
			draw_texture(pt, (p[0] as Vector2) - Vector2(10, 10))


static func _r(a: Array, off: Vector2) -> Rect2:
	return Rect2(float(a[0]) + off.x, float(a[1]) + off.y, float(a[2]), float(a[3]))


## Bieżący tekst karty (ostatni rozpoczęty).
func _text_at(c: Dictionary) -> Dictionary:
	var out := {}
	for tx: Dictionary in c["texts"]:
		if _rm or _t >= float(tx["t"]) or out.is_empty():
			out = tx
	return out


func _count_end_ticks(tx: Dictionary) -> int:
	return COUNT_STEPS if _has_num(tx) else 0


func _draw_title(title: Dictionary, r: Rect2, tx: Dictionary) -> void:
	var lit := not _rm and posmod(floori((_t - float(tx["t"])) * TITLE_BLINK_FPS), 2) == 1
	if title.has("anim") and _sf_title != null and _sf_title.has_animation(title["anim"]):
		var tt := _sf_title.get_frame_texture(title["anim"], 1 if lit else 0)
		if tt != null:
			draw_texture(tt, r.position)
	elif title.has("text"):
		_draw_label(str(title["text"]), r, Pal.BONE if lit else Pal.BONE_SHADE)
	elif title.has("items"):
		_draw_line(title["items"] as Array, r, tx)


func _draw_label(s: String, r: Rect2, col: Color) -> void:
	if _font == null:
		return
	var w := ceilf(_font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x)
	var base := Vector2(roundf(r.position.x + (r.size.x - w) * 0.5), r.end.y - 4.0)
	_label_at(s, base, col)


func _label_at(s: String, base: Vector2, col: Color) -> void:
	draw_string(_font, base + Vector2(1, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Pal.VOID)
	draw_string(_font, base, s, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, col)


## Wiersz glifów wyśrodkowany w prostokącie; zwraca iskry [[środek cyfry, klatka]].
func _draw_line(items: Array, r: Rect2, tx: Dictionary) -> Array:
	var pops: Array = []
	var base := r.end.y - 1.0
	var x := roundf(r.position.x + (r.size.x - items_w(items)) * 0.5)
	var q := floori((_t - float(tx["t"])) / TICK)  # tik od startu tekstu
	var all_hot := not _rm and _has_num(tx) and q >= COUNT_STEPS and q < COUNT_STEPS + HOT_END_TICKS
	for it: Dictionary in items:
		var w := _item_w(it)
		if it.has("glyphs"):
			_glyph_str(str(it["glyphs"]), x, base, [], all_hot)
		elif it.has("icon"):
			_glyph(str(it["icon"]), x, base, "hot" if all_hot else "bone")
		elif it.has("label"):
			_label_at(str(it["label"]), Vector2(x, base - 1.0), Pal.BONE_SHADE)
		elif it.has("num"):
			pops.append_array(_draw_num(it, x, w, base, q, all_hot))
		x += w + _space
	return pops


## Kwota liczona od 0: krok co STEP_TICKS, wyrównana do prawej w szerokości końcowej; zmieniona cyfra – `hot`
## przez krok + `glyph_pop`.
func _draw_num(it: Dictionary, x: float, w: float, base: float, q: int, all_hot: bool) -> Array:
	var target := int(it["num"])
	if _rm or q >= COUNT_STEPS:
		var s := _num_str(it, target)
		_glyph_str(s, x + w - _str_w(s), base, [], all_hot)
		return _pops_of(it, x + w, base, q)
	var step := maxi(0, q - q % STEP_TICKS)
	var s_now := _num_str(it, _val(target, step))
	var s_prev := _num_str(it, _val(target, step - STEP_TICKS)) if step > 0 else ""
	var hot: Array = []
	for j in s_now.length():  # j od prawej
		var a := s_now[s_now.length() - 1 - j]
		var b := s_prev[s_prev.length() - 1 - j] if j < s_prev.length() else ""
		if a != b and a != "+":
			hot.append(s_now.length() - 1 - j)
	_glyph_str(s_now, x + w - _str_w(s_now), base, hot, false)
	return _pops_of(it, x + w, base, q)


func _val(target: int, step_tick: int) -> int:
	var u := clampf(float(step_tick) / float(COUNT_STEPS), 0.0, 1.0)
	return roundi(float(target) * (1.0 - pow(1.0 - u, 3.0)))


## Iskry: dla każdej pozycji (od prawej) ostatnia zmiana cyfry ≤ q, jeśli młodsza niż POP_FRAMES tików.
func _pops_of(it: Dictionary, right: float, base: float, q: int) -> Array:
	var out: Array = []
	if _rm or q < 0:
		return out
	var target := int(it["num"])
	var last: Dictionary = {}  # j → tik zmiany
	var prev := ""
	var st := 0
	while st <= mini(q, COUNT_STEPS):
		var s := _num_str(it, _val(target, st))
		for j in s.length():
			var a := s[s.length() - 1 - j]
			if a != "+" and (j >= prev.length() or a != prev[prev.length() - 1 - j]):
				last[j] = st
		prev = s
		st += STEP_TICKS
	var s_fin := _num_str(it, _val(target, mini(q - q % STEP_TICKS, COUNT_STEPS)))
	var xr := right
	for j in s_fin.length():
		var ch := s_fin[s_fin.length() - 1 - j]
		var adv := float((_gmap.get(ch, {}) as Dictionary).get("advance", _space))
		xr -= adv
		if last.has(j) and q - int(last[j]) < POP_FRAMES:
			out.append([Vector2(xr + 3.0, base - 5.0), q - int(last[j])])
	return out


func _glyph_str(s: String, x: float, base: float, hot: Array, all_hot: bool) -> void:
	for i in s.length():
		var ch := s[i]
		_glyph(ch, x, base, "hot" if all_hot or hot.has(i) else "bone")
		x += float((_gmap.get(ch, {}) as Dictionary).get("advance", _space))


func _glyph(key: String, x: float, base: float, row: String) -> void:
	var g: Dictionary = _gmap.get(key, {})
	if g.is_empty() or _glyphs == null:
		return
	var src := Rect2(float(g["col"]) * 16.0, float(_rows.get(row, 0)) * 16.0, 16.0, 16.0)
	draw_texture_rect_region(_glyphs, Rect2(x - 1.0, base - 12.0, 16.0, 16.0), src)
