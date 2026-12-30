# ReelWinFx – „wygrane v2” NA BĘBNACH (życzenie autora 18.12.2026: „mniej pikselowe animacje”; wzorzec
# art/anim_v3/reels_bonus_src/wygrane_v2_podglad/, kontrakt tekstur art/anim_v3/reels_bonus_src/wygrane_v2/README.md):
# tylko efekty miejscowe – cięcie linii (ostrze + rana gasnąca alarm → krew → strup, shader reel_winfx_slash),
# uderzenie i puls trafionych symboli bez odbić, własny pokaz każdego symbolu (ReelWinFxSym), poświata pól, krew,
# żar i iskry (ReelWinFxParts); mocna wygrana – grubsze cięcie, pęknięcia z żarem, rozbłysk linii, dym, fontanna
# krwi z pól i wstrząs panelu (sygnał `impact` → ReelHud). Bez okrzyków (autor 27.12.2026) i bez pola z kwotą
# (autor 30.12.2026) – wygraną pokazują linia, żetony lecące do liczników i liczniki. Kilka linii = pokazy po kolei.
# Przygaszenie pozostałych pól robi ReelGrid. Stare taśmy symboli, ramki, obwódki i plakietki – za WIN_FX_V2.
# Czasy z osi ReelPlay (blokada wajchy bez zmian). UI tylko czyta payload `reels_spun` (przez ReelGrid.play()).
# „Ogranicz ruch”: stany końcowe z zanikiem, bez ostrza, błysków, wstrząsu i cząstek.
class_name ReelWinFx
extends Control

## wstrząs panelu (ReelHud): czas osi pociągnięcia, amplituda px makiety, czas s
signal impact(at_t: float, amp: float, dur: float)

## przełącznik wyglądu wygranych v2 (false – stare pikselowe taśmy symboli)
const WIN_FX_V2 := true
const K := preload("res://scripts/ui/j4/reel_win_fx_kit.gd")
## nagrody linii z mocnym pokazem
const RESOURCES: Array[String] = ["blood", "souls", "sand", "scrap", "survivor", "wanted"]
const EXT: Array[float] = [62.0, 80.0]
const DRAW_S: Array[float] = [0.13, 0.10]
const WMAX: Array[float] = [9.0, 13.0]  # cięcie = tło; pierwszy plan ma pokaz symbolu
const GLOW_R: Array[float] = [14.0, 20.0]
const FLASH_LEN: Array[float] = [90.0, 140.0]
const SPARKS: Array[int] = [5, 9]
const SPARK_VEL: Array[float] = [520.0, 760.0]
const WOUND_OUT_S := 0.45
const ENV_IN := Vector2(-0.02, 0.12)
const ENV_OUT_S := 0.3
const CELL_STEP_S := 0.05  # pola bez linii (pieczęcie): trafienia po kolei
const ENTRY_STEP_S := 0.12  # wejście w bonus: kolejne linie od zatrzymania bębnów
const SHAKE_LAST := [7.0, 0.25]
const SMOKE_N := 6
const ID_GLOW := &"reel_winfx_fx_cellglow"
const ID_LGLOW := &"reel_winfx_fx_glow"
const ID_RING := &"reel_winfx_fx_ring"
const ID_SMOKE := &"reel_winfx_fx_smoke"
const ID_CRACK := &"reel_winfx_fx_crack_2"
const ID_CRACK_EMBER := &"reel_winfx_fx_crack_2_ember"
const SIL := preload("res://shaders/reel_silhouette.gdshader")

var grid: ReelGrid

var _play: ReelPlay
var _t := 0.0
var _lines: Array[Dictionary] = []  # {sh, strong, a, b, hits, slash, masks, t_last}
var _cells: Dictionary = {}  # pole → {ts: [chwile trafień], sym, strong}
var _fired: Dictionary = {}
var _masks: Dictionary = {}  # pole → [pęknięcie, żar] (czaszka)
var _layers: Dictionary = {}  # warstwy wspólne: glow, frame, smoke
var _hold: Node2D  # węzły: cięcia, pęknięcia
var _parts: ReelWinFxParts  # cząstki linii (iskry cięcia)
## pole → {clip: Control (okno pola, przycina pokaz symbolu), layers: {nazwa → Control}, parts: ReelWinFxParts}
var _cell_fx: Array[Dictionary] = []
## warstwy pokazu symbolu – w oknie pola (autor 19.12.2026: „żaden symbol nie wychodzi poza swoje pole”,
## wyjątek: demon wpadający do kapsuły – OVERFLOW_SYMS)
const CELL_LAYERS: Array[String] = ["back_mix", "back_add", "sym", "sil", "front_mix", "front_add"]
const OVERFLOW_SYMS: Array[String] = ["survivor"]


## Mocny pokaz (grubsze cięcie, pęknięcia, dłuższe nabijanie) wpisu `k` z `wins` payloadu `reels_spun`: stopień 3+
## z `grade` / `tier` / Ocalonego; ostatni pokaz niesie stopień spinu z ReelSystem (`shout_tier`). Tryb bonusowy
## i wejście w bonus – bez mocnego pokazu.
static func strong_show(p: Dictionary, k: int) -> bool:
	var wins: Array = p.get("wins", [])
	if str(p.get("mode", "normal")) == "bonus" or k < 0 or k >= wins.size():
		return false
	var st := int(p.get("shout_tier", -1))  # -1 – payload bez tego pola (starszy zapis)
	var tier := int(p.get("tier", 0))
	# 0 = wielka wygrana / wejście w bonus; wielka wygrana to mocne linie po kolei
	var huge := st == 0 and tier >= ReelSystem.TIER_HUGE \
		and not bool(p.get("bonus_triggered", false))
	if (st == 0 and not huge) or (st < 0 and ReelBigShot._wants(p)):
		return false
	var w: Dictionary = wins[k]
	if not RESOURCES.has(str(w.get("res", ""))):
		return false
	if st > 0 and k == wins.size() - 1:
		return st >= 3
	return tier >= 2 or str(w["res"]) == "survivor" or int(w.get("grade", 1)) >= 3


## Pociągnięcie pokazywane przez wygrane v2 (zwykła maszyna, z wygraną, bez wejścia w bonus).
static func owns(p: ReelPlay) -> bool:
	return WIN_FX_V2 and p != null and p.has_wins() and not p.big_shot \
		and str(p.payload.get("mode", "normal")) != "bonus"


## Pociągnięcie, którego trafione pola grają pokaz symboli: jak `owns` oraz wejście w bonus (ReelPlay.bonus_entry –
## każdy spin z 2+ liniami; autor 19.12.2026: „nie animuje każdej wygranej linii”). Przy wejściu w bonus pola grają
## od zatrzymania bębnów (big_s) linia po linii co ENTRY_STEP_S, aż do wybuchu; kwoty nie ma,
## dlatego `owns` (pole kwoty, ReelGrid) zostaje bez zmian.
static func animates(p: ReelPlay) -> bool:
	return owns(p) or (WIN_FX_V2 and p != null and p.has_wins() and p.bonus_entry
		and str(p.payload.get("mode", "normal")) != "bonus")


func _init() -> void:
	name = "WinFx"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = ReelGrid.LAYER_SIZE


func _ready() -> void:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var sil := ShaderMaterial.new()
	sil.shader = SIL
	_layers["glow"] = _mk_layer("glow", self, add)
	# cięcie POD płytkami trafionych pól (widać je w szczelinach i poza polami) – pokaz symbolu dominuje
	_hold = Node2D.new()
	_hold.name = "Cuts"
	add_child(_hold)
	for i in ReelGrid.COLS * ReelGrid.ROWS:
		var clip := Control.new()
		clip.name = "Cell%d" % i
		clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip.clip_contents = true
		add_child(clip)
		var ls := {}
		for n in CELL_LAYERS:
			var mat: Material = add if n.ends_with("add") else (sil if n == "sil" else null)
			var l := _mk_layer(n, clip, mat, i)
			if n == "front_add":
				l.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			ls[n] = l
		var cp := ReelWinFxParts.new()
		clip.add_child(cp)
		_cell_fx.append({"clip": clip, "layers": ls, "parts": cp})
	_layers["frame"] = _mk_layer("frame", self, null)
	_layers["smoke"] = _mk_layer("smoke", self, null)
	_parts = ReelWinFxParts.new()
	add_child(_parts)
	EventBus.life_started.connect(func(_p: Dictionary) -> void: _clear())


## Warstwa rysowania – rozmiar ekranu, filtr liniowy; `cell` ≥ 0 – warstwa pokazu symbolu tego pola.
func _mk_layer(n: String, parent: Node, mat: Material, cell := -1) -> Control:
	var l := Control.new()
	l.name = n
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size = ReelGrid.LAYER_SIZE
	l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	l.material = mat
	if cell < 0:
		l.draw.connect(_draw_layer.bind(n, l))
	else:
		l.draw.connect(_draw_cell_layer.bind(n, l, cell))
	parent.add_child(l)
	return l


## Okna pól (przycinanie) w miejscu okien bębnów; `survivor` bez przycinania i nad sąsiednimi polami.
func _place_clips() -> void:
	var top: Array[Control] = []
	for i in _cell_fx.size():
		var clip := _cell_fx[i]["clip"] as Control
		var r := grid.cell_rect(i)
		clip.position = r.position
		clip.size = r.size
		for l: Control in (_cell_fx[i]["layers"] as Dictionary).values():
			l.position = -r.position
		var over: bool = _cells.has(i) and OVERFLOW_SYMS.has(str(_cells[i]["sym"])) and not _cells[i].get("wild", false)
		clip.clip_contents = not over
		if over:
			top.append(clip)
	for clip in top:
		move_child(clip, (_layers["frame"] as Control).get_index() - 1)


func _clear() -> void:
	_play = null
	_lines.clear()
	_cells.clear()
	_fired.clear()
	_masks.clear()
	for c in _hold.get_children():
		c.queue_free()
	_parts.clear()
	for cf in _cell_fx:
		(cf["parts"] as ReelWinFxParts).clear()
	_redraw_all()


func _redraw_all() -> void:
	for l: Control in _layers.values():
		l.queue_redraw()
	for cf in _cell_fx:
		for l: Control in (cf["layers"] as Dictionary).values():
			l.queue_redraw()


# --- budowa z osi ReelPlay ---

func _build(p: ReelPlay) -> void:
	_clear()
	_play = p
	_parts.salt = int(p.payload.get("spin_n", 0))
	for i in _cell_fx.size():
		(_cell_fx[i]["parts"] as ReelWinFxParts).salt = _parts.salt * 16 + i
	for sh in p.shows:
		var k := int(sh["k"])
		var strong := strong_show(p.payload, k)
		var lv := 1 if strong else 0
		var cells: Array = sh["cells"]
		var t0 := p.big_s + ENTRY_STEP_S * k if p.bonus_entry else float(sh["t0"])
		var d := {"sh": sh, "strong": strong, "hits": [], "slash": null, "t0": t0}
		if int(sh["line"]) >= 0 and cells.size() >= 2:
			var c0 := grid.cell_center(int(cells[0]))
			var c1 := grid.cell_center(int(cells[cells.size() - 1]))
			var dir := (c1 - c0).normalized()
			var a := c0 - dir * EXT[lv]
			var b := c1 + dir * EXT[lv]
			d["a"] = a
			d["b"] = b
			var ln := a.distance_to(b)
			for c: Variant in cells:
				var s := (grid.cell_center(int(c)) - a).dot(dir) / ln
				(d["hits"] as Array).append(t0 + (-log(maxf(1e-4, 1.0 - s)) / log(2.0)) / 10.0 * DRAW_S[lv])
			var sl := ReelWinFxSlash.new()
			sl.setup(a, b, WMAX[lv], GLOW_R[lv], FLASH_LEN[lv])
			sl.state(0.0, 0.0, 1.0, 0.0, 0.0, 0.0)
			_hold.add_child(sl)
			d["slash"] = sl
			if strong:
				d["cracks"] = _line_cracks(cells, a, b, dir)
		else:
			for i in cells.size():
				(d["hits"] as Array).append(t0 + CELL_STEP_S * i)
		d["t_last"] = float((d["hits"] as Array).max())
		_lines.append(d)
		var wild := ReelWildFx.cells_of(sh, p.grid)
		for i in cells.size():
			var th: float = d["hits"][i]
			# pole wspólne kilku linii (np. środek: wiersz + ukos) gra pokaz przy KAŻDEJ swojej linii
			var cs: Dictionary = _cells.get(int(cells[i]), {"ts": [], "sym": str(sh["sym"]), "strong": false})
			(cs["ts"] as Array).append(th)
			(cs["ts"] as Array).sort()
			cs["strong"] = bool(cs["strong"]) or strong
			var on_grid := str(p.grid[int(cells[i])]) if int(cells[i]) < p.grid.size() else ""
			if wild.has(int(cells[i])) or ReelWildFx.is_wild(on_grid):
				# pole Pieczęci (wild): na laku na chwilę symbol tej linii (osobno dla każdej linii pola)
				cs["wild"] = true
				var tg: Dictionary = cs.get("wild_to", {})
				tg[th] = str(sh["sym"])
				cs["wild_to"] = tg
			_cells[int(cells[i])] = cs
		if strong and not Settings.reduce_motion and Settings.screen_shake:
			impact.emit(float(d["t_last"]), SHAKE_LAST[0], SHAKE_LAST[1])
	_place_clips()


## Pęknięcia mocnej linii: gwiazdy `fx_crack_2` na końcach (skala 0,4) i w środkach między polami (0,3).
func _line_cracks(cells: Array, a: Vector2, b: Vector2, dir: Vector2) -> Array:
	var out: Array = []
	var pts: Array = [[a + dir * 18.0, 0.4, 0], [b - dir * 18.0, 0.4, cells.size() - 1]]
	for i in cells.size() - 1:
		pts.append([(grid.cell_center(int(cells[i])) + grid.cell_center(int(cells[i + 1]))) * 0.5, 0.3, i + 1])
	for j in pts.size():
		var m := ReelWinFxMask.make(ID_CRACK)
		if m == null:
			return out
		var e := ReelWinFxMask.make(ID_CRACK_EMBER, true)
		var rot := dir.angle() + (K.hash01(_parts.salt, j * 7 + 3) - 0.5) * 1.2
		for n: ReelWinFxMask in [m, e]:
			if n == null:
				continue
			n.position = pts[j][0]
			n.rotation = rot
			n.scale = Vector2.ONE * float(pts[j][1])
			n.alpha = 0.0
			_hold.add_child(n)
			_hold.move_child(n, 0)
		e.tint = Pal.BLOOD
		out.append({"m": m, "e": e, "i": int(pts[j][2])})
	return out


# --- czas ---

func _process(_delta: float) -> void:
	var p := grid.play() if grid != null else null
	if not animates(p):
		if _play != null:
			_clear()
		return
	if p != _play:
		_build(p)
	_t = grid.play_time()
	var rm := Settings.reduce_motion
	var env := _env()
	for d in _lines:
		_tick_line(d, env, rm)
	_tick_cells(rm)
	_redraw_all()


func _env() -> float:
	if _play == null or _lines.is_empty():
		return 0.0
	var t0 := float(_lines[0]["t0"])
	return K.seg(_t, t0 + ENV_IN.x, t0 + ENV_IN.y) * (1.0 - K.seg(_t, _play.end_s - ENV_OUT_S, _play.end_s))


func _tick_line(d: Dictionary, env: float, rm: bool) -> void:
	var t0 := float(d["t0"])
	var lv := 1 if d["strong"] else 0
	var dr := DRAW_S[lv]
	var fade := 1.0 - K.seg(_t, _play.end_s - WOUND_OUT_S, _play.end_s)
	var sl := d["slash"] as ReelWinFxSlash
	if sl != null:
		if _t < t0:
			sl.state(0.0, 0.0, 1.0, 0.0, 0.0, 0.0)
		elif rm:
			sl.state(1.0, 1.0, 0.0, 0.5, 0.0, env)
		else:
			var head := K.out_expo(K.seg(_t, t0, t0 + dr))
			var tail := K.in_cubic(K.seg(_t, t0 + 0.04, t0 + dr + 0.18))
			var age := _t - (t0 + dr)
			var fl := 1.0 - K.seg(_t, t0 + dr * 0.6, t0 + dr + 0.16)
			sl.state(head, tail, exp(-maxf(0.0, age) / 0.5), clampf(maxf(0.0, age) / 0.9, 0.0, 1.0), fl, fade)
			_line_sparks(d, head, lv)
	for c: Dictionary in d.get("cracks", []):
		var th: float = d["hits"][mini(int(c["i"]), (d["hits"] as Array).size() - 1)]
		var g := 1.0 if rm else K.out_expo(K.seg(_t, th, th + 0.3))
		var a := (0.9 if _t >= th else 0.0) * fade
		(c["m"] as ReelWinFxMask).set_progress(g)
		(c["m"] as ReelWinFxMask).alpha = a
		if c["e"] != null:
			(c["e"] as ReelWinFxMask).set_progress(g)
			(c["e"] as ReelWinFxMask).alpha = 0.0 if rm else a * (0.3 + 0.7 * exp(-maxf(0.0, _t - th) / 0.6))
	if d["strong"] and not rm and _t >= float(d["t_last"]) and _once("burst_%d" % int(d["sh"]["k"])):
		var kind := &"coin" if CurrencySkin.look(str(d["sh"]["sym"])) == "coin" else &"blood"
		for c: Variant in d["sh"]["cells"]:
			var at := grid.cell_center(int(c)) - grid.cell_rect(int(c)).position  # współrzędne okna pola
			var cp := _cell_fx[int(c)]["parts"] as ReelWinFxParts
			cp.burst(kind, at, 18, Vector2.UP, PI, Vector2(200, 650), Vector2(0.5, 1.1), Vector2(5, 11),
				Vector2(25, 25))
			cp.burst(&"ember", at, 10, Vector2.UP, 1.2, Vector2(60, 260), Vector2(0.6, 1.4), Vector2(4, 8),
				Vector2(30, 30))


## Iskry wzdłuż świeżo przeciętego odcinka (na każdą 1/10 długości), przy mocnej linii także krew.
func _line_sparks(d: Dictionary, head: float, lv: int) -> void:
	var a: Vector2 = d["a"]
	var b: Vector2 = d["b"]
	var nrm := (b - a).normalized().orthogonal()
	var k := int(head * 10.0)
	for j in k:
		if not _once("sp_%d_%d" % [int(d["sh"]["k"]), j]):
			continue
		var pa := a.lerp(b, float(j) / 10.0)
		var pb := a.lerp(b, float(j + 1) / 10.0)
		var mid := (pa + pb) * 0.5
		var pts := PackedVector2Array([pa - mid, pb - mid, Vector2.ZERO])
		_parts.burst(&"spark", mid, SPARKS[lv], nrm * (1.0 if j % 2 == 0 else -1.0), 1.1, Vector2(150, SPARK_VEL[lv]),
			Vector2(0.15, 0.45), Vector2(10, 18), Vector2.ZERO, pts)
		if lv == 1:
			_parts.burst(&"blood", mid, 4, Vector2.UP, 0.7, Vector2(120, 420), Vector2(0.4, 0.9), Vector2(4, 9),
				Vector2.ZERO, pts)


func _tick_cells(rm: bool) -> void:
	for cell: int in _cells:
		var cs: Dictionary = _cells[cell]
		var a := _t - _hit_t(cs)
		if a < 0.0:
			continue
		var sym := str(cs["sym"])
		var c := grid.cell_center(cell)
		if cs.get("wild", false):
			continue  # Pieczęć bez cząstek – tylko symbol na laku (ReelWildFx)
		if not rm and ReelWinFxSym.has_parts(sym):
			for bu: Dictionary in ReelWinFxSym.bursts(sym, bool(cs["strong"])):
				if a >= float(bu["at"]) and _once("sym_%d_%s_%s_%s" % [cell, bu["kind"], bu["at"], _hit_t(cs)]):
					var cp := _cell_fx[cell]["parts"] as ReelWinFxParts  # współrzędne okna pola
					cp.burst(bu["kind"], c - grid.cell_rect(cell).position + (bu["off"] as Vector2), int(bu["n"]),
						bu["dir"], float(bu["spread"]), bu["vel"], bu["life"], bu["size"], bu["box"])
		if sym == "skull" and ReelWinFxSym.has_parts(sym):
			_skull_crack(cell, c, a, bool(cs["strong"]), rm)


func _skull_crack(cell: int, c: Vector2, a: float, big: bool, rm: bool) -> void:
	if not _masks.has(cell):
		var m := ReelWinFxMask.make(ReelWinFxSym.pid("skull", "crack"))
		var e := ReelWinFxMask.make(ReelWinFxSym.pid("skull", "crack"), true)
		if m == null:
			_masks[cell] = []
			return
		var clip := _cell_fx[cell]["clip"] as Control
		var sym_i := ((_cell_fx[cell]["layers"] as Dictionary)["front_mix"] as Control).get_index()
		for n: ReelWinFxMask in [m, e]:
			n.position = c - grid.cell_rect(cell).position  # współrzędne okna pola
			n.scale = Vector2.ONE * (1.25 if big else 1.0)
			clip.add_child(n)
			clip.move_child(n, sym_i)
		e.tint = Pal.ALARM
		_masks[cell] = [m, e]
	var ms: Array = _masks[cell]
	if ms.is_empty():
		return
	var st := ReelWinFxSym.state("skull", a, big, rm)
	var env := _env()
	(ms[0] as ReelWinFxMask).set_progress(float(st["crack"]))
	(ms[0] as ReelWinFxMask).alpha = env
	(ms[1] as ReelWinFxMask).set_progress(float(st["crack"]))
	(ms[1] as ReelWinFxMask).alpha = env * float(st.get("crack_ember", 0.0))


## Ostatnie trafienie pola do chwili `_t` (przed pierwszym – pierwsze).
func _hit_t(cs: Dictionary) -> float:
	var ts: Array = cs["ts"]
	var out := float(ts[0])
	for x: Variant in ts:
		if float(x) <= _t:
			out = float(x)
	return out


func _once(key: String) -> bool:
	if _fired.has(key):
		return false
	_fired[key] = true
	return true


# --- rysowanie ---

## Warstwy wspólne (poza oknami pól): poświata pól i linii, ramki trafionych pól, dym.
func _draw_layer(n: String, l: Control) -> void:
	if _play == null:
		return
	var env := _env()
	if env <= 0.0:
		return
	var rm := Settings.reduce_motion
	if n == "glow":
		_draw_line_glow(l)
	if n == "smoke":
		_draw_smoke(l, rm)
		return
	for cell: int in _cells:
		var cs: Dictionary = _cells[cell]
		var a := _t - _hit_t(cs)
		if a < 0.0:
			continue
		var st := ReelWinFxSym.state(str(cs["sym"]), a, bool(cs["strong"]), rm)
		var c := grid.cell_center(cell)
		if n == "glow":
			_draw_cell_glow(l, c, a, bool(cs["strong"]), float(st["flash"]), env, rm, st["glow"])
		elif n == "frame":
			_draw_frame(l, cell, float(st["flash"]), env, st["glow"])


## Warstwy pokazu symbolu pola `cell` (w oknie pola – przycięte; `survivor` bez przycinania).
func _draw_cell_layer(n: String, l: Control, cell: int) -> void:
	if _play == null or not _cells.has(cell):
		return
	var env := _env()
	if env <= 0.0:
		return
	var rm := Settings.reduce_motion
	var cs: Dictionary = _cells[cell]
	var a := _t - _hit_t(cs)
	var sym := str(cs["sym"])
	var c := grid.cell_center(cell)
	if n == "sym":
		l.draw_texture(grid.tile(cell), grid.cell_rect(cell).position)
	if cs.get("wild", false):
		_draw_wild_layer(n, l, cell, cs, a, c, env)
		return
	if a < 0.0:
		if n == "sym":
			_draw_symbol(l, sym, c, Vector2.ZERO, 0.0, Vector2.ONE, Color.WHITE)
		return
	var st := ReelWinFxSym.state(sym, a, bool(cs["strong"]), rm)
	var tape := bool(st.get("tape", false))
	match n:
		"sym":
			_draw_tint(l, cell, st["tint"], a, env)
			if tape and grid.draw_win_tape(l, sym, bool(cs["strong"]), false, a, c):
				return
			for g: Array in st["ghosts"]:
				_draw_symbol(l, sym, c, g[0], float(st["rot"]), st["sc"], Color(Pal.GRACE, float(g[1]) * env))
			_draw_symbol(l, sym, c, st["off"], float(st["rot"]), st["sc"], Color.WHITE, float(st["jaw"]))
		"sil":
			if float(st["flash"]) > 0.01:
				var hot := Color(Pal.BONE, float(st["flash"]))
				if tape and grid.draw_win_tape(l, sym, bool(cs["strong"]), false, a, c, hot):
					return
				_draw_symbol(l, sym, c, st["off"], float(st["rot"]), st["sc"], hot, float(st["jaw"]))
		"back_mix", "back_add", "front_mix", "front_add":
			if n == "front_mix" and tape:  # demon w locie, dym i krople – nad symbolem i sąsiednimi polami
				grid.draw_win_tape(l, sym, bool(cs["strong"]), true, a, c)
			var side := "back" if n.begins_with("back") else "front"
			var want := "add" if n.ends_with("add") else "mix"
			for cmd: Dictionary in st[side]:
				if str(UiAssets.entry(cmd["id"]).get("blend", "mix")) == want:
					_draw_part(l, cmd, c, env, ReelGrid.sym_scale(sym))


## Pole wilda (ReelWildFx): Pieczęć z małym symbolem linii na laku w warstwie symbolu, błysk trafienia w
## `sil` jak u zwykłych symboli; części symbolu linii (krew, łzy…) pomijane.
func _draw_wild_layer(n: String, l: Control, cell: int, cs: Dictionary, a: float, c: Vector2, env: float) -> void:
	var full := grid.sym_texture(str(_play.grid[cell]) if cell < _play.grid.size() else str(cs["sym"]))
	if full == null:
		return
	if a < 0.0:
		if n == "sym":
			l.draw_texture(full, (c - full.get_size() * 0.5).round())
		return
	var target := str((cs.get("wild_to", {}) as Dictionary).get(_hit_t(cs), str(cs["sym"])))
	var has_t := not ReelWildFx.is_wild(target) and target != ""
	var st := ReelWildFx.win_state(a, has_t)
	# podświetlenie pola i błysk – te same co u zwykłych pól linii (stan symbolu linii)
	var ln := ReelWinFxSym.state(str(cs["sym"]), a, bool(cs["strong"]), Settings.reduce_motion)
	match n:
		"sym":
			_draw_tint(l, cell, ln["tint"], a, env)
			ReelWildFx.draw_win(l, c, st, full, grid.sym_texture(target) if has_t else null)
		"sil":
			ReelWildFx.draw_flash(l, c, st, full, float(ln["flash"]) * env)


## Symbol pola; `jaw` > 0 – dolna część tekstury (szczęka czaszki, od ReelWinFxSym.JAW_SPLIT) opuszczona o tyle px.
func _draw_symbol(l: Control, sym: String, c: Vector2, off: Vector2, rot: float, sc: Vector2, col: Color,
		jaw := 0.0) -> void:
	var tex := grid.sym_texture(sym)
	if tex == null:
		return
	var ts := tex.get_size()
	l.draw_set_transform(c + off, rot, sc)
	if jaw <= 0.05:
		l.draw_texture(tex, -ts * 0.5, col)
	else:
		var sy := roundf(ts.y * ReelWinFxSym.JAW_SPLIT)
		l.draw_texture_rect_region(tex, Rect2(-ts * 0.5, Vector2(ts.x, sy)), Rect2(0, 0, ts.x, sy), col)
		l.draw_texture_rect_region(tex, Rect2(-ts * 0.5 + Vector2(0, sy + jaw), Vector2(ts.x, ts.y - sy)),
			Rect2(0, sy, ts.x, ts.y - sy), col)
	l.draw_set_transform(Vector2.ZERO)


## Zabarwienie płytki trafionego pola (`tint` = [barwa, siła 0..1, od dołu]): „od dołu” (krew, ogień duszy) wypełnia
## pole z falującym brzegiem (wysokość = siła), inaczej barwi całe pole (krycie = siła).
func _draw_tint(l: Control, cell: int, tint: Array, a: float, env: float) -> void:
	var col: Color = tint[0]
	var f := clampf(float(tint[1]), 0.0, 1.0)
	if f <= 0.001:
		return
	var r := grid.cell_rect(cell)
	var k := ReelGrid.CHAMFER
	if not (tint.size() > 2 and bool(tint[2])):
		var pts := PackedVector2Array([r.position + Vector2(k, 0), r.position + Vector2(r.size.x - k, 0),
			r.position + Vector2(r.size.x, k), r.end - Vector2(0, k), r.end - Vector2(k, 0),
			r.position + Vector2(k, r.size.y), r.position + Vector2(0, r.size.y - k), r.position + Vector2(0, k)])
		l.draw_colored_polygon(pts, Color(col, f * env))
		return
	var top := r.end.y - r.size.y * minf(1.0, f * 1.4)
	if top > r.end.y - k - 4.0:
		return
	var pts2 := PackedVector2Array([r.position + Vector2(0, r.size.y - k), r.position + Vector2(k, r.size.y),
		r.end - Vector2(k, 0), r.end - Vector2(0, k)])
	var steps := 12
	for i in range(steps, -1, -1):
		var x := r.position.x + r.size.x * float(i) / float(steps)
		var w := 0.0 if Settings.reduce_motion else 3.0 * sin(float(i) * 1.3 + a * 9.0)
		pts2.append(Vector2(x, clampf(top + w, r.position.y + k, r.end.y - k - 1.0)))
	l.draw_colored_polygon(pts2, Color(col, 0.8 * env))



## Część pokazu symbolu w skali symbolu `k` (ReelGrid.sym_scale).
func _draw_part(l: Control, cmd: Dictionary, c: Vector2, env: float, k: float) -> void:
	var id: StringName = cmd["id"]
	if not UiAssets.has_file(id):
		return
	var tex := UiAssets.texture(id)
	var e := UiAssets.entry(id)
	var an: Array = e.get("anchor", [])
	var anchor := Vector2(float(an[0]), float(an[1])) if an.size() == 2 else tex.get_size() * 0.5
	var ts := tex.get_size()
	var rv := clampf(float(cmd.get("reveal", 1.0)), 0.0, 1.0)
	if rv <= 0.0:
		return
	var col: Color = cmd["col"]
	col.a *= env
	l.draw_set_transform(c + (cmd["off"] as Vector2) * k, float(cmd["rot"]), (cmd["sc"] as Vector2) * k)
	var src := Rect2(0, -float(cmd.get("scroll", 0.0)), ts.x, ts.y * rv)
	l.draw_texture_rect_region(tex, Rect2(-anchor, Vector2(ts.x, ts.y * rv)), src, col)
	l.draw_set_transform(Vector2.ZERO)


func _draw_cell_glow(l: Control, c: Vector2, a: float, big: bool, fl: float, env: float, rm: bool,
		gc: Color) -> void:
	var s := 0.55 if rm else 0.55 + 0.25 * K.heartbeat(a) + fl
	var col := Color(gc, clampf(s * env * (0.9 if big else 0.7), 0.0, 1.0))
	if UiAssets.has_file(ID_GLOW):
		var tex := UiAssets.texture(ID_GLOW)
		var sc := 1.15 if big else 1.0
		l.draw_texture_rect(tex, Rect2(c - tex.get_size() * sc * 0.5, tex.get_size() * sc), false, col)
	else:
		var r := Rect2(c - Vector2(75, 81), Vector2(150, 162))
		l.draw_texture_rect(ReelWinFxKit.soft(&"square"), r, false, col)
	if big and not rm and UiAssets.has_file(ID_RING):  # fala z pola (wariant big)
		var u := K.seg(a, 0.0, 0.35)
		if u > 0.0 and u < 1.0:
			var r := 70.0 * K.out_expo(u)
			var tex := UiAssets.texture(ID_RING)
			var sz := tex.get_size() * (r / 240.0)
			l.draw_texture_rect(tex, Rect2(c - sz * 0.5, sz), false, Color(gc, 0.9 * (1.0 - u) * env))


## Obwódka trafienia po krawędzi kamienia (ReelCellShape): `bone` w błysku, potem barwa symbolu
## (ReelWinFxSym.glow_color).
func _draw_frame(l: Control, cell: int, fl: float, env: float, gc: Color) -> void:
	ReelCellShape.draw(l, cell, ReelCellShape.Part.EDGE, Color(Pal.BONE if fl > 0.3 else gc, env))


## Rozbłysk mocnej linii (`fx_glow` rozciągnięty wzdłuż A–B) w chwili ostatniego trafienia.
func _draw_line_glow(l: Control) -> void:
	if Settings.reduce_motion or not UiAssets.has_file(ID_LGLOW):
		return
	var tex := UiAssets.texture(ID_LGLOW)
	for d in _lines:
		if not d["strong"] or not d.has("a"):
			continue
		var f := minf(1.0, 2.4 * K.punch(_t, float(d["t_last"]), 0.28, 0.07))
		if f <= 0.01:
			continue
		var a: Vector2 = d["a"]
		var b: Vector2 = d["b"]
		var ln := a.distance_to(b)
		l.draw_set_transform((a + b) * 0.5, (b - a).angle(), Vector2.ONE)
		l.draw_texture_rect(tex, Rect2(Vector2(-ln * 0.6, -80), Vector2(ln * 1.2, 160)), false, Color(Pal.BLOOD, f))
		l.draw_set_transform(Vector2.ZERO)


## Dym mocnej linii: kłęby `fx_smoke` (ash-light) unoszą się od środka linii.
func _draw_smoke(l: Control, rm: bool) -> void:
	if rm or not UiAssets.has_file(ID_SMOKE):
		return
	var tex := UiAssets.texture(ID_SMOKE)
	for d in _lines:
		if not d["strong"] or not d.has("a"):
			continue
		var tl := float(d["t_last"])
		var u := _t - tl
		if u < 0.0:
			continue
		var al := 0.9 * 0.45 * K.seg(u, 0.0, 0.2) * (1.0 - K.seg(_t, _play.end_s - 0.6, _play.end_s))
		var mid: Vector2 = ((d["a"] as Vector2) + (d["b"] as Vector2)) * 0.5
		var k := int(d["sh"]["k"])
		for i in SMOKE_N:
			var h1 := K.hash01(k * 31 + i, 1)
			var h2 := K.hash01(k * 31 + i, 2)
			var h3 := K.hash01(k * 31 + i, 3)
			var p := mid + Vector2((h1 - 0.5) * 220.0, (h2 - 0.5) * 120.0) + Vector2((h3 - 0.5) * 60.0, -25.0 - 35.0 * h2) * u
			var r := (42.0 + 42.0 * h3) * (1.0 + 0.5 * u)
			l.draw_texture_rect(tex, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(Pal.ASH_LIGHT, al))
