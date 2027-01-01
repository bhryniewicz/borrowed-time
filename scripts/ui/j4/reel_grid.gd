# ReelGrid – bębny automatu 3×3 w prawym panelu Piwnicy v6 (decyzja autora 16.12.2026: „wnęki 3×3 na stałe dla
# symboli”), wygląd i tempo wg makiety v3 (zatwierdzona 16.12.2026; mock/reels/layer.py, mock/fx/layer.py).
#
# Okno pola = wnętrze wnęki ramy (slot `reel_i` minus WIN_INSET, ścięte rogi CHAMFER – maska clip_children).
# Kolumna = jedna taśma kamiennych płytek z symbolami: płytka = wycinek ramy z okna tego samego wiersza (w spoczynku
# taśma wygląda 1:1 jak rama), między płytkami fuga. Ruch: ReelMotion (cofnięcie, rozpęd, pełna prędkość, hamowanie,
# uderzenie o zapadkę z przeskokiem), rozmycie ruchu (kopie taśmy uśrednione w czasie „migawki”), krzywizna bębna
# (schodkowe przyciemnienie góry i dołu), błysk kolumny przy zatrzymaniu. Spoczynek: pętle `idle_<sym>` animatora
# (każde pole w innym miejscu pętli), dopóki SpriteFrames się nie wczyta – statyczne `reel_sym_<sym>`.
# Pieczęć (wild) na wygranej linii pokazuje zastępowany symbol (ReelWildFx w ReelWinFx).
#
# Pokaz wygranej (ReelPlay – oś czasu z payloadu): po kolei dla każdego wpisu `wins` taśmy `win_<sym>` (tier ≥ 2:
# `win_<sym>_big`) na polach z `cells` (statyczny symbol schowany), `_over` nad wszystkimi polami, pozostałe pola
# przygaszone, efekt łączący linię (ReelFx) i cięcie, ramki pól (UI – tokeny Pal). Linie już pokazane – obwódka
# w barwie symbolu; faza sumy – trafione pola z pulsem. Napisy, baner, liczniki, dźwięk – ReelHud (sygnał `cue`).
# „Ogranicz ruch”: bez przewijania i taśm – wynik od razu, symbole statyczne, ramki bez mrugania.
# UI tylko czyta (snapshot, zdarzenie reels_spun) – nic nie losuje, nic nie liczy (pola i linie z payloadu).
class_name ReelGrid
extends Control

signal spin_started
## Całe pociągnięcie skończone (pokaz i faza sumy) – wajcha może być odblokowana.
signal play_finished
## Punkty reżyserii dla ReelHud: &"stop" {col}, &"show" {show}, &"hit" {show}, &"total" {}, &"end" {}.
signal cue(name: StringName, data: Dictionary)

const COLS := 3
const ROWS := 3
const WIN_INSET := 5.0  # okno pola = slot ramy pomniejszony o tyle
const CHAMFER := 7.0
## Symbol na kamieniu wobec pliku `reel_sym_*` (autor 29.12.2026: „trochę mniejsze”); wspólne dla postoju, ruchu,
## pokazów wygranej i startu lotu – wszyscy biorą symbol z `sym_texture` albo `draw_symbol`.
const SYM_SCALE := 0.88
## Dopasowanie pojedynczych symboli (razy SYM_SCALE): pieczęć jest szersza i pełniejsza niż reszta
## (autor 29.12.2026: „za duże”) – tu mniejsza, żeby na oko ważyła tyle samo;
## zawór 1:1, bo to ikona licznika; odcisk firmy (bonus) 1:1, żeby napis był ostry. Skala symbolu: `sym_scale`.
const SYM_FIT := {"seal": 0.85, "scrap": 1.0 / SYM_SCALE, "skull": 1.0 / SYM_SCALE}
const LAYER_SIZE := Vector2(1920, 1080)  # rozmiar warstw tylko dla prostokąta widoczności
const SEAM_HI := 2.0  # jasna faza nad płytką taśmy
const SHUTTER := 0.72  # część klatki (60 fps) „otwartej migawki” – długość rozmycia
const BLUR_FPS := 60.0
const BLUR_MAX_COPIES := 8
## krzywizna bębna: [jasność w spoczynku, w pełnym ruchu] dla pasów od krawędzi
const BANDS := [[0.84, 0.56], [0.91, 0.70], [0.96, 0.82], [1.0, 0.91]]
const BAND_H := 3.6
const SPIN_DIM := 0.16
const FLASH_GAIN := 0.075
const DIM_TILE := 0.70  # nietrafione pola w czasie pokazu
const DIM_SYM := 0.45
const ENV_IN_S := 0.12
const GLOW_PX := 2.0  # obwódka trafionego symbolu (sylwetka)
const TOTAL_PULSE_S := 0.60
const ANTIC_BLINK := 4.5  # mrugnięcia/s ramek oczekiwania na trzecią kolumnę
const FALLBACK_PULSE_S := 0.52
const SYM_FALLBACK := 64.0
const SF_ID := &"reel_win_blood"  # wpis animacji – ścieżka SpriteFrames (wspólna dla wszystkich taśm automatu)
const SILHOUETTE := preload("res://shaders/reel_silhouette.gdshader")

var spinning := false

var _rects: Array[Rect2] = []  # okna pól (układ panelu)
var _cells: Array[Control] = []
var _tapes: Array[Control] = []
var _tiles: Array[AtlasTexture] = []  # wycinki ramy z okien pól
var _row_c: Array[float] = []  # środki wierszy (y panelu)
var _symbols: Array[String] = []
var _tex: Dictionary = {}  # id → Texture2D
var _accent: Dictionary = {}  # id → Color
var _line_defs: Array = []
var _fixed: Array[Dictionary] = [{}, {}, {}]  # taśma kolumny: indeks → symbol
var _motion: Array[ReelMotion] = []
## Cofnij bęben (moc Zegarmistrza, reels_spun `respin`): kolumna kręci się wstecz (taśma w górę), reszta stoi
var _rev: Array[bool] = [false, false, false]
## kolumna respinu bieżącego pokazu (−1 – zwykły spin)
var respin_col := -1
var _play: ReelPlay
var _t := 0.0
var _extra_s := 0.0
var _spin_n := 0
var _cue_i := 0  # indeks następnego punktu reżyserii
var _cues: Array[Array] = []  # [t, name, data]
var _idle_t := 0.0
var _frames_path := ""
var _sf: SpriteFrames
var _sf_wait := false  # trwa czekanie w _sf_get
var _anim_cache: Dictionary = {}  # anim → PackedFloat32Array narastających czasów końca klatek (s)
var _glow: Control
var _glow_sym: Control
var _ui: Control  # ramki i łączniki (UI)
var _body: Control
var _over: Control


func _init() -> void:
	name = "Reels"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var frame := UiAssets.texture(&"side_panel_v6_top")
	for i in COLS * ROWS:
		var r := SidePanelSlots.rect("reel_%d" % i).grow(-WIN_INSET)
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
		tape.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # płytki i symbole to ilustracje (filter: linear)
		tape.draw.connect(_draw_tape.bind(i))
		c.add_child(tape)
		_tapes.append(tape)
		var at := AtlasTexture.new()
		at.atlas = frame
		at.region = r
		_tiles.append(at)
	for row in ROWS:
		_row_c.append(_rects[row * COLS].get_center().y)
	_glow = _layer("Glow", _draw_glow.bind(false))
	var mat := ShaderMaterial.new()
	mat.shader = SILHOUETTE
	_glow.material = mat
	_glow_sym = _layer("GlowSym", _draw_glow.bind(true))  # symbol z powrotem NAD obwódką (sylwetka jest pod nim)
	_ui = _layer("Frames", _draw_frames)
	_ui.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_body = _layer("WinBody", _draw_body)
	_over = _layer("WinOver", _draw_over)
	for c in COLS:
		_motion.append(null)
	_frames_path = "res://" + str(UiAssets.entry(SF_ID).get("spriteframes", ""))
	if _frames_path != "res://" and ResourceLoader.exists(_frames_path):
		ResourceLoader.load_threaded_request(_frames_path, "SpriteFrames")  # ~120 MB taśm – w tle, nie w _ready
	EventBus.reels_spun.connect(_on_spun)
	EventBus.life_started.connect(func(_p: Dictionary) -> void: reset_from_snapshot())
	reset_from_snapshot()


func _layer(n: String, f: Callable) -> Control:
	var l := Control.new()
	l.name = n
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	l.size = LAYER_SIZE  # prostokąt widoczności warstwy (Control o rozmiarze 0 bywa odcinany przy przesunięciu panelu)
	l.draw.connect(f)
	add_child(l)
	return l


## Siatka spoczynku ze snapshotu (`run.reels`); pusta → siatka startowa.
func reset_from_snapshot() -> void:
	var rs: Dictionary = (Run.snapshot().get("reels", {}) if Run.is_alive else {})
	_symbols.clear()
	for s: Variant in rs.get("symbols", []):
		_symbols.append(str(s))
	_line_defs = rs.get("lines", [])
	for id: String in _symbols:
		_load_sym(id)
	var g: Array = rs.get("grid", [])
	if g.size() != COLS * ROWS:
		g = _start_grid()
	_set_rest(g)
	_play = null
	spinning = false
	_redraw()


## Deterministyczna siatka startowa bez linii (jak spoczynek makiety): pole (c, r) → symbol (2c + 3r + c·r) mod n.
func _start_grid() -> Array:
	var out: Array = []
	for i in COLS * ROWS:
		var c := i % COLS
		var r := i / COLS
		out.append(_symbols[(2 * c + 3 * r + c * r + 3) % _symbols.size()] if not _symbols.is_empty() else "")
	return out


## Automat bitewny (BattleReelView): inne symbole na taśmie, siatka spoczynku `g` (pusta – startowa).
func show_symbols(ids: Array, g: Array) -> void:
	_symbols.assign(ids)
	for id: String in _symbols:
		_load_sym(id)
	_set_rest(g if g.size() == COLS * ROWS else _start_grid())
	_redraw()


## Zakręcenie do siatki `g` bez wygranych (linie i zaklęcia pokazuje BattleReelView).
func spin_to(g: Array, spin_n: int) -> void:
	_on_spun({"grid": g, "spin_n": spin_n})


func _set_rest(g: Array) -> void:
	for c in COLS:
		_motion[c] = null
		_rev[c] = false
		var f := {}
		for r in ROWS:
			f[r] = str(g[r * COLS + c])
		_fixed[c] = f


func _load_sym(id: String) -> void:
	if _tex.has(id):
		return
	var aid := CurrencySkin.icon(StringName("reel_sym_%s" % id))
	if UiAssets.has(aid):
		_tex[id] = LevelPaper.scaled(aid, Vector2i((UiAssets.texture(aid).get_size() * sym_scale(id)).round()))
	else:
		_tex[id] = UiAssets.missing(aid, Vector2i(int(SYM_FALLBACK), int(SYM_FALLBACK)))
	_accent[id] = UiAssets.token_color(aid)


func _on_spun(p: Dictionary) -> void:
	var g: Array = p.get("grid", [])
	if g.size() != COLS * ROWS:
		return
	for s: Variant in g:
		_load_sym(str(s))
	_spin_n = int(p.get("spin_n", 0))
	if _line_defs.is_empty():
		_line_defs = (Run.snapshot().get("reels", {}) as Dictionary).get("lines", []) if Run.is_alive else []
	_play = ReelPlay.from_payload(p)
	_extra_s = _play.last_stop() - ReelPlay.STOPS_S[COLS - 1]
	_t = 0.0
	respin_col = clampi(int(p.get("respin_reel", 0)), 0, COLS - 1) if bool(p.get("respin", false)) else -1
	_build_cues()
	if Settings.reduce_motion:
		_set_rest(g)
		spinning = false
	else:
		for c in COLS:
			if respin_col >= 0 and c != respin_col:  # respin: pozostałe kolumny stoją
				_motion[c] = null
				_rev[c] = false
				continue
			# respin – czas najdłuższej kolumny, ruch wstecz (wynik nad oknem: f[r + n])
			var mc := COLS - 1 if respin_col >= 0 else c
			var near := _play.near_slow and c == int(_play.near["col"])
			var m := ReelMotion.make_near(mc, _play) if near else ReelMotion.make(mc)
			_motion[c] = m
			_rev[c] = respin_col >= 0
			var sg := -1 if _rev[c] else 1
			var f := {}
			for r in ROWS:
				f[r] = str(_fixed[c].get(r, ""))  # poprzednia siatka w polach 0…2
				f[r - sg * m.n] = str(g[r * COLS + c])  # wynik – po przejechaniu n wierszy
			if near:
				_plain_edges(f, m.n, sg)
			_fixed[c] = f
		spinning = true
	spin_started.emit()
	_redraw()


## „Prawie trafione”: pola taśmy tuż przed i za wynikiem (widać je przy powolnym hamowaniu i szarpnięciu) nie udają
## symbolu bonusu – jeśli symbol jest obok linii, to dlatego, że naprawdę wypadł.
func _plain_edges(f: Dictionary, n: int, sg: int) -> void:
	var bonus := str(_play.near["sym"])
	for r: int in [-1, ROWS]:
		var k := r - sg * n
		var j := maxi(0, _symbols.find(_filler(int(_play.near["col"]), k)))
		for i in _symbols.size():
			var id := _symbols[(j + i) % _symbols.size()]
			if id != bonus:
				f[k] = id
				break


func _build_cues() -> void:
	_cues.clear()
	_cue_i = 0
	if not Settings.reduce_motion:
		for c in COLS:
			if respin_col < 0 or c == respin_col:
				_cues.append([_play.stops[COLS - 1 if respin_col >= 0 else c], &"stop", {"col": c}])
	_cues.append([_play.rest_s(), &"spun", {}])
	for sh in _play.shows:
		_cues.append([float(sh["t0"]), &"show", {"show": sh}])
		_cues.append([float(sh["t0"]) + _hit_s(sh), &"hit", {"show": sh}])
	if _play.has_wins():
		_cues.append([_play.tw0, &"total", {}])
	_cues.append([_play.end_s, &"end", {}])
	_cues.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))


## Chwila uderzenia pokazu (hit_frame taśmy) od jego startu, z przyspieszeniem przy kilku liniach.
func _hit_s(sh: Dictionary) -> float:
	var id := StringName("reel_win_%s%s" % [sh["sym"], "_big" if _big() else ""])
	var e := UiAssets.entry(id)
	var hf: Variant = e.get("hit_frame", null)
	var du: Array = e.get("durations", [])
	if hf == null or du.is_empty():
		return 0.3
	var ticks := 0.0
	for i in mini(int(hf), du.size()):
		ticks += float(du[i])
	return ticks / maxf(1.0, float(e.get("fps", 30))) / _play.strip_speed()


func _process(delta: float) -> void:
	_idle_t += delta
	if _play == null:
		if not Settings.reduce_motion and _sf_ready():
			_redraw_cells()  # pętle spoczynku
		return
	_t += delta
	while _cue_i < _cues.size() and _t >= float(_cues[_cue_i][0]):
		var cu: Array = _cues[_cue_i]
		_cue_i += 1
		_on_cue(cu[1], cu[2])
	_redraw()


func _on_cue(n: StringName, d: Dictionary) -> void:
	match n:
		&"spun":
			_finish_spin()
		&"end":
			_play = null
			spinning = false
			_redraw()
			cue.emit(n, d)
			play_finished.emit()
		_:
			cue.emit(n, d)


func _finish_spin() -> void:
	if spinning:
		var g: Array = []
		g.resize(COLS * ROWS)
		for c in COLS:
			var nrows := _shift(c)
			for r in ROWS:
				g[r * COLS + c] = _fixed[c].get(r - nrows, "")
		_set_rest(g)
	spinning = false
	if _play.has_wins():
		_sf_get()  # taśmy potrzebne za WIN_DELAY_S – dociągnięcie, gdy wątek jeszcze ładuje


func _redraw() -> void:
	_redraw_cells()
	_glow.queue_redraw()
	_glow_sym.queue_redraw()
	_ui.queue_redraw()
	_body.queue_redraw()
	_over.queue_redraw()


func _redraw_cells() -> void:
	for t in _tapes:
		t.queue_redraw()


# --- SpriteFrames (leniwie, w tle) ---

## Zwolnienie węzła przed pierwszym pokazem: wczytanie w tle trzeba odebrać (inaczej żeton ResourceLoader zostaje –
## wyciek przy wyjściu).
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _sf == null and _frames_path != "res://":
		var st := ResourceLoader.load_threaded_get_status(_frames_path)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS or st == ResourceLoader.THREAD_LOAD_LOADED:
			ResourceLoader.load_threaded_get(_frames_path)


func _sf_ready() -> bool:
	if _sf != null:
		return true
	if _sf_wait or _frames_path == "res://":
		return false
	if ResourceLoader.load_threaded_get_status(_frames_path) == ResourceLoader.THREAD_LOAD_LOADED:
		_sf = ResourceLoader.load_threaded_get(_frames_path) as SpriteFrames
	return _sf != null


## Czekający load_threaded_get opróżnia kolejkę wywołań odroczonych, więc w jego środku mogą się narysować taśmy
## (_draw_tape → _sf_ready). Odbiór tego samego pliku stamtąd zwalniał żeton, na którym stoi zewnętrzne wywołanie –
## awaria silnika (sygnał 11). `_sf_wait`: do końca czekania taśm „jeszcze nie ma”.
func _sf_get() -> SpriteFrames:
	if _sf == null and not _sf_wait and _frames_path != "res://":
		var st := ResourceLoader.load_threaded_get_status(_frames_path)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS or st == ResourceLoader.THREAD_LOAD_LOADED:
			_sf_wait = true
			_sf = ResourceLoader.load_threaded_get(_frames_path) as SpriteFrames
			_sf_wait = false
		elif ResourceLoader.exists(_frames_path):
			_sf = load(_frames_path) as SpriteFrames
	return _sf


## Narastające czasy końca klatek animacji (s, prędkość 1).
func _ends(anim: StringName) -> PackedFloat32Array:
	if _anim_cache.has(anim):
		return _anim_cache[anim]
	var out := PackedFloat32Array()
	if _sf != null and _sf.has_animation(anim):
		var fps := maxf(1.0, _sf.get_animation_speed(anim))
		var acc := 0.0
		for i in _sf.get_frame_count(anim):
			acc += _sf.get_frame_duration(anim, i) / fps
			out.append(acc)
	_anim_cache[anim] = out
	return out


## Klatka animacji jednorazowej w chwili `t` (s) – po końcu ostatnia.
func _frame_at(anim: StringName, t: float) -> Texture2D:
	var e := _ends(anim)
	if e.is_empty():
		return null
	var i := e.bsearch(t, false)
	return _sf.get_frame_texture(anim, mini(i, e.size() - 1))


## Klatka pętli spoczynku pola `cell` (każde pole w innym miejscu pętli – stała faza z indeksu pola).
func _idle_frame(sym: String, cell: int) -> Texture2D:
	if Settings.reduce_motion or not _sf_ready():
		return null
	var anim := StringName("idle_%s" % CurrencySkin.look(sym))
	var e := _ends(anim)
	if e.is_empty():
		return null
	var period := e[e.size() - 1]
	var ph := fposmod(float(cell) * 0.618034 + float(cell * cell) * 0.137, 1.0) * period
	return _frame_at(anim, fposmod(_idle_t + ph, period))


# --- stan pokazu ---

func _big() -> bool:
	return _play != null and _play.tier >= 2


## Obwiednia pokazu 0..1 (4 schodki): narasta na starcie, gaśnie na końcu.
func _env() -> float:
	if _play == null or not _play.has_wins():
		return 0.0
	var t0 := float(_play.shows[0]["t0"])
	var e := 0.0
	if _t >= t0:
		e = minf(1.0, (_t - t0) / ENV_IN_S)
		e = minf(e, maxf(0.0, (_play.end_s - _t) / ReelPlay.FADE_S))
	return e if ReelWinFx.owns(_play) else ceilf(e * 4.0) / 4.0  # wygrane v2 – gładko


## Tryb pola: &"other" / &"waiting" / &"active" / &"done" / &"total" + pokaz.
func _mode(cell: int) -> Array:
	if _play == null or not _play.has_wins() or _t < float(_play.shows[0]["t0"]):
		return [&"none", {}]
	var best: StringName = &"other"
	var best_sh := {}
	var rank := {&"other": 0, &"waiting": 1, &"done": 2, &"total": 2, &"active": 3}
	for sh in _play.shows:
		if not (sh["cells"] as Array).has(cell):
			continue
		var m: StringName = &"waiting"
		if _t >= _play.tw0:
			m = &"total"
		elif _t >= float(sh["t1"]):
			m = &"done"
		elif _t >= float(sh["t0"]):
			m = &"active"
		if int(rank[m]) > int(rank[best]):
			best = m
			best_sh = sh
	return [best, best_sh]


## Kończy bieżące pociągnięcie od razu (sonda filmu: przewinięcie pociągnięć bez pokazu; pominięcie pokazu wajchą).
func skip_play() -> void:
	if _play == null:
		return
	_t = _play.end_s
	while _cue_i < _cues.size():
		var cu: Array = _cues[_cue_i]
		_cue_i += 1
		if cu[1] == &"spun" or cu[1] == &"end":  # bez pokazów i ich dźwięków
			_on_cue(cu[1], cu[2])


## Pokaz zwykłej wygranej, który wolno przerwać pociągnięciem (autor 18.12.2026: „można dalej kręcić wajchą, bo to
## gra o czasie”): bębny stoją, a po pokazie nie czeka decyzja ani zmiana trybu – bez Ocalonego (papirusy), wejścia
## w bonus, spinu bonusowego i Wielkiego Strzału. Nagrody są już w stanie gry – przerwanie (skip_play) tylko zdejmuje
## wstrzymanie liczników (ReelHud na `end`).
func skippable() -> bool:
	if _play == null or spinning or not _play.has_wins() or _play.big_shot:
		return false
	var p := _play.payload
	return _t >= _play.rest_s() and str(p.get("mode", "normal")) != "bonus" \
		and not bool(p.get("bonus_triggered", false)) and int(p.get("survivor_pending", 0)) <= 0


func accent(sym: String) -> Color:
	return _accent.get(sym, Pal.BONE)


## Symbol widoczny w polu `i` (kolumna stoi).
func symbol_at(i: int) -> String:
	return _cell_sym(i)


## Symbol stojącego pola `i` na cudzej warstwie, środkiem w `at` (nad poświatą zaklęcia i kopiami w locie).
func draw_symbol(ci: CanvasItem, i: int, at: Vector2) -> void:
	var id := _cell_sym(i)
	if not _tex.has(id):
		return
	var idle := _idle_frame(id, i)
	if idle != null:
		_draw_idle(ci, idle, id, at)
		return
	var tex := _tex[id] as Texture2D
	ci.draw_texture(tex, (at - tex.get_size() * 0.5).round())


## Klatka taśmy `reel_win_<sym>[_big][_over]` w chwili `t` (s) na cudzej warstwie, środkiem w `at` – pokaz wygranej
## v2 (ReelWinFx). Fałsz: taśm jeszcze nie ma – rysuje się zwykły symbol.
func draw_win_tape(ci: CanvasItem, sym: String, big: bool, over: bool, t: float, at: Vector2,
		col := Color.WHITE) -> bool:
	if not _sf_ready():
		return false
	var anim := StringName("win_%s%s%s" % [sym, "_big" if big else "", "_over" if over else ""])
	var tex := _frame_at(anim, t)
	if tex == null:
		return false
	var k := sym_scale(sym)
	var anchor := _anchor_of(StringName("reel_" + String(anim))) * k
	ci.draw_texture_rect(tex, Rect2((at - anchor).round(), tex.get_size() * k), false, col)
	return true


func _draw_idle(ci: CanvasItem, idle: Texture2D, id: String, at: Vector2) -> void:
	var k := sym_scale(id)
	var anchor := _anchor_of(StringName("reel_idle_%s" % id)) * k
	ci.draw_texture_rect(idle, Rect2((at - anchor).round(), idle.get_size() * k), false)


## Skala symbolu na kamieniu wobec pliku – jedna dla postoju, ruchu, pokazu wygranej i startu lotu.
static func sym_scale(sym: String) -> float:
	return SYM_SCALE * float(SYM_FIT.get(sym, 1.0))


## Symbol w rozmiarze z kamienia (`sym_scale`).
func sym_texture(sym: String) -> Texture2D:
	_load_sym(sym)
	return _tex[sym]


## Bieżące pociągnięcie (null – spoczynek) i czas od zdarzenia – dla ReelHud.
func play() -> ReelPlay:
	return _play


func play_time() -> float:
	return _t


## Ostatni bęben ostatniego pociągnięcia staje później o tyle s („prawie trafione”; także po końcu pokazu).
func extra_s() -> float:
	return _extra_s


func busy() -> bool:
	return _play != null


func cell_center(i: int) -> Vector2:
	return _rects[i].get_center()


func cell_rect(i: int) -> Rect2:
	return _rects[i]


## Płytka ramy pola `i` (wygrane v2: ReelWinFx kładzie ją na poświatę, żeby świeciło tylko wokół pola).
func tile(i: int) -> Texture2D:
	return _tiles[i]


# --- rysowanie ---

func _draw_mask(c: Control) -> void:
	var w := c.size.x
	var h := c.size.y
	var k := CHAMFER
	c.draw_colored_polygon(PackedVector2Array([Vector2(k, 0), Vector2(w - k, 0), Vector2(w, k), Vector2(w, h - k),
		Vector2(w - k, h), Vector2(k, h), Vector2(0, h - k), Vector2(0, k)]), Pal.INK)


## Pozycja na taśmie (wiersze; 0,1,2 = środki okien) → y panelu, poza zakresem ekstrapolacja.
func _ymap(p: float) -> float:
	if p <= 1.0:
		return _row_c[0] + p * (_row_c[1] - _row_c[0])
	return _row_c[1] + (p - 1.0) * (_row_c[2] - _row_c[1])


func _sym(c: int, k: int) -> String:
	var f: Dictionary = _fixed[c]
	if f.has(k):
		return str(f[k])
	return _filler(c, k)


## Symbol taśmy między poprzednim a nowym wynikiem (stały wzór, bez losowania).
func _filler(c: int, k: int) -> String:
	if _symbols.is_empty():
		return ""
	return _symbols[posmod(k * 7 + c * 5 + _spin_n * 3, _symbols.size())]


## Symbol widoczny w oknie pola `i`, gdy jego kolumna stoi (po spinie taśma przesunięta o n wierszy).
func _cell_sym(i: int) -> String:
	var c := i % COLS
	return _sym(c, i / COLS - _shift(c))


## Przesunięcie taśmy kolumny po spinie (wiersze; respin wstecz – ujemne).
func _shift(c: int) -> int:
	if _motion[c] == null:
		return 0
	return -_motion[c].n if _rev[c] else _motion[c].n


## Ruch kolumny `c` w bieżącym pokazie (null – stoi); dla efektów mocy (zegar respinu).
func motion_of(c: int) -> ReelMotion:
	return _motion[c] if _play != null else null


## Okno kolumny `c` (suma pól trzech wierszy, układ panelu).
func column_rect(c: int) -> Rect2:
	var r := _rects[c]
	for row in range(1, ROWS):
		r = r.merge(_rects[row * COLS + c])
	return r


func _draw_tape(i: int) -> void:
	var tape := _tapes[i]
	var c := i % COLS
	var r := i / COLS
	var m := _motion[c]
	var u := m.offset(_t) if m != null and _play != null else 0.0
	if _rev[c]:
		u = -u
	var v := absf(m.speed(_t)) if m != null and _play != null else 0.0
	var speed := minf(1.0, v / ReelPlay.VREF)
	var origin := _rects[i].position
	var moving := v > 0.0 or (m != null and _play != null and not m.done(_t))
	tape.draw_rect(Rect2(Vector2.ZERO, tape.size), Pal.VOID)
	if not moving:
		_draw_rest_cell(tape, i)
	else:
		var blur := v * (_row_c[1] - _row_c[0]) / BLUR_FPS * SHUTTER
		var n := clampi(ceili(blur / 2.0), 1, BLUR_MAX_COPIES)
		for j in n:
			var dy := blur * ((float(j) + 0.5) / float(n) - 0.5) if n > 1 else 0.0
			_draw_items(tape, c, r, u, origin, dy, 1.0 / float(j + 1))
	# krzywizna bębna – schodkowe przyciemnienie przy krawędziach
	for b in BANDS.size():
		var f := lerpf(float(BANDS[b][0]), float(BANDS[b][1]), speed)
		if f >= 1.0:
			continue
		var col := Color(Pal.VOID_DEEP, 1.0 - f)
		tape.draw_rect(Rect2(0, b * BAND_H, tape.size.x, BAND_H), col)
		tape.draw_rect(Rect2(0, tape.size.y - (b + 1) * BAND_H, tape.size.x, BAND_H), col)
	if speed > 0.0:
		tape.draw_rect(Rect2(Vector2.ZERO, tape.size), Color(Pal.VOID_DEEP, SPIN_DIM * speed))
	if m != null and _play != null:
		var d := _t - m.t1
		if d >= 0.0 and d < ReelPlay.FLASH_S:
			var fl := 1.0 - floorf(d / ReelPlay.FLASH_S * 3.0) / 3.0
			tape.draw_rect(Rect2(Vector2.ZERO, tape.size), Color(Pal.BONE, FLASH_GAIN * fl))


## Płytki i symbole taśmy kolumny `c` widziane przez okno wiersza `r` (przesunięcie `u`, rozmycie `dy`, alfa).
func _draw_items(tape: Control, c: int, r: int, u: float, origin: Vector2, dy: float, alpha: float) -> void:
	var k0 := floori(float(r) - u) - 1
	for k in range(k0, k0 + 4):
		var y := _ymap(float(k) + u) - origin.y + dy
		var tile := _tiles[posmod(k, ROWS) * COLS + c]
		var ts := tile.region.size
		var top := y - ts.y * 0.5
		if top > tape.size.y or top + ts.y < 0.0:
			continue
		tape.draw_rect(Rect2(0, top - SEAM_HI - 1.0, ts.x, SEAM_HI), Color(Pal.ASH_LIGHT, alpha))
		tape.draw_texture_rect(tile, Rect2(Vector2(0, top), ts), false, Color(Color.WHITE, alpha))
		var id := _sym(c, k)
		if _tex.has(id):
			var tex := _tex[id] as Texture2D
			tape.draw_texture(tex, (Vector2(ts.x * 0.5, y) - tex.get_size() * 0.5).round(), Color(Color.WHITE, alpha))


## Pole w spoczynku / w czasie pokazu: płytka ramy, symbol wg trybu pokazu (taśma pokazu rysuje swój symbol sama).
func _draw_rest_cell(tape: Control, i: int) -> void:
	var tile := _tiles[i]
	tape.draw_texture(tile, Vector2.ZERO)
	var id := _cell_sym(i)
	if not _tex.has(id):
		return
	var mid := _rects[i].size * 0.5
	var mo: Array = _mode(i)
	var mode: StringName = mo[0]
	var env := _env()
	var mod := Color.WHITE
	if mode == &"other":
		tape.draw_rect(Rect2(Vector2.ZERO, tape.size), Color(Pal.VOID_DEEP, (1.0 - DIM_TILE) * env))
		mod = Color.WHITE.darkened((1.0 - DIM_SYM) * env)
	elif mode != &"none" and mode != &"waiting" and ReelWinFx.owns(_play):
		return  # wygrane v2: trafiony symbol rysuje ReelWinFx (uderzenie, puls, pokaz symbolu)
	elif mode == &"active":
		if _sf != null and not Settings.reduce_motion:
			return  # symbol rysuje taśma pokazu (_draw_body)
	var tex := _tex[id] as Texture2D
	var scale := 1.0
	if mode == &"total" and not Settings.reduce_motion:
		scale += 0.06 * _total_pulse(i)
	elif mode == &"active" and not Settings.reduce_motion:  # zapas bez taśm: puls symbolu
		var ph := (_t - float(mo[1]["t0"])) / FALLBACK_PULSE_S
		scale += 0.15 * roundf(maxf(0.0, sin(TAU * ph)) * 5.0) / 5.0
	var idle := _idle_frame(id, i) if mode == &"none" else null
	if idle != null:
		_draw_idle(tape, idle, id, mid)
		return
	var sz := tex.get_size() * scale
	tape.draw_texture_rect(tex, Rect2((mid - sz * 0.5).round(), sz), false, mod)


func _total_pulse(cell: int) -> float:
	var pos := 0
	for sh in _play.shows:
		var idx := (sh["cells"] as Array).find(cell)
		if idx >= 0:
			pos = idx
	var ph := (_t - _play.tw0 - 0.05 * pos) / TOTAL_PULSE_S
	return roundf(maxf(0.0, sin(TAU * ph)) * 4.0) / 4.0 if ph > 0.0 else 0.0


func _anchor_of(id: StringName) -> Vector2:
	var a: Array = UiAssets.entry(id).get("anchor", [210.0, 210.0])
	return Vector2(float(a[0]), float(a[1]))


## Obwódka (sylwetka w barwie symbolu) pól już pokazanych i w fazie sumy; `sym` – sam symbol nad obwódką.
func _draw_glow(sym: bool) -> void:
	if _play == null or not _play.has_wins() or ReelWinFx.owns(_play):
		return
	var env := _env()
	for i in COLS * ROWS:
		var mo: Array = _mode(i)
		if mo[0] != &"done" and mo[0] != &"total":
			continue
		var id := _cell_sym(i)
		var tex := _tex.get(id) as Texture2D
		if tex == null:
			continue
		var pulse := _total_pulse(i) if not Settings.reduce_motion else 0.0
		var a := env * (0.9 if mo[0] == &"done" else 0.65 + 0.35 * pulse)
		var col := Color(ReelFx.lit(accent(str(mo[1]["sym"]))), a)
		var sc := 1.0 + (0.06 * _total_pulse(i) if mo[0] == &"total" and not Settings.reduce_motion else 0.0)
		var sz := tex.get_size() * sc
		var p := (_rects[i].get_center() - sz * 0.5).round()
		if sym:
			_glow_sym.draw_texture_rect(tex, Rect2(p, sz), false)
			continue
		for o: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(-1, -1), Vector2(1, 1),
				Vector2(-1, 1), Vector2(1, -1)]:
			_glow.draw_texture_rect(tex, Rect2(p + o * GLOW_PX, sz), false, col)


## Obwódki pól po krawędzi kamienia (UI, tokeny Pal; ReelCellShape): oczekiwanie na 3. kolumnę,
## trafione pola trwającego pokazu, łączniki w szczelinach.
func _draw_frames() -> void:
	if _play == null:
		return
	_draw_anticipation()
	if not _play.has_wins() or ReelWinFx.owns(_play):
		return
	var sh := _play.show_at(_t)
	var env := _env()
	if env <= 0.0:
		return
	if not sh.is_empty():
		var tau := _t - float(sh["t0"])
		var blink := Settings.reduce_motion or int(tau / 0.12) % 2 == 0
		var col := Pal.BONE if blink else Pal.BONE_SHADE
		if tau < 0.13 and not Settings.reduce_motion:  # błysk na trafionych polach
			var a := 0.5 if tau < 0.05 else (0.28 if tau < 0.09 else 0.12)
			for c: int in sh["cells"]:
				ReelCellShape.draw(_ui, c, ReelCellShape.Part.FILL, Color(Pal.BONE, a))
		if int(sh["line"]) >= 0:
			_connectors(sh["cells"], col)
		for c: int in sh["cells"]:
			_frame(c, col, _big())
	elif _t >= _play.tw0:
		var left := _play.end_s - _t
		if left > 0.3 or Settings.reduce_motion or int(_t * 30.0) % 2 == 0:
			for s in _play.shows:
				for c: int in s["cells"]:
					_frame(c, Pal.BONE_SHADE if _play.tier <= 1 else Pal.BONE, false)
	elif _play.shows.size() > 1:
		for s in _play.shows:  # linie czekające na kolejny pokaz – cienka ramka
			if _t >= float(s["t1"]):
				for c: int in s["cells"]:
					_frame(c, Pal.FLESH_DARK, false)


func _frame(c: int, col: Color, double: bool) -> void:
	ReelCellShape.frame(_ui, c, col, double)


## Łączniki w szczelinach między kolejnymi polami linii (nie zasłaniają symboli).
func _connectors(cells: Array, col: Color) -> void:
	for j in cells.size() - 1:
		var a := _rects[int(cells[j])]
		var b := _rects[int(cells[j + 1])]
		var p0 := a.get_center()
		var p1 := b.get_center()
		var dir := (p1 - p0).normalized()
		# punkty wyjścia z okien wzdłuż kierunku
		var e0 := p0 + dir * _exit(a, dir)
		var e1 := p1 - dir * _exit(b, -dir)
		_ui.draw_line(e0, e1, Pal.INK, 7.0)
		_ui.draw_line(e0, e1, col, 3.0)


static func _exit(r: Rect2, dir: Vector2) -> float:
	var hx := r.size.x * 0.5 / maxf(absf(dir.x), 0.001)
	var hy := r.size.y * 0.5 / maxf(absf(dir.y), 0.001)
	return minf(hx, hy) + 2.0


## Oczekiwanie: dwie pierwsze kolumny zgodne na linii – pole trzeciej kolumny mruga coraz szybciej do zatrzymania.
func _draw_anticipation() -> void:
	if Settings.reduce_motion or _line_defs.is_empty() or respin_col >= 0 or _play.near_slow:  # near – ReelNearMiss
		return
	if BattleReelSystem.active() and BattleReelSystem.collects():  # zbieranie do komór – linie się nie liczą
		return
	var t0 := ReelPlay.STOPS_S[1] + 0.06
	var t1 := _play.last_stop()
	if _t < t0 or _t >= t1:
		return
	var g: Array = _play.grid
	var u := (_t - t0) / (t1 - t0)
	var ph := (_t - t0) * (ANTIC_BLINK + 2.0 * u) + 6.0 * u * u * (t1 - t0)
	var on := (ph - floorf(ph)) < 0.55
	for ln: Variant in _line_defs:
		var l := ln as Array
		# tylko linie przez trzy różne kolumny (pionowa linia nie czeka na trzeci bęben)
		if l.size() != 3 or int(l[0]) % COLS == int(l[1]) % COLS or int(l[1]) % COLS == int(l[2]) % COLS \
				or int(l[0]) % COLS == int(l[2]) % COLS or not _same(str(g[int(l[0])]), str(g[int(l[1])])):
			continue
		_frame(int(l[2]), Pal.BONE if on else Pal.FLESH_DARK, false)
		for q in 2:
			_frame(int(l[q]), Pal.BONE_SHADE if on else Pal.FLESH_DARK, false)


## Dwa symbole „zgodne” dla ramki oczekiwania (Pieczęć nie zastępuje symbolu bonusu) – tylko wygląd,
## wynik linii liczy system.
static func _same(a: String, b: String) -> bool:
	return ReelWildFx.fits(a, b)


## Taśmy pokazu: `win_<sym>[_big]` na polach trwającego pokazu.
func _draw_body() -> void:
	var sh := _play.show_at(_t) if _play != null else {}
	if sh.is_empty() or Settings.reduce_motion or _sf == null or ReelWinFx.owns(_play):
		return
	var anim := StringName("win_%s%s" % [CurrencySkin.look(str(sh["sym"])), "_big" if _big() else ""])
	var tex := _frame_at(anim, (_t - float(sh["t0"])) * _play.strip_speed())
	if tex == null:
		return
	var k := sym_scale(str(sh["sym"]))
	var anchor := _anchor_of(StringName("reel_" + String(anim))) * k
	for c: int in sh["cells"]:
		_body.draw_texture_rect(tex, Rect2((_rects[c].get_center() - anchor).round(), tex.get_size() * k), false)


## Nakładki `_over`, efekt łączący linię i cięcie (nad wszystkimi polami).
func _draw_over() -> void:
	var sh := _play.show_at(_t) if _play != null else {}
	if sh.is_empty() or ReelWinFx.owns(_play):
		return
	var tau := _t - float(sh["t0"])
	var pts: Array[Vector2] = []
	for c: int in sh["cells"]:
		pts.append(_rects[c].get_center())
	var acc := accent(str(sh["sym"]))
	if Settings.reduce_motion:
		return
	ReelFx.draw_line_fx(_over, CurrencySkin.look(str(sh["sym"])), pts, int(sh["line"]), tau, _play.show_s, acc, _big())
	if _sf != null:
		var anim := StringName("win_%s%s_over" % [CurrencySkin.look(str(sh["sym"])), "_big" if _big() else ""])
		var tex := _frame_at(anim, tau * _play.strip_speed())
		if tex != null:
			var k := sym_scale(str(sh["sym"]))
			var anchor := _anchor_of(StringName("reel_" + String(anim))) * k
			for c: int in sh["cells"]:
				_over.draw_texture_rect(tex, Rect2((_rects[c].get_center() - anchor).round(), tex.get_size() * k), false)
	if int(sh["line"]) >= 0:
		ReelFx.draw_slash(_over, pts, tau, acc, _big())


## Prostokąt siatki (układ panelu).
func grid_rect() -> Rect2:
	var out := _rects[0]
	for r in _rects:
		out = out.merge(r)
	return out
