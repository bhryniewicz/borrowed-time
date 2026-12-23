# ReelHotView – wygląd „Gorącej serii” na automacie (23.12.2026; tylko postać z tą cechą – Hazardzista).
# Dane: snapshot `reels.hot_streak` (ReelHotStreak.to_json) – UI nic nie liczy i nie słucha reels_hot_*: przychodzą od
# razu po pociągnięciu. Stan na maszynie (`shown`) zmienia się dopiero po pokazie zakręcenia (ReelNearMiss.secret,
# ReelGrid.busy) – do tej chwili panel wygląda tak samo przy każdym wyniku.
# * na progu pod bębnami tabliczka GORĄCA SERIA z żarnikami po bokach: jeden na wygraną potrzebną do serii;
# * seria: szczeliny między kamieniami żarzą się (ReelCellShape), pod bębnami pali się ogień, na tabliczce mnożnik
#   następnej wygranej; każdy stopień goręcej (scab → blood → alarm → bone), wyższy ogień i iskry w szczelinach;
# * koniec: żar gaśnie od góry, dym, na tabliczce premia z całej serii (`series_extra`).
# Gruby piksel 3 px, płaskie Pal.*, ruch klatkami FPS. „Ogranicz ruch”: stany bez ruchu, bez iskier i dymu.
# W maszynie bonusowej (inna rama) całość schowana; zmiana stanu czeka na powrót zwykłych bębnów.
class_name ReelHotView
extends Control

enum Fx { NONE, START, STEP, END }

const PX := 3.0
const FPS := 12.0
## tabliczka na progu ramy (px panelu v6)
const PLAQUE_C := Vector2(259, 592)
const PLAQUE_H := 30.0
const LAMP := 24.0  # żarnik 8 × 8 komórek
const PAD := 6.0
const NAME_PX := 16
const MULT_PX := 32
const MULT_POP: Array[int] = [56, 48, 40]  # rozmiary liczby po zmianie (klatka po klatce)
const ICON := 24.0
## ogień: podstawa i zakres nad progiem, wysokość (komórki) na stopień
const FIRE := Rect2(108, 579, 303, 0)
const FIRE_H: Array[float] = [0.0, 4.0, 7.0, 10.0, 13.0]
const TONGUE := 5  # odstęp języków ognia (komórki)
const HEATS := 4  # stopnie wyglądu; więcej stopni w danych rozkłada się na te cztery
## szczeliny pionowe (x), którymi lecą iskry
const GAPS: Array[float] = [108.0, 207.0, 306.0, 408.0]
const SPARKS_TOP := 236.0
# --- czasy (s) ---
const ROW_LAG_S := 0.13  # żar idzie rzędami: start od dołu, koniec od góry
const ROW_IN_S := 0.20
const ROW_OUT_S := 0.45
const START_S := 0.9
const STEP_S := 0.6
const END_S := 2.6
const SMOKE_S := 1.5
const LAMP_S := 0.35  # błysk zapalanego żarnika
const HIDE_S := 0.25
const SEAM_FLAT := 0.75
const SEAM_LIGHT := 0.45
const SHOW_DIM := 0.55  # żar słabszy w czasie pokazu linii – symbole ważniejsze
const SMOKE_N := 18
const BURST_N := 22

const SND_START := "hot_start"
const SND_STEP := "hot_step"
const SND_END := "hot_end"
const SND_STEP_PITCH := 0.09  # każdy kolejny stopień serii gra `hot_step` o tyle wyżej

## barwy stopnia: [szczelina, brzeg kamienia, ogień zewn., środek, rdzeń, ramka i liczba]
const COLS: Array[Array] = [
	[Pal.INK, Pal.INK, Pal.INK, Pal.INK, Pal.INK, Pal.ASH_LIGHT],
	[Pal.SCAB, Pal.SCAB_DARK, Pal.SCAB_DARK, Pal.SCAB, Pal.BLOOD, Pal.SCAB],
	[Pal.BLOOD, Pal.SCAB, Pal.SCAB, Pal.BLOOD, Pal.ALARM, Pal.BLOOD],
	[Pal.ALARM, Pal.BLOOD, Pal.BLOOD, Pal.ALARM, Pal.BONE_SHADE, Pal.ALARM],
	[Pal.ALARM, Pal.ALARM, Pal.BLOOD, Pal.ALARM, Pal.BONE, Pal.BONE],
]
## żarnik 8 × 8: # oprawa, o wnętrze (ciemne / żar), i rdzeń żaru
const LAMP_MAP: Array[String] = [
	"........", ".#....#.", "##oooo##", "#ooiioo#", "#oiiiio#", "#ooiioo#", ".##oo##.", "..####..",
]

var grid: ReelGrid
var bonus: ReelBonus

## Stan na maszynie = ostatni pokazany snapshot `reels.hot_streak`.
var shown: Dictionary = {}

var _dirty := true
var _force := true
var _fx := Fx.NONE
var _fx_t := 0.0
var _lamp_t := 99.0
var _heat := 0  # stopień wyglądu; po końcu serii zostaje na czas gaśnięcia
var _vis := 1.0
var _clock := 0.0
var _frame := -1
var _layers: Array[Control] = []
var _hit: Control


func _init() -> void:
	name = "ReelHotView"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_layer("Seams", _draw_heat.bind(SEAM_FLAT), null)  # płaska barwa w szczelinie, na niej światło
	_layer("Heat", _draw_heat.bind(SEAM_LIGHT), add)
	_layer("Fire", _draw_fire, null)
	_layer("Plaque", _draw_plaque, null)
	_hit = Control.new()
	_hit.name = "Tip"
	_hit.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_hit)
	add_to_group(ReelNearMiss.SECRET_GROUP)
	EventBus.reels_spun.connect(func(_p: Dictionary) -> void: refresh())
	for s: Signal in [EventBus.life_started, EventBus.life_ended, EventBus.run_loaded]:
		s.connect(func(_p: Dictionary) -> void:
			_force = true
			refresh())
	_sync()


func _layer(n: String, f: Callable, mat: Material) -> void:
	var l := Control.new()
	l.name = n
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size = ReelGrid.LAYER_SIZE
	l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	l.material = mat
	l.draw.connect(func() -> void: f.call(l))
	add_child(l)
	_layers.append(l)


## Stan gry mógł się zmienić – przejęcie w najbliższej klatce po końcu pokazu (grupa ReelNearMiss.SECRET_GROUP).
func refresh() -> void:
	_dirty = true


## Wygląd dla testów: to, co gracz może z niego odczytać.
func look() -> Array:
	return [visible, shown.get("wins", 0), shown.get("active", false), shown.get("level", 0), shown.get("mult", 1.0),
		_fx, _heat, _hit.tooltip_text]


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
	_lamp_t += delta
	_fx_t += delta
	if _fx != Fx.NONE and _fx_t >= [0.0, START_S, STEP_S, END_S][_fx]:
		_fx = Fx.NONE
		_heat = heat_of(shown)
	var hide_to := 0.0 if _in_bonus() and bonus.state != ReelBonus.St.PENDING else 1.0
	_vis = hide_to if Settings.reduce_motion else move_toward(_vis, hide_to, delta / HIDE_S)
	_hit.visible = _vis > 0.0
	var f := int(_clock * FPS)
	if f != _frame:
		_frame = f
		for l in _layers:
			l.queue_redraw()


func _sync() -> void:
	var was := shown
	shown = {}
	if Run.is_alive and Run.reels != null:
		shown = Run.reels.hot.to_json(Run.reels.streak)
	var jump := _force or not bool(was.get("available", false))
	_dirty = false
	_force = false
	visible = bool(shown.get("available", false))
	_frame = -1
	if not visible:
		_set_fx(Fx.NONE, 0)
		return
	_tip()
	if jump:
		_set_fx(Fx.NONE, heat_of(shown))
		return
	var on := bool(shown["active"])
	if on and not bool(was["active"]):
		_set_fx(Fx.START, heat_of(shown))
		AudioHub.play(SND_START)
	elif on and int(shown["level"]) > int(was["level"]):
		_set_fx(Fx.STEP, heat_of(shown))
		AudioHub.play(SND_STEP, {"pitch": 1.0 + SND_STEP_PITCH * maxi(0, int(shown["level"]) - 2)})
	elif not on and bool(was["active"]):
		_set_fx(Fx.END, _heat)
		AudioHub.play(SND_END)
	elif int(shown["wins"]) > int(was["wins"]) and not on:
		_lamp_t = 0.0


func _set_fx(fx: Fx, heat: int) -> void:
	_fx = fx
	_fx_t = 0.0
	_heat = heat


## Stopień wyglądu 0..HEATS: pierwszy stopień serii = 1, najwyższy = HEATS.
static func heat_of(s: Dictionary) -> int:
	if not bool(s.get("active", false)):
		return 0
	var top := int(s.get("max_level", 1))
	return HEATS if top <= 1 else 1 + roundi(float(int(s["level"]) - 1) * float(HEATS - 1) / float(top - 1))


## „×3” z mnożnika.
static func mult_text(m: float) -> String:
	return "×%s" % DB.whole_num(m)


func _tip() -> void:
	_hit.tooltip_text = "%s\n%s" % [tr("UI_HOT_NAME"), tr("UI_HOT_TIP").format({"n": int(shown["wins_needed"]),
		"start": mult_text(ReelHotStreak.mult_at(1)), "max": mult_text(ReelHotStreak.mult_at(int(shown["max_level"])))})]


# --- pomocnicze ---

func _still() -> bool:
	return Settings.reduce_motion


func _step() -> int:
	return 0 if _still() else maxi(_frame, 0)


## Siła żaru w rzędzie `row` 0..1 (start od dołu, koniec od góry).
func _row_k(row: int) -> float:
	if _still():
		return 0.0 if _fx == Fx.END else 1.0
	match _fx:
		Fx.START:
			return clampf((_fx_t - ROW_LAG_S * float(ReelGrid.ROWS - 1 - row)) / ROW_IN_S, 0.0, 1.0)
		Fx.END:
			return 1.0 - clampf((_fx_t - ROW_LAG_S * float(row)) / ROW_OUT_S, 0.0, 1.0)
	return 1.0


func _cell(ci: Control, p: Vector2, col: Color, w := 1.0, h := 1.0) -> void:
	ci.draw_rect(Rect2((p / PX).floor() * PX, Vector2(w, h) * PX), Color(col, _vis))


static func _h(a: int, b: int) -> float:
	return ReelWinFxKit.hash01(a, b)


# --- żar w szczelinach ---

func _draw_heat(ci: Control, gain: float) -> void:
	if _heat <= 0:
		return
	var c: Array = COLS[_heat]
	var dim := SHOW_DIM if grid != null and grid.busy() and not grid.spinning else 1.0
	var flash := 0.0
	if (_fx == Fx.START or _fx == Fx.STEP) and gain == SEAM_LIGHT:
		flash = 0.0 if _still() else 1.0 - clampf(_fx_t / 0.4, 0.0, 1.0)
	for i in ReelGrid.COLS * ReelGrid.ROWS:
		var row := i / ReelGrid.COLS
		var k := _row_k(row) * dim * _vis * gain
		if k <= 0.0:
			continue
		var fl := 1.0 if _still() else 0.78 + 0.22 * _h(i * 7 + 1, _step() / 2)
		ReelCellShape.draw(ci, i, ReelCellShape.Part.HALO, Color(c[0], k * fl))
		ReelCellShape.draw(ci, i, ReelCellShape.Part.GLOW, Color(c[1], k * fl))
		if _heat >= HEATS:
			ReelCellShape.draw(ci, i, ReelCellShape.Part.EDGE, Color(Pal.BONE_SHADE, k * (fl - 0.2)))
		if flash > 0.0:
			ReelCellShape.light(ci, i, Color(Pal.BONE, 1.5 * flash * k))


# --- ogień, iskry, dym ---

func _draw_fire(ci: Control) -> void:
	if _heat <= 0:
		return
	var h := FIRE_H[_heat] * _row_k(ReelGrid.ROWS - 1)
	if _fx == Fx.STEP and not _still():
		h += 4.0 * (1.0 - _fx_t / STEP_S)
	if h >= 1.0:
		_flames(ci, h)
	if _still():
		return
	if _fx == Fx.END:
		_smoke(ci)
		return
	_rising(ci)
	if _fx == Fx.START or _fx == Fx.STEP:
		_burst(ci)


## Języki ognia: trójkąty komórek, każdy liże w swoim rytmie; trzy płaskie odcienie od zewnątrz do rdzenia.
func _flames(ci: Control, h: float) -> void:
	var c: Array = COLS[_heat]
	var f := _step()
	var n := int(FIRE.size.x / PX)
	var tall: Array[float] = []
	tall.resize(n)
	tall.fill(1.0)
	for j in n / TONGUE + 1:
		var beat := f / 2 + int(_h(j, 41) * 7.0)  # zmiana kształtu co 2 klatki, nie wszystkie naraz
		var top := h * (0.35 + 0.65 * _h(j * 5 + 2, beat)) * (1.0 if f % 2 == 0 else 0.88)
		var mid := float(j * TONGUE) + 3.0 * _h(j, 42)
		var half := 2.5 + 2.0 * _h(j, 43)
		var lean := (_h(j, beat + 9) - 0.5) * 2.0
		for x in range(maxi(0, int(mid - half)), mini(n, int(mid + half) + 2)):
			var d := absf(float(x) - mid - lean * 0.5) / half
			if d < 1.0:
				tall[x] = maxf(tall[x], top * (1.0 - d * d))
	for x in n:
		var at := FIRE.position + Vector2(float(x) * PX, 0.0)
		for part: Array in [[c[2], tall[x]], [c[3], tall[x] * 0.7 - 1.0], [c[4], tall[x] * 0.4 - 1.5]]:
			var cells := roundi(float(part[1]))
			if cells > 0:
				_cell(ci, at - Vector2(0, float(cells) * PX), part[0], 1.0, float(cells))


## Iskry unoszące się szczelinami (od drugiego stopnia).
func _rising(ci: Control) -> void:
	var c: Array = COLS[_heat]
	var n := (_heat - 1) * 6
	for i in n:
		var life := 1.4 + 1.2 * _h(i, 3)
		var t := _clock / life + _h(i, 5)
		var u := fposmod(t, 1.0)
		var turn := int(floorf(t))
		var y := lerpf(FIRE.position.y, SPARKS_TOP + 180.0 * _h(i, turn), u)
		var x := GAPS[int(_h(i * 3, turn) * 3.99)] + 5.0 * sin(u * 9.0 + float(i))
		_cell(ci, Vector2(x, y), c[4] if u < 0.35 else (c[3] if u < 0.7 else c[2]))


## Wyrzut iskier z tabliczki (start, kolejny stopień).
func _burst(ci: Control) -> void:
	var c: Array = COLS[_heat]
	for i in BURST_N + _heat * 5:
		var life := 0.35 + 0.45 * _h(i, 11)
		if _fx_t >= life:
			continue
		var u := _fx_t / life
		var v := Vector2((_h(i, 12) - 0.5) * 520.0, -90.0 - 260.0 * _h(i, 13))
		var p := PLAQUE_C + Vector2((_h(i, 14) - 0.5) * 180.0, -14.0) + v * _fx_t + Vector2(0, 260.0 * _fx_t * _fx_t)
		var big := 2.0 if _h(i, 15) > 0.7 and u < 0.5 else 1.0
		_cell(ci, p, Pal.BONE if u < 0.3 else (c[3] if u < 0.7 else c[2]), big, big)


## Dym po zgaszeniu: kłęby (trzy koła komórek, jaśniejsze z lewej-góry), rosną, unoszą się i giną przez dither.
func _smoke(ci: Control) -> void:
	for i in SMOKE_N:
		var t := _fx_t - 0.45 * _h(i, 21)
		var life := SMOKE_S * (0.6 + 0.4 * _h(i, 22))
		if t < 0.0 or t >= life:
			continue
		var u := t / life
		var from := Vector2(lerpf(FIRE.position.x + 15.0, FIRE.end.x - 15.0, (float(i) + 0.5) / float(SMOKE_N)),
			FIRE.position.y - 6.0)
		if i % 3 == 0:
			from = Vector2(GAPS[int(_h(i, 24) * 3.99)], lerpf(300.0, 560.0, _h(i, 25)))
		var p := (from + Vector2(10.0 * sin(t * 2.2 + float(i)), -95.0 * t + 22.0 * t * t)) / PX
		_puff(ci, p.floor(), 2.0 + 3.5 * sqrt(u), u, i)


func _puff(ci: Control, p: Vector2, r: float, u: float, salt: int) -> void:
	var balls: Array[Vector3] = [Vector3(0, 0, r)]  # x, y, promień (komórki)
	for k in 2:
		var side := -1.0 if k == 0 else 1.0
		balls.append(Vector3(side * r * (0.7 + 0.4 * _h(salt, 31 + k)), r * (0.5 * _h(salt, 33 + k) - 0.1), r * 0.7))
	var reach := ceili(r * 2.0)
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			var lit := false
			var inside := false
			for b in balls:
				var d := Vector2(float(x) - b.x, float(y) - b.y)
				if d.length() <= b.z:
					inside = true
					lit = lit or d.y + d.x * 0.4 < -b.z * 0.4
			var at := p + Vector2(x, y)
			var odd := (int(at.x) + int(at.y)) % 2 != 0
			if not inside or (u > 0.45 and odd) or (u > 0.72 and int(at.y) % 2 != 0):
				continue
			var col := Pal.ASH_LIGHT if lit else Pal.PANEL
			if u < 0.15:
				col = Pal.FLESH_DARK if lit else Pal.ASH_LIGHT
			ci.draw_rect(Rect2(at * PX, Vector2(PX, PX)), Color(col, _vis))


# --- tabliczka ---

## Treść tabliczki: [{t (tekst), px, col} | {icon}].
func _parts() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _fx == Fx.END:
		var sum: Dictionary = shown.get("series_extra", {})
		for res: Array in [["blood", &"icon_blood_s"], ["souls", &"icon_soul_s"]]:
			var n := int(sum.get(res[0], 0))
			if n > 0:
				out.append({"t": "+" + UiBits.short_num(n), "px": NAME_PX, "col": Pal.BONE})
				out.append({"icon": res[1]})
		out.push_front({"t": tr("UI_HOT_SUM" if not out.is_empty() else "UI_HOT_OUT"), "px": NAME_PX,
			"col": Pal.FLESH})
		return out
	var on := bool(shown["active"])
	var lit := int(shown["wins"]) > 0
	out.append({"t": tr("UI_HOT_NAME"), "px": NAME_PX, "col": Pal.BONE if on else (Pal.FLESH if lit else Pal.FLESH_DARK)})
	if on:
		var px := MULT_PX
		var k := int(_fx_t * FPS)
		if (_fx == Fx.STEP or _fx == Fx.START) and not _still() and k < MULT_POP.size():
			px = MULT_POP[k]
		out.append({"t": mult_text(float(shown["mult"])), "px": px, "col": Pal.BONE if _heat >= HEATS or px != MULT_PX
			else Pal.ALARM, "w_px": MULT_PX})
	return out


func _part_w(p: Dictionary) -> float:
	if p.has("icon"):
		return ICON
	return ceilf(ReelWinFxKit.font().get_string_size(str(p["t"]), HORIZONTAL_ALIGNMENT_LEFT, -1,
		int(p.get("w_px", p["px"]))).x)


func _draw_plaque(ci: Control) -> void:
	if shown.is_empty() or _vis <= 0.0:
		return
	var parts := _parts()
	var lamps := int(shown["wins_needed"]) if _fx != Fx.END else 0
	var left := (lamps + 1) / 2
	var w := PAD * 2.0 + float(lamps) * LAMP + (PAD if lamps > 0 else 0.0)
	for p in parts:
		w += _part_w(p) + PAD
	w = ceilf(w / (PX * 2.0)) * PX * 2.0
	var r := Rect2((PLAQUE_C - Vector2(w, PLAQUE_H) * 0.5).round(), Vector2(w, PLAQUE_H))
	_hit.position = r.position
	_hit.size = r.size
	var edge: Color = COLS[_heat if _fx != Fx.END else 0][5]
	if not _still() and (_fx == Fx.START or _fx == Fx.STEP) and int(_fx_t * FPS) % 2 == 0:
		edge = Pal.BONE
	ci.draw_rect(r.grow(PX), Color(Pal.INK, _vis))
	ci.draw_rect(r, Color(edge, _vis))
	ci.draw_rect(r.grow(-PX), Color(Pal.VOID_DEEP, _vis))
	var x := r.position.x + PAD
	for i in left:
		_draw_lamp(ci, Vector2(x, r.position.y + PX), i * 2)
		x += LAMP
	x += PAD if lamps > 0 else 0.0
	for p in parts:
		_draw_part(ci, p, Vector2(x, r.get_center().y))
		x += _part_w(p) + PAD
	x = r.end.x - PAD - LAMP * float(lamps - left)
	for i in lamps - left:
		_draw_lamp(ci, Vector2(x, r.position.y + PX), i * 2 + 1)
		x += LAMP


func _draw_part(ci: Control, p: Dictionary, at: Vector2) -> void:
	if p.has("icon"):
		ci.draw_texture_rect(UiAssets.texture(p["icon"]), Rect2(at - Vector2(0, ICON * 0.5), Vector2(ICON, ICON)), false,
			Color(1, 1, 1, _vis))
		return
	var f := ReelWinFxKit.font()
	var px := int(p["px"])
	var grow := f.get_string_size(str(p["t"]), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x - _part_w(p)
	var pos := Vector2(at.x - grow * 0.5, at.y + float(px) * 5.0 / 16.0).round()  # wersaliki = 5/8 rozmiaru
	ci.draw_string(f, pos + Vector2(2, 2), str(p["t"]), HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(Pal.INK, _vis))
	ci.draw_string(f, pos, str(p["t"]), HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(p["col"], _vis))


## Żarnik `i`: ciemny węgiel albo żar z płomykiem (kolejno po wygranych; w serii wszystkie).
func _draw_lamp(ci: Control, at: Vector2, i: int) -> void:
	var on := bool(shown["active"]) or i < int(shown["wins"])
	var c: Array = COLS[maxi(_heat, 2)]
	var fresh := not _still() and _lamp_t < LAMP_S and i == int(shown["wins"]) - 1
	for y in LAMP_MAP.size():
		for x in LAMP_MAP[y].length():
			var ch := LAMP_MAP[y][x]
			if ch == ".":
				continue
			var col := Pal.ASH_LIGHT
			if ch == "o":
				col = c[3] if on else Pal.SCAB_DEEP
			elif ch == "i":
				col = c[4] if on else Pal.SCAB_DARK
			if fresh and ch != "#":
				col = Pal.BONE
			ci.draw_rect(Rect2(at + Vector2(x, y) * PX, Vector2(PX, PX)), Color(col, _vis))
	if not on:
		return
	for x in 4:  # płomyk nad oprawą
		var tall := 1 + int(_h(x + i * 5, _step()) * (3.0 if not fresh else 6.0)) + (1 if x == 1 or x == 2 else 0)
		ci.draw_rect(Rect2(at + Vector2(2 + x, 2 - tall) * PX, Vector2(1, tall) * PX), Color(c[3], _vis))
