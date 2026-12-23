# ReelNearMiss – „prawie trafione” automatu (decyzja autora 23.12.2026: „na pewno zaimplementuj do bonusu”).
# WYŁĄCZNIE POKAZ: wynik pociągnięcia jest znany z payloadu `reels_spun`, losowania i szans nic tu nie zmienia.
#
# Warunek (find): na linii brakuje dokładnie jednego symbolu bonusu (`reels.bonus.triggers.sym_line`) do progu (= liczba
# pól linii), a brakujące pole leży na ostatnim kręcącym się bębnie (zwykły spin – prawy, Cofnij bęben – cofany).
# Linie, bębny i symbol są z danych – inna liczba symbolów w progu nie wymaga zmian. Bonus trafiony już na stojących
# bębnach (pionowa linia) = nie ma na co czekać.
#
# Przebieg (s od zdarzenia; ReelPlay.stops): po zatrzymaniu przedostatniego bębna ostatni kręci się EXTRA_S dłużej
# i hamuje przez DEC_S (ReelMotion – coraz wolniej); stojące symbole bonusu pulsują, panel wokół bębnów i pozostałe
# pola przygasają, oczy czaszki ramy zapalają się coraz mocniej, zwykły szum bębnów cichnie, a każdy wiersz taśmy
# = tyknięcie. Trafienie: mocny błysk linii i okna → fanfara bonusu (ReelBigShot). Pudło: szarpnięcie bębna
# (ReelMotion.jerk; gdy symbol bonusu NAPRAWDĘ stoi pole obok – wychyla się w stronę linii) i poświata gaśnie w SIGH_S.
# Widać tylko prawdziwy wynik; dociągnięte pola taśmy tuż obok wyniku nigdy nie udają symbolu bonusu (ReelGrid).
# Panel nie zdradza wyniku (`secret`, decyzja autora 23.12.2026): od pociągnięcia do końca pokazu KAŻDEGO spinu koszt
# wajchy, zakładki i ładunek mocy klasy stoją jak przed nim (grupa węzłów SECRET_GROUP dostaje na końcu `refresh`).
# „Ogranicz ruch”: bez wydłużenia, przygaszenia i dźwięku – samo podświetlenie symboli przez RM_S.
class_name ReelNearMiss
extends Control

# --- czasy (prezentacja, s) ---
## o tyle później staje ostatni bęben
const EXTRA_S := 1.5
## hamowanie ostatniego bębna (od niemal pełnej prędkości) i prędkość w chwili zatrzymania (wiersze/s)
const DEC_S := 1.70
const V_END := 1.1
const DEC_KEYS := 14  # odcinki krzywej hamowania
const DEC_POW := 2.0
## pudło: ustanie bębna z szarpnięciem = gaśnięcie poświaty
const SIGH_S := 0.36
const JERK := 0.10  # szarpnięcie wstecz (wiersze)
const JERK_PASSED := 0.20  # symbol przejechał o jedno pole – bęben próbuje się cofnąć
const OVER_SHORT := 0.30  # symbolowi zabrakło jednego pola – bęben wychyla się w jego stronę
const LEAD_S := 0.06  # od zatrzymania przedostatniego bębna do zapalenia symboli
const RESPIN_LEAD_S := 0.30  # Cofnij bęben: pozostałe bębny już stoją
const IN_S := 0.22
const HIT_FLASH_S := 0.34
const HIT_HOLD_S := 0.45
const RM_S := 0.60
# --- wygląd ---
const DIM_PANEL := 0.42  # przygaszenie panelu wokół bębnów
const DIM_CELL := 0.55  # przygaszenie stojących pól bez symbolu bonusu
const PULSE_HZ := Vector2(1.8, 4.2)  # tętno symboli: początek → koniec
const PULSE_SCALE := 0.07
const GLOW_PX := 3.0
const WAVE_LAG := 0.22  # trafienie: opóźnienie błysku szczeliny na każde pole odległości od linii (część błysku)
const EYE_RAYS: Array[float] = [-1.1, -0.4, 0.35, 1.05]
const DIM_BOTTOM := 610.0  # od tej wysokości (px panelu) przygaszenie zanika – timer czytelny, zasoby i zakładki bez
const DIM_FADE := 110.0
# --- dźwięk (istniejące pliki; docelowo własny dźwięk napięcia) ---
const SND_SPIN := "reel_spin"
const SND_TICK := "tick"
const SND_SIGH := "folder_locked"
const SND_STOP_TENSE := "reel_stop_tense"  # uderzenie w SND_STOP_LEAD_S pliku (tools/audio/gen_reel_sfx.py)
const SND_MISS := "reel_near_miss"
const HUSH_AFTER_S := 0.24  # szum bębnów cichnie tyle po zatrzymaniu przedostatniego
const SND_STOP_FILE_S := 1.80  # stuk trzeciego bębna w pliku reel_spin
const SND_STOP_LEAD_S := 0.08
const TICK_PITCH := Vector2(0.72, 1.35)
const TICK_DB := Vector2(-6.0, 5.0)
const SIGH_PITCH := 0.72
const SIGH_DB := -5.0

const SECRET_GROUP: StringName = &"reel_secret"
const SILHOUETTE := preload("res://shaders/reel_silhouette.gdshader")

## Trwa pokaz pociągnięcia – UI nie zdradza wyniku (HourglassNiche, PanelCrest, PanelTabs). Tylko wygląd: stan gry
## bez zmian. „Ogranicz ruch”: wynik widać od razu, więc nic nie jest ukrywane.
static var secret := false

var grid: ReelGrid
var sfx: ReelSfx

var _play: ReelPlay
var _t := 0.0
var _phase := 0.0  # tętno (obroty)
var _row := 0  # ostatni wiersz taśmy z tyknięciem
var _done: Dictionary = {}
var _layers: Array[Control] = []


# --- warunek (bez węzłów – testy) ---

## „Brakuje jednego do progu”: {sym, col, have (stojące symbole bonusu), targets (brakujące pola), hit} albo {}.
## `g` – siatka wyniku, `lines` – listy pól, `last_col` – bęben, który staje ostatni.
static func find(g: Array, lines: Array, sym: String, cols: int, last_col: int) -> Dictionary:
	if sym == "" or cols <= 0 or g.is_empty():
		return {}
	var have: Array[int] = []
	var targets: Array[int] = []
	for l: Variant in lines:
		var line := l as Array
		var got: Array[int] = []
		var open: Array[int] = []
		for c: Variant in line:
			var i := int(c)
			if i < 0 or i >= g.size():
				continue
			if i % cols == last_col:
				open.append(i)
			elif str(g[i]) == sym:
				got.append(i)
		var missing := line.size() - got.size()
		if missing == 0 and not line.is_empty():
			return {}  # bonus już stoi
		if missing != 1 or open.size() != 1:
			continue
		for i in got:
			if not have.has(i):
				have.append(i)
		if not targets.has(open[0]):
			targets.append(open[0])
	if targets.is_empty():
		return {}
	var hit := targets.any(func(i: int) -> bool: return str(g[i]) == sym)
	return {"sym": sym, "col": last_col, "have": have, "targets": targets, "hit": hit}


## „Prawie trafione” w payloadzie `reels_spun` ({} – nie zachodzi / spin bonusowy / bonus wyłączony). `near` – czy
## przy pudle symbol bonusu naprawdę stoi pole obok brakującego: 1 = zabrakło jednego pola, −1 = przejechał, 0 = nie.
static func from_payload(p: Dictionary) -> Dictionary:
	if str(p.get("mode", ReelSystem.MODE_NORMAL)) == ReelSystem.MODE_BONUS or ReelSystem.bonus_spins_cfg() <= 0:
		return {}
	var g: Array = p.get("grid", [])
	var cols := ReelSystem.cols()
	if g.size() != cols * ReelSystem.rows():
		return {}
	var back := bool(p.get("respin", false))
	var last := clampi(int(p.get("respin_reel", 0)), 0, cols - 1) if back else cols - 1
	var out := find(g, ReelSystem.line_defs(), ReelSystem.bonus_trigger_sym(), cols, last)
	if out.is_empty():
		return out
	var side := 0
	if not bool(out["hit"]):
		for i: int in out["targets"]:
			var before := i - cols if not back else i + cols  # pole, z którego taśma dojechałaby do brakującego
			var after := i + cols if not back else i - cols
			if after >= 0 and after < g.size() and str(g[after]) == str(out["sym"]) and side == 0:
				side = -1
			if before >= 0 and before < g.size() and str(g[before]) == str(out["sym"]):
				side = 1
	out["near"] = side
	return out


# --- węzeł ---

func _init() -> void:
	name = "ReelNearMiss"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var sil := ShaderMaterial.new()
	sil.shader = SILHOUETTE
	_layer("Dim", _draw_dim, null)
	_layer("Light", _draw_light, add)
	_layer("Sil", _draw_symbols.bind(true), sil)
	_layer("Sym", _draw_symbols.bind(false), null)
	_layer("Ui", _draw_ui, null)
	_layer("Flash", _draw_flash, add)
	_show(false)
	if grid != null:
		grid.spin_started.connect(_on_spin)
		grid.play_finished.connect(_set_secret.bind(false))
	EventBus.life_started.connect(func(_p: Dictionary) -> void:
		_end()
		_set_secret(false))


func _exit_tree() -> void:
	secret = false


func _layer(n: String, f: Callable, mat: Material) -> void:
	var l := Control.new()
	l.name = n
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size = ReelGrid.LAYER_SIZE
	l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	l.material = mat
	l.draw.connect(f.bind(l) if n != "Sil" and n != "Sym" else f)
	add_child(l)
	_layers.append(l)


func _show(on: bool) -> void:
	for l in _layers:
		l.visible = on


func _on_spin() -> void:
	_end()
	_set_secret(not Settings.reduce_motion)
	var p := grid.play()
	if p == null or p.near.is_empty():
		return
	_play = p
	_t = 0.0
	_phase = 0.0
	_row = 0
	_done.clear()
	_show(true)


func _end() -> void:
	_play = null
	_show(false)


func _set_secret(on: bool) -> void:
	if secret == on:
		return
	secret = on
	if is_inside_tree():
		get_tree().call_group(SECRET_GROUP, &"refresh")


func _process(delta: float) -> void:
	if secret and not grid.busy():
		_set_secret(false)
	if _play == null:
		return
	if grid.play() != _play:
		_end()
		return
	_t = grid.play_time()
	_phase += delta * lerpf(PULSE_HZ.x, PULSE_HZ.y, tension())
	if _play.near_slow:
		_sound()
	for l in _layers:
		l.queue_redraw()


func _stop() -> float:
	return _play.last_stop()


func _start() -> float:
	if grid.respin_col >= 0:
		return RESPIN_LEAD_S
	return _play.stops[_play.stops.size() - 2] + LEAD_S


## Narastanie napięcia 0..1 od zapalenia symboli do zatrzymania ostatniego bębna.
func tension() -> float:
	if _play == null:
		return 0.0
	return clampf((_t - _start()) / maxf(_stop() - _start(), 0.01), 0.0, 1.0)


## Siła całego efektu 0..1: wejście, trwanie, po zatrzymaniu – gaśnięcie (pudło od razu, trafienie po fanfarze).
func level() -> float:
	if _play == null:
		return 0.0
	if not _play.near_slow:
		return 1.0 if _t < RM_S else 0.0
	var v := clampf((_t - _start()) / IN_S, 0.0, 1.0)
	if _t > _stop():
		var d := _t - _stop()
		if bool(_play.near["hit"]):
			v = 1.0 - clampf((d - HIT_HOLD_S) / HIT_FLASH_S, 0.0, 1.0)
		else:
			v = pow(1.0 - clampf(d / SIGH_S, 0.0, 1.0), 1.6)
	return v


func _pulse() -> float:
	if Settings.reduce_motion:
		return 1.0
	return 0.5 - 0.5 * cos(TAU * _phase)


func _sound() -> void:
	if sfx == null:
		return
	var stop := _stop()
	var hush := (_play.stops[_play.stops.size() - 2] if grid.respin_col < 0 else _start()) + HUSH_AFTER_S
	if _t >= hush and _once(&"hush"):
		sfx.stop(SND_SPIN)
	var m := grid.motion_of(int(_play.near["col"]))
	if m != null:
		var row := floori(m.offset(_t))
		if row > _row and _t >= hush and _t < stop:
			var u := tension()
			sfx.play(SND_TICK, 0.0, lerpf(TICK_PITCH.x, TICK_PITCH.y, u), lerpf(TICK_DB.x, TICK_DB.y, u))
		_row = maxi(_row, row)
	# zestaw v3 (ReelSfx `reel_set`): własny ciężki stop i własny „zawód”; brak wpisu – stare zastępcze dźwięki
	if _t >= stop - SND_STOP_LEAD_S and _once(&"stop") and not sfx.play(SND_STOP_TENSE):
		sfx.play(SND_SPIN, SND_STOP_FILE_S - SND_STOP_LEAD_S)
	if _t >= stop and not bool(_play.near["hit"]) and _once(&"sigh") and not sfx.play(SND_MISS):
		sfx.play(SND_SIGH, 0.0, SIGH_PITCH, SIGH_DB)


func _once(key: StringName) -> bool:
	if _done.has(key):
		return false
	_done[key] = true
	return true


# --- rysowanie (tokeny Pal; światło – SoftLight na warstwie addytywnej jak oczy czaszki) ---

func _have() -> Array:
	return _play.near["have"] if _play != null else []


## Pola do rozświetlenia: stojące symbole bonusu, a po trafieniu także trzeci.
func _lit() -> Array[int]:
	var out: Array[int] = []
	out.assign(_have())
	if _play != null and bool(_play.near["hit"]) and (_t >= _play.rest_s() or not _play.near_slow):
		for i: int in _play.near["targets"]:
			if str(_play.grid[i]) == str(_play.near["sym"]):
				out.append(i)
	return out


## Panel wokół okna bębnów i stojące pola bez symbolu bonusu przygasają.
func _draw_dim(ci: Control) -> void:
	if _play == null or not _play.near_slow:
		return
	var v := level()
	if v <= 0.0:
		return
	var win := grid.grid_rect().grow(ReelGrid.WIN_INSET)
	var w := SidePanelSlots.meta("_width", win.end.x) as float
	var col := Color(Pal.VOID_DEEP, DIM_PANEL * v)
	for r: Rect2 in [Rect2(0, 0, w, win.position.y), Rect2(0, win.position.y, win.position.x, win.size.y),
			Rect2(win.end.x, win.position.y, w - win.end.x, win.size.y),
			Rect2(0, win.end.y, w, DIM_BOTTOM - win.end.y)]:
		if r.size.x > 0.0 and r.size.y > 0.0:
			ci.draw_rect(r, col)
	SoftLight.vband(ci, Rect2(0, DIM_BOTTOM, w, DIM_FADE), col, Color(col, 0.0))  # bez twardej krawędzi na ramie
	var have := _have()
	for i in ReelGrid.COLS * ReelGrid.ROWS:
		if i % ReelGrid.COLS != int(_play.near["col"]) and not have.has(i):
			ReelCellShape.draw(ci, i, ReelCellShape.Part.FILL, Color(Pal.VOID_DEEP, DIM_CELL * v))


## Poświata pól i oczy czaszki ramy (pod symbolami).
func _draw_light(ci: Control) -> void:
	var v := level()
	if _play == null or v <= 0.0:
		return
	var u := tension()
	var pl := _pulse()
	for i in _lit():
		ReelCellShape.draw(ci, i, ReelCellShape.Part.FILL, Color(Pal.BLOOD, v * (0.12 + 0.20 * pl)))
		ReelCellShape.light(ci, i, Color(Pal.BLOOD, v * (0.45 + 0.50 * pl)))
	if not _play.near_slow:
		return
	if _t < _stop():
		for i: int in _play.near["targets"]:
			ReelCellShape.light(ci, i, Color(Pal.BLOOD, v * (0.20 + 0.60 * u * pl)))
	var eye := v * (0.35 + 0.65 * u) * (0.85 + 0.15 * pl)
	for k in ReelHud.EYES.size():
		var e: Vector2 = ReelHud.EYES[k]
		var out := Vector2.LEFT if k == 0 else Vector2.RIGHT
		SoftLight.disc(ci, e, 20.0 + 26.0 * u, Color(Pal.BLOOD, 0.85 * eye))
		SoftLight.disc(ci, e, 9.0, Color(Pal.BONE, 0.9 * eye))
		for a in EYE_RAYS:
			SoftLight.ray(ci, e, out.rotated(a), 26.0 + 44.0 * u, 7.0, 16.0, Color(Pal.BLOOD, 0.55 * eye))


## Stojące symbole bonusu: obwódka (`sil` – sylwetka) i symbol z pulsem nad poświatą.
func _draw_symbols(sil: bool) -> void:
	var v := level()
	if _play == null or v <= 0.0:
		return
	var ci := _layers[2] if sil else _layers[3]
	var tex := grid.sym_texture(str(_play.near["sym"]))
	var pl := _pulse()
	var sc := 1.0 + (PULSE_SCALE * pl * v if _play.near_slow else 0.0)
	var sz := tex.get_size() * sc
	for i in _lit():
		var p := grid.cell_center(i) - sz * 0.5
		if not sil:
			ci.draw_texture_rect(tex, Rect2(p, sz), false)
			continue
		var col := Color(Pal.BLOOD.lerp(Pal.BONE, 0.25 + 0.5 * pl), v * (0.55 + 0.45 * pl))
		for k in 8:
			ci.draw_texture_rect(tex, Rect2(p + Vector2.from_angle(TAU * k / 8.0) * GLOW_PX, sz), false, col)


## Obwódki po krawędzi kamienia (UI): symbole, które już są, i pola, na które czekamy.
func _draw_ui(ci: Control) -> void:
	var v := level()
	if _play == null or v <= 0.3:
		return
	var on := Settings.reduce_motion or _pulse() >= 0.5
	for i in _lit():
		ReelCellShape.frame(ci, i, Pal.BONE if on else Pal.BLOOD)
	if not _play.near_slow or _t < _stop():
		for i: int in _play.near["targets"]:
			if _lit().has(i):
				continue
			ReelCellShape.frame(ci, i, Pal.BLOOD if on else Pal.SCAB)


## Trafienie: błysk mocniejszy niż zwykłe zatrzymanie bębna – kamienie linii, a szczelinami między wszystkimi
## kamieniami rozchodzi się od nich fala światła.
func _draw_flash(ci: Control) -> void:
	if _play == null or not _play.near_slow or not bool(_play.near["hit"]):
		return
	var d := _t - _stop()
	if d < 0.0 or d >= HIT_FLASH_S:
		return
	var u := d / HIT_FLASH_S
	var f := (1.0 - u) * (1.0 - u)
	var lit: Array[int] = []
	for i: int in _have() + (_play.near["targets"] as Array):
		if str(_play.grid[i]) == str(_play.near["sym"]):
			lit.append(i)
	for i in ReelGrid.COLS * ReelGrid.ROWS:
		if lit.has(i):
			ReelCellShape.draw(ci, i, ReelCellShape.Part.FILL, Color(Pal.BONE, 0.75 * f))
			ReelCellShape.light(ci, i, Color(Pal.BONE, 0.9 * f))
			continue
		ReelCellShape.draw(ci, i, ReelCellShape.Part.FILL, Color(Pal.BONE, 0.30 * f))
		var far := ReelGrid.ROWS + ReelGrid.COLS
		for j in lit:
			far = mini(far, absi(i % ReelGrid.COLS - j % ReelGrid.COLS) + absi(i / ReelGrid.COLS - j / ReelGrid.COLS))
		var w := clampf((u - WAVE_LAG * float(far - 1)) / (1.0 - WAVE_LAG * float(far - 1)), 0.0, 1.0)
		if w > 0.0:
			ReelCellShape.light(ci, i, Color(Pal.BLOOD.lerp(Pal.BONE, 1.0 - w), (1.0 - w) * (1.0 - w)))
