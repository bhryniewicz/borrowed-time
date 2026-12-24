# AlembicDistillDrum – bęben losujący maszyny Alembiku: taśma kamiennych tabliczek w kamiennej wnęce panelu
# (AlembicDistillPanel, autor 24.12.2026). Jedno pole = pixel-artowa tabliczka jak kafel magazynu, z kryształem albo –
# na takiej samej – z wykutym X. Bez zielonego tła, napisów i szans; przy kilku sztukach `×N` na dole tabliczki.
# Taśma (`fill`): w pierwszym losowaniu same kryształy, w kolejnych wszystkie kryształy i X-y – z każdą próbą gęściej
# (sam wygląd, wynik daje logika przed startem). Pole `distill_drum_field` (gen_drum_field.py), obrót –
# shaders/alembic_distill_drum.gdshader. Przebieg: fill(próba) → spin(kryształ albo "") → `landed`.
# „Ogranicz ruch” – bez obrotu i wstrząsu, od razu właściwe pole.
class_name AlembicDistillDrum
extends Control

signal landed

enum St { IDLE, SPIN }

const X := 0  # rodzaj pola: X; kryształ `crystals[i]` = i + 1
const NEAR := 8  # najwyżej tyle pól dłużej szuka właściwego pola
const SEEN := 8  # shader zna pola −SEEN … SEEN − 1 od przedniego
const KEEP := 2  # tyle pól wokół przedniego nie zmienia się przy nowej taśmie (widać je)
const X_RUN_MAX := 3  # najwięcej X-ów między kryształami
const CELL := 144  # komórka znaku w rzędzie shadera
const ICON := 120  # kryształ na tabliczce (px ekranu)
const CENTER := Vector2(259, 401)  # środek okna bębna (współrzędne panelu)
const VIEW := Vector2(270, 330)  # jak VIEW shadera: pełne komórki po 3 px
const PIVOT := Vector2(150, 0)  # sworzeń zapadki od środka bębna
const PAWL_C := Vector2(52, 20)
const PAWL_MAX := 0.42
const COUNT := Rect2(-80, 57, 160, 32)  # `×N` od środka bębna
## obrót: cofnięcie, rozpęd, prędkość (pola/s), bieg, droga i kształt hamowania, zawahanie na kołku, dociągnięcie
const WIND_S := 0.26
const WIND := 0.20
const ACC_S := 0.5
const SPEED := 12.0
const CRUISE_S := 0.45
const BRAKE := 10.0
const BRAKE_POW := 2.9
const EDGE := 0.42
const HANG_S := 0.46
const PULL_S := 0.28
const SETTLE_S := 0.45

var state := St.IDLE
var power := 1.0  # światło wnętrza podczas przemiany panelu
var crystals: Array[String] = []  # rodzaje na taśmie

var _seq := PackedByteArray()
var _t := 0.0
var _clock := 0.0
var _turn := 0.0
var _from := 0.0
var _to := 0.0
var _vel := 0.0
var _win := false
var _pawl := 0.0
var _pawl_v := 0.0
var _last_tick := -1.0
var _hit := 0.0
var _flash := 0.0
var _power := 1.0
var _power_to := 1.0
var _ghost := 0.0
var _settle := 9.0
var _mat: ShaderMaterial
var _pawl_node: Sprite2D
var _count: Label


func _init() -> void:
	name = "DistillDrum"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/alembic_distill_drum.gdshader")
	_mat.set_shader_parameter(&"field", UiAssets.texture(&"distill_drum_field"))
	_mat.set_shader_parameter(&"syms", _symbols())
	_mat.set_shader_parameter(&"sym_count", crystals.size() + 1)
	_mat.set_shader_parameter(&"rim_color", Pal.GRACE)
	var view := ColorRect.new()
	view.material = _mat
	view.size = VIEW
	view.position = (CENTER - VIEW * 0.5).round()
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view)
	_count = UiBits.label("", &"LabelTitle", Pal.BONE)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.position = CENTER + COUNT.position
	_count.size = COUNT.size
	add_child(_count)


## Zapadka na krawędzi wnęki – w węźle nad skórką panelu.
func add_pawl(parent: Node) -> void:
	_pawl_node = Sprite2D.new()
	_pawl_node.texture = UiAssets.texture(&"distill_pawl")
	_pawl_node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_pawl_node.centered = false
	_pawl_node.offset = -PAWL_C
	_pawl_node.position = CENTER + PIVOT
	parent.add_child(_pawl_node)


## Kryształy w jednym rzędzie; komórka X pusta – jest wykuty w tabliczce.
func _symbols() -> Texture2D:
	var out := Image.create_empty(CELL * (crystals.size() + 1), CELL, false, Image.FORMAT_RGBA8)
	for i in crystals.size():
		var img := UiAssets.texture(AlembicStore.icon_id(crystals[i])).get_image().duplicate() as Image
		if img.is_compressed():
			img.decompress()
		img.clear_mipmaps()
		img.convert(Image.FORMAT_RGBA8)
		img.resize(ICON, ICON, Image.INTERPOLATE_LANCZOS)
		var pad := (Vector2i(CELL, CELL) - img.get_size()) / 2
		out.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(CELL * (i + 1), 0) + pad)
	return ImageTexture.create_from_image(out)


## Środek bębna (px ekranu).
func center() -> Vector2:
	return get_global_transform_with_canvas() * CENTER


# --- taśma ----------------------------------------------------------------------------------------------------------

## Nowa taśma na próbę `try_no` (0 – pierwsze losowanie: same kryształy). Pola w oknie zostają, jakie były.
func fill(try_no: int) -> void:
	var front := roundi(_turn)
	var seen := PackedByteArray()
	if not _seq.is_empty():
		for k in range(-KEEP, KEEP + 1):
			seen.append(_kind(front + k))
	var gap := mini(try_no, X_RUN_MAX)
	_seq.clear()
	while _seq.size() < SEEN * 6:
		for i in crystals.size():
			_seq.append(i + 1)
			for x in gap:
				_seq.append(X)
	for k in seen.size():
		_seq[posmod(front + k - KEEP, _seq.size())] = seen[k]


func _kind(field: int) -> int:
	return _seq[posmod(field, _seq.size())] if not _seq.is_empty() else X


# --- przebieg -------------------------------------------------------------------------------------------------------

## Obrót do kryształu `key`; "" – do X.
func spin(key: String) -> void:
	_win = key != ""
	_count.text = ""
	_t = 0.0
	_ghost = 0.0
	_power_to = 1.0
	_from = _turn
	var want := crystals.find(key) + 1
	var run := -WIND + SPEED * ACC_S * 0.5 + SPEED * CRUISE_S + BRAKE + EDGE
	var at := ceili(_from + run)
	var near := at + NEAR
	while _kind(at) != want and at < near:
		at += 1
	_seq[posmod(at, _seq.size())] = want  # pole jeszcze poza oknem
	_to = float(at)
	state = St.SPIN
	if Settings.reduce_motion:
		_turn = _to
		_land()
		return
	AudioHub.play("reel_bonus_spin", {"pitch": 0.85})


## Światło wnętrza: 1 – pełne, 0 – zgasło (porażka).
func light(k: float) -> void:
	_power_to = k


## Liczba sztuk na tabliczce (1 – bez napisu).
func amount(n: int) -> void:
	_count.text = "×%d" % n if n > 1 else ""


## Drganie po zatrzymaniu (px) – panel drży cały.
func shake() -> Vector2:
	return Vector2(sin(_clock * 71.0), cos(_clock * 97.0)) * _hit


## Znak przedniego pola przygasa, gdy przed nim stoi kamień. Od razu – inaczej między nimi miga pusta tabliczka.
func ghost(k: float) -> void:
	_ghost = k
	_push()


func _process(delta: float) -> void:
	_t += delta
	_clock += delta
	if state == St.SPIN:
		_step_spin(delta)
	_settle += delta
	if state == St.IDLE and _settle < SETTLE_S and not Settings.reduce_motion:  # dobicie po zatrzymaniu
		_turn = _to + 0.05 * exp(-_settle * 9.0) * sin(_settle * 34.0)
	elif state == St.IDLE:
		_turn = roundf(_turn)
	_power = move_toward(_power, _power_to, delta * 3.0)
	_flash = maxf(0.0, _flash - delta * 2.2)
	_hit = maxf(0.0, _hit - delta * 26.0)
	_step_pawl(delta)
	_push()


func _push() -> void:
	var base := floori(_turn)
	var kinds := PackedInt32Array()
	for k in range(-SEEN, SEEN):
		kinds.append(_kind(base + k))
	_mat.set_shader_parameter(&"kinds", kinds)
	_mat.set_shader_parameter(&"frac", _turn - base)
	_mat.set_shader_parameter(&"smear", _vel * 0.5 / 60.0 if state == St.SPIN else 0.0)
	_mat.set_shader_parameter(&"power", snappedf(_power * power, 0.04))
	_mat.set_shader_parameter(&"ghost", _ghost)
	_mat.set_shader_parameter(&"focus", 1.0 if state == St.IDLE and _settle < 99.0 and _ghost > 0.0 else 0.0)
	_mat.set_shader_parameter(&"flash", _flash)
	_mat.set_shader_parameter(&"flash_color", Pal.GRACE if _win else Pal.ALARM)


# --- obrót ----------------------------------------------------------------------------------------------------------

func _step_spin(delta: float) -> void:
	var was := _turn
	_turn = _from + _path(_t)
	_vel = (_turn - was) / delta if delta > 0.0 else 0.0
	if floori(_turn * 3.0 + 0.5) != floori(was * 3.0 + 0.5) and _clock - _last_tick > 0.05:
		_last_tick = _clock
		var slow := 1.0 - clampf(absf(_vel) / SPEED, 0.0, 1.0)
		AudioHub.play("tick", {"pitch": lerpf(1.5, 0.72, slow), "volume_db": lerpf(1.0, 8.0, slow)})
	if _t >= WIND_S + ACC_S + _cruise() + _brake_s() + HANG_S + PULL_S:
		_turn = _to
		_land()


func _cruise() -> float:
	return (_to - _from - EDGE - BRAKE - SPEED * ACC_S * 0.5 + WIND) / SPEED


static func _brake_s() -> float:
	return BRAKE * BRAKE_POW / SPEED


## Droga (pola): cofnięcie, rozpęd, bieg, hamowanie, zawahanie między dwoma polami, dociągnięcie zapadką.
func _path(t: float) -> float:
	if t < WIND_S:
		return -WIND * sin(t / WIND_S * PI * 0.5)
	t -= WIND_S
	if t < ACC_S:
		return -WIND + SPEED * t * t / (2.0 * ACC_S)
	t -= ACC_S
	var s := -WIND + SPEED * ACC_S * 0.5
	if t < _cruise():
		return s + SPEED * t
	t -= _cruise()
	s += SPEED * _cruise()
	if t < _brake_s():
		return s + BRAKE * (1.0 - pow(1.0 - t / _brake_s(), BRAKE_POW))
	t -= _brake_s()
	s += BRAKE
	if t < HANG_S:
		return s + 0.05 * sin(t / HANG_S * PI * 0.62)
	t = clampf((t - HANG_S) / PULL_S, 0.0, 1.0)
	return lerpf(s + 0.05 * sin(PI * 0.62), _to - _from, t * t)


func _land() -> void:
	state = St.IDLE
	_vel = 0.0
	_settle = 0.0
	_flash = 1.0
	_hit = 6.0 if _win else 4.0
	AudioHub.play("stone_press", {"pitch": 1.0 if _win else 0.7})
	landed.emit()


## Zapadka: kołek zgina ją w dół, za kołkiem odskakuje i drga.
func _step_pawl(delta: float) -> void:
	var ph := fposmod(_turn * 3.0, 1.0)
	var push := smoothstep(0.18, 0.5, ph) * PAWL_MAX if ph < 0.5 and state == St.SPIN else 0.0
	_pawl_v += (-_pawl * 1500.0 - _pawl_v * 26.0) * delta
	_pawl += _pawl_v * delta
	if push > _pawl:
		_pawl_v = maxf(0.0, _pawl_v)
		_pawl = push
	if _pawl_node != null:
		_pawl_node.rotation = -clampf(_pawl, -0.2, PAWL_MAX)
