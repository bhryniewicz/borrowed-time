# StoneDrum – wspólny kamienny bęben bonusu (ReelBonusDrum) i Alembiku (AlembicDistillDrum), autor 24.12.2026: ta sama
# bryła, rama, zapadka i ta sama animacja (cofnięcie, rozpęd, bieg, hamowanie, zawahanie na kołku, dociągnięcie,
# dobicie), różne tylko symbole. Wszystko w kratce 3 px, w szarościach: grafiki `bonus_drum_*`
# (art/v3/gen_stone_drum.py), walec i światło – shaders/stone_drum.gdshader. Węzeł stoi w środku bębna.
# Właściciel podaje symbole (set_symbols), zawartość pól (`field_of`) i czas (advance); o wyniku wie przed roll().
# `front` (rama i zapadka) można przenieść nad skórkę panelu.
class_name StoneDrum
extends Control

## bęben stanął na polu z roll()
signal landed
## kołek minął zapadkę; 0 – pełny bieg, 1 – prawie stoi
signal peg(slow: float)

const CELL := 3.0
const VIEW := Vector2(270, 300)  # okno (px)
const SYM := 48  # komórka symbolu (kratki)
const SEEN := 8  # shader zna pola −SEEN … SEEN − 1 od przedniego
const PLAIN := 0  # tabliczki: zwykła, rzadka nagroda, wykuty X
const RARE := 1
const CROSS := 2
const EMPTY := -1  # pole bez symbolu
const PAWL_AT := Vector2(153, 0)  # sworzeń od środka bębna
const PAWL_PIN := Vector2(18, 13)  # i w klatce zapadki (kratki)
const PAWL_FRAMES := 7
const PAWL_MIN := -0.2
const PAWL_MAX := 0.42
const PEGS := 3.0  # kołki na pole
const PEG_GAP_S := 0.055
## obrót (s, pola, pola/s)
const WIND_S := 0.28
const WIND := 0.22
const ACC_S := 0.55
const SPEED := 13.0
const CRUISE_MIN_S := 0.7
const BRAKE := 14.0
const BRAKE_POW := 2.4
const EDGE := 0.42
const HANG_S := 0.34
const PULL_S := 0.30
const SETTLE_S := 0.45
const FOCUS_S := 0.35
const SWEEP_AT := Vector2(0.15, 0.75)

var front: Control
## pole → Vector2i(symbol, tabliczka)
var field_of := Callable()
var turn := 0.0  # obrót w polach (całkowity = pole na wprost)
var vel := 0.0
var spinning := false
var power := 1.0  # światło wnętrza
var ghost := 0.0  # przygaszenie symbolu przedniego pola
var flash := 0.0

var _t := 0.0
var _clock := 0.0
var _from := 0.0
var _to := 0.0
var _still := -1.0  # s od zatrzymania; < 0 – spoczynek
var _glint := false
var _hit := 0.0
var _peg_at := -1.0
var _pawl := 0.0
var _pawl_v := 0.0
var _mat: ShaderMaterial
var _pawl_node: Sprite2D


func _init() -> void:
	name = "StoneDrum"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/stone_drum.gdshader")
	_mat.set_shader_parameter(&"tiles", UiAssets.texture(&"bonus_drum_iron"))
	var view := ColorRect.new()
	view.name = "View"
	view.material = _mat
	view.size = VIEW
	view.position = -VIEW * 0.5
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view)
	front = Control.new()
	front.name = "Front"
	front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	front.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(front)
	var frame := Sprite2D.new()
	frame.name = "Housing"
	frame.texture = UiAssets.texture(&"bonus_drum_frame_a")
	frame.scale = Vector2.ONE * CELL
	front.add_child(frame)
	_pawl_node = Sprite2D.new()
	_pawl_node.name = "Pawl"
	_pawl_node.texture = UiAssets.texture(&"bonus_drum_pawl")
	_pawl_node.hframes = PAWL_FRAMES
	_pawl_node.centered = false
	_pawl_node.offset = -PAWL_PIN
	_pawl_node.scale = Vector2.ONE * CELL
	_pawl_node.position = PAWL_AT
	front.add_child(_pawl_node)


## Symbole w kolejności numerów; `px` – ile pikseli grafiki przypada na kratkę (grafika idzie w pełnej dokładności).
## null – puste miejsce.
func set_symbols(list: Array[Texture2D], px := 1) -> void:
	var cell := SYM * px
	var out := Image.create_empty(cell * maxi(1, list.size()), cell, false, Image.FORMAT_RGBA8)
	for i in list.size():
		if list[i] == null:
			continue
		var img := list[i].get_image().duplicate() as Image
		if img.is_compressed():
			img.decompress()
		img.clear_mipmaps()
		img.convert(Image.FORMAT_RGBA8)
		out.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()),
			Vector2i(cell * i, 0) + (Vector2i(cell, cell) - img.get_size()) / 2)
	_mat.set_shader_parameter(&"syms", ImageTexture.create_from_image(out))
	_mat.set_shader_parameter(&"sym_px", px)


## Najbliższe pole, na którym bęben może stanąć z obecnego położenia.
func least() -> int:
	return ceili(turn + SPEED * ACC_S * 0.5 - WIND + SPEED * CRUISE_MIN_S + BRAKE + EDGE)


## Bęben rusza i staje na polu `to` (nie bliżej niż least()).
func roll(to: int) -> void:
	_from = turn
	_to = float(to)
	_t = 0.0
	_still = -1.0
	spinning = true


## Bez obrotu, od razu pole `to`.
func rest(to: int) -> void:
	turn = float(to)
	_to = turn
	vel = 0.0
	spinning = false
	flash = 0.0
	_still = -1.0
	_glint = false
	_hit = 0.0
	_pawl = 0.0
	_pawl_v = 0.0


## Dobicie po zatrzymaniu: błysk pola, wstrząs panelu (px), przygaszenie sąsiadów i odblask po tabliczce (`glint`).
func strike(color: Color, light: float, hit: float, glint := true) -> void:
	_mat.set_shader_parameter(&"flash_color", color)
	_still = 0.0
	if Settings.reduce_motion:
		_still = SETTLE_S
		return
	flash = light
	_hit = hit
	_glint = glint


## Wstrząs panelu (px).
func shake() -> Vector2:
	if Settings.reduce_motion or not Settings.screen_shake:
		return Vector2.ZERO
	return (Vector2(sin(_clock * 71.0) * 0.5, cos(_clock * 97.0)) * _hit).round()


func spin_s() -> float:
	return WIND_S + ACC_S + _cruise_s() + _brake_s() + HANG_S + PULL_S


func advance(delta: float) -> void:
	_clock += delta
	flash = maxf(0.0, flash - delta * 2.4)
	_hit = maxf(0.0, _hit - delta * 26.0)
	if spinning:
		_spin(delta)
	elif _still >= 0.0:
		_still += delta
		turn = _to
		turn += _settle(_still)
	_step_pawl(delta)
	push()


func push() -> void:
	var base := floori(turn)
	var kinds := PackedInt32Array()
	var plates := PackedInt32Array()
	for k in range(-SEEN, SEEN):
		var f: Vector2i = field_of.call(base + k) if field_of.is_valid() else Vector2i(EMPTY, PLAIN)
		kinds.append(f.x)
		plates.append(f.y)
	_mat.set_shader_parameter(&"kinds", kinds)
	_mat.set_shader_parameter(&"plates", plates)
	_mat.set_shader_parameter(&"frac", turn - base)
	_mat.set_shader_parameter(&"smear", vel * 0.55 / 60.0 if spinning else 0.0)
	_mat.set_shader_parameter(&"power", power)
	_mat.set_shader_parameter(&"ghost", ghost)
	_mat.set_shader_parameter(&"flash", flash)
	_mat.set_shader_parameter(&"focus", smoothstep(0.0, FOCUS_S, _still) if _still >= 0.0 else 0.0)
	_mat.set_shader_parameter(&"sweep",
		remap(_still, SWEEP_AT.x, SWEEP_AT.y, -1.0, 1.2) if _glint and _still >= 0.0 else -2.0)


## Dobicie: bęben przeskakuje o włos i wraca (pola; `t` – s od zatrzymania).
func _settle(t: float) -> float:
	return 0.05 * exp(-t * 9.0) * sin(t * 34.0) if t < SETTLE_S else 0.0


# --- obrót ----------------------------------------------------------------------------------------------------------

func _spin(delta: float) -> void:
	_t += delta
	var was := turn
	turn = _from + _path(_t)
	vel = (turn - was) / maxf(delta, 0.0001)
	if floori(turn * PEGS + 0.5) != floori(was * PEGS + 0.5) and _clock - _peg_at > PEG_GAP_S:
		_peg_at = _clock
		peg.emit(1.0 - clampf(absf(vel) / SPEED, 0.0, 1.0))
	if _t >= spin_s():
		turn = _to
		vel = 0.0
		spinning = false
		landed.emit()


func _cruise_s() -> float:
	return (_to - _from - EDGE - BRAKE - SPEED * ACC_S * 0.5 + WIND) / SPEED


static func _brake_s() -> float:
	return BRAKE * BRAKE_POW / SPEED


## Droga (pola) od startu: cofnięcie, rozpęd, bieg, hamowanie potęgowe, zawahanie na krawędzi, dociągnięcie zapadką.
func _path(t: float) -> float:
	if t < WIND_S:
		return -WIND * sin(t / WIND_S * PI * 0.5)
	t -= WIND_S
	if t < ACC_S:
		return -WIND + SPEED * t * t / (2.0 * ACC_S)
	t -= ACC_S
	var s := -WIND + SPEED * ACC_S * 0.5
	if t < _cruise_s():
		return s + SPEED * t
	t -= _cruise_s()
	s += SPEED * _cruise_s()
	if t < _brake_s():
		return s + BRAKE * (1.0 - pow(1.0 - t / _brake_s(), BRAKE_POW))
	t -= _brake_s()
	s += BRAKE
	if t < HANG_S:  # kołek opiera się o zapadkę: bęben ledwo pełznie, o włos cofa
		return s + 0.05 * sin(t / HANG_S * PI * 0.62)
	t = clampf((t - HANG_S) / PULL_S, 0.0, 1.0)
	return lerpf(s + 0.05 * sin(PI * 0.62), _to - _from, t * t)


## Zapadka: kołek zgina ją w dół, za kołkiem odskakuje i drga. Klatki zamiast obrotu – kratka się nie przekrzywia.
func _step_pawl(delta: float) -> void:
	var dt := minf(delta, 1.0 / 30.0)
	var ph := fposmod(turn * PEGS, 1.0)
	var bend := smoothstep(0.18, 0.5, ph) * PAWL_MAX if ph < 0.5 and spinning else 0.0
	_pawl_v += (-_pawl * 1500.0 - _pawl_v * 26.0) * dt
	_pawl += _pawl_v * dt
	if bend > _pawl:
		_pawl_v = maxf(0.0, _pawl_v)
		_pawl = bend
	_pose_pawl()


func _pose_pawl() -> void:
	var u := inverse_lerp(PAWL_MIN, PAWL_MAX, clampf(_pawl, PAWL_MIN, PAWL_MAX))
	_pawl_node.frame = roundi(u * (PAWL_FRAMES - 1))
