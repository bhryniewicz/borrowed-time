# Panel bojowy, wariant b „generator” (27.12.2026, `ui.battle_panel.variant` = "b"; gospodarz: BattleSkin, grafika
# `battle_b_*` z art/v3/three/panel_bojowy_b/). Dusze to ektoplazma, która napędza automat:
# * ZBIORNIK nad bębnami i wzierniki po bokach pokazują ładunek (`battle_reels.fuel.charge`), w zbiorniku krążą
#   dusze; bez ładunku szkło gaśnie, zielone światło na metalu znika i cewki milczą. W czasie
#   kręcenia płyn i koło przyspieszają.
# * MANOMETRY: lewy – ładunek, prawy – czas piętra (pełna skala = najwięcej, ile było w tej walce).
# * BEZPIECZNIKI nad bębnami (dawny krąg run): czerwone – zostało do odesłania, zielone – odesłane.
# * SŁOJE zaklęć napełniają się razem z paskiem komory; CEWKI iskrzą, a przy trafieniu rzucają łuk nad bębnami.
# Tylko czyta stan ze skóry. „Ogranicz ruch”: płyn, koło i wskazówki stoją, łuk to jedna klatka.
extends Control

const FLOW := preload("res://shaders/ecto_flow.gdshader")
const ID := "battle_b_%s"
const FUSES := 14
const STEP_S := 1.0 / 12.0  # płyn rusza się skokami jak taśmy
const RUSH := 3.2  # szybciej, gdy bębny jadą
const CHARGE_RATE := 0.9  # słup dochodzi do nowego ładunku (na s)
const TANK_FROM := 0.05
const TANK_TO := 0.98
const FUSE_STEP := 21.0  # odstęp bezpieczników
const FUSE_AT := Vector2(115.5, 208)
const GAUGES: Array[Vector2] = [Vector2(66, 652), Vector2(453, 652)]
const PIVOT := Vector2(5.5, 28)
const SWING := deg_to_rad(130.0)
const SPRING := 46.0
const DAMP := 7.5
const TREMOR := 0.012
const WHEEL_AT := Vector2(24, 498)
const WHEEL_FPS := Vector2(3, 26)  # spoczynek, kręcenie
const ARC_AT := Vector2(40, 44)
const ARC_FPS := 15.0
const SPARK_AT := Vector2(46, 40)
const SPARK_EVERY_S := 2.3
const SPARK_S := 0.34
const CAST_S := 0.6  # łuk, gdy odpala słój zaklęcia
const BLINK_S := 0.1
const BLINK_LOW := 0.6
const WISP_X := 82.0
const WISP_Y := Vector2(112, 26)
const LIGHT := Vector2(0.86, 1.0)  # drżenie zielonego światła

var skin: BattleSkin

var _charge := 0.0
var _goal := 0.0
var _peak := 1
var _t := 0.0
var _flow := 0.0
var _wheel_t := 0.0
var _needle: Array[float] = [0.0, 0.0]
var _speed: Array[float] = [0.0, 0.0]
var _was := false
var _strike_t := CAST_S
var _mats: Array[ShaderMaterial] = []
var _light: TextureRect
var _win: TextureRect
var _dials: Control
var _bolts: Control
var _low: TextureRect


func setup(to: BattleSkin) -> void:
	skin = to
	name = "PanelB"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size = ReelGrid.LAYER_SIZE
	_light = skin.get_node(^"Light") as TextureRect
	_win = skin.get_node(^"Win") as TextureRect
	add_child(_fluid("ecto"))
	_dials = _layer(_draw_dials)
	_dials.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # obracane wskazówki
	add_child(_picture("glass"))
	_bolts = _layer(_draw_bolts)


## Koniec przejścia: łuk nad bębnami, o ile jest ładunek.
func strike() -> void:
	if _goal > 0.0:
		_strike_t = 0.0


func ring_count() -> int:
	return FUSES


## Pokazywany ładunek 0…1 (sonda, testy).
func charge() -> float:
	return _charge


func pose() -> void:
	if skin == null or _light == null:
		return
	if _low == null:
		_add_jars()
	var r := float(skin._mat.get_shader_parameter(&"radius"))
	var fills := PackedFloat32Array()
	for i in 7:
		fills.append(skin.fill_of(skin._spells[i]["id"]) if i < skin._spells.size() else 0.0)
	var tank := lerpf(TANK_FROM, TANK_TO, _charge) if _charge > 0.004 else 0.0
	for m in _mats:
		m.set_shader_parameter(&"t", _flow)
		m.set_shader_parameter(&"level", tank)
		m.set_shader_parameter(&"fill", fills)
	_mats[0].set_shader_parameter(&"radius", r)
	_mats[0].set_shader_parameter(&"wisp", _wisps())
	(get_child(2) as CanvasItem).visible = r > 300.0  # bliki dopiero, gdy krąg minął szkło
	var shiver := 1.0 if Settings.reduce_motion else lerpf(LIGHT.x, LIGHT.y, 0.5 + 0.5 * sin(_flow * 1.9))
	_light.modulate.a *= smoothstep(0.0, 0.35, _charge) * shiver
	if _firing() and not skin.morphing():  # szczeliny ramy i cewki w kolorze prądu
		_win.visible = true
		_win.modulate.a = 1.0 if Settings.reduce_motion or int(_t / BLINK_S) % 2 == 0 else BLINK_LOW
	queue_redraw()
	_dials.queue_redraw()
	_bolts.queue_redraw()


func _process(delta: float) -> void:
	if skin == null or not is_visible_in_tree():
		_was = false
		return
	if not _was:  # wejście: zbiornik napełnia się od zera
		_was = true
		_peak = maxi(1, Run.sand_ticks)
		_charge = 0.0
	if skin.covered():  # za wrotami przejścia – napełnianie widać dopiero po ich rozejściu
		_charge = 0.0
		return
	_read()
	_strike_t += delta
	var calm := Settings.reduce_motion
	_charge = _goal if calm else move_toward(_charge, _goal, CHARGE_RATE * delta)
	_step_needles(0.0 if calm else delta)
	if calm:
		return
	var rush := RUSH if skin.grid.busy() else 1.0
	_t += delta * rush
	_flow = floorf(_t / STEP_S) * STEP_S
	_wheel_t += delta * (WHEEL_FPS.y if skin.grid.busy() else WHEEL_FPS.x * smoothstep(0.0, 0.1, _charge))


func _read() -> void:
	_peak = maxi(_peak, Run.sand_ticks)
	var fuel: Dictionary = skin._data.get("fuel", {})
	if fuel.has("charge"):
		_goal = clampf(float(fuel["charge"]), 0.0, 1.0)
	else:
		_goal = clampf(Run.souls / maxf(1.0, float(DB.balance.get_value("ui.battle_panel.souls_full", 1))), 0.0, 1.0)


## Wskazówki na sprężynie: przelatują cel i wracają.
func _step_needles(delta: float) -> void:
	var goals: Array[float] = [_goal, float(Run.sand_ticks) / _peak]
	for i in GAUGES.size():
		if delta <= 0.0:
			_needle[i] = goals[i]
			_speed[i] = 0.0
			continue
		var d := minf(delta, 0.05)
		_speed[i] += ((goals[i] - _needle[i]) * SPRING - _speed[i] * DAMP) * d
		_needle[i] = clampf(_needle[i] + _speed[i] * d, -0.03, 1.04)


## Trzy dusze krążą w zbiorniku; im mniej ładunku, tym mniej ich zostaje.
func _wisps() -> Array[Vector4]:
	var out: Array[Vector4] = []
	for i in 3:
		var a := _flow * 0.55 + TAU * i / 3.0
		var near := 0.5 + 0.5 * cos(a)
		var at := Vector2(BattleSkin.CENTER.x + sin(a) * WISP_X, WISP_Y.x + sin(_flow * 0.8 + i * 2.1) * WISP_Y.y)
		var on := clampf(_charge * 4.0 - i, 0.0, 1.0)
		out.append(Vector4(at.x, at.y, float((int(_flow * 5.0) + i) % 4), on * lerpf(0.3, 1.0, near)))
	return out


## Trafiona linia albo słój, który właśnie odpalił (`_lit`: id → s od rozbłysku).
func _firing() -> bool:
	return skin.battle.winning() or _strike_t < CAST_S or skin._lit.values().any(func(s: float) -> bool: return s < CAST_S)


func _open(at: Vector2) -> bool:
	return at.distance_to(BattleSkin.CENTER) <= float(skin._mat.get_shader_parameter(&"radius"))


# --- rysowanie -------------------------------------------------------------------------------------------------

func _draw() -> void:
	if skin == null:
		return
	var left := skin.runes()
	for i in FUSES:
		var at := FUSE_AT + Vector2(FUSE_STEP * i, 0)
		if _open(at):
			_cell(self, "fuse", at, 2 if i < left.y else 1)
	if _open(WHEEL_AT + Vector2.ONE * 30.0):
		_cell(self, "wheel", WHEEL_AT, int(_wheel_t) % 6)


func _draw_dials() -> void:
	var tex := UiAssets.texture(StringName(ID % "needle"))
	for i in GAUGES.size():
		if not _open(GAUGES[i]):
			continue
		var shake := 0.0 if Settings.reduce_motion else sin(_t * 23.0 + i) * TREMOR * _needle[i]
		_dials.draw_set_transform(GAUGES[i], (clampf(_needle[i] + shake, -0.03, 1.04) * 2.0 - 1.0) * SWING)
		_dials.draw_texture(tex, -PIVOT)
	_dials.draw_set_transform(Vector2.ZERO)


func _draw_bolts() -> void:
	if skin.morphing() or not skin.shown():
		return
	if _firing():
		_cell(_bolts, "arc", ARC_AT, 0 if Settings.reduce_motion else int(_t * ARC_FPS) % 6)
		return
	if Settings.reduce_motion or _charge <= 0.02:
		return
	for side in 2:
		var u := fposmod(_t - side * SPARK_EVERY_S * 0.42, SPARK_EVERY_S)
		if u < SPARK_S:
			_spark(side, int(u * ARC_FPS + _t) % 6)


func _spark(side: int, frame: int) -> void:
	if side == 1:  # prawa cewka: odbicie w osi panelu
		_bolts.draw_set_transform(Vector2(size.x, 0), 0.0, Vector2(-1, 1))
	_cell(_bolts, "spark", SPARK_AT, frame)
	_bolts.draw_set_transform(Vector2.ZERO)


func _cell(to: Control, part: String, at: Vector2, frame: int) -> void:
	var id := StringName(ID % part)
	var c: Array = UiAssets.entry(id)["cell_size"]
	var cell := Vector2(float(c[0]), float(c[1]))
	to.draw_texture_rect_region(UiAssets.texture(id), Rect2(at, cell), Rect2(Vector2(cell.x * frame, 0), cell))


# --- budowa ----------------------------------------------------------------------------------------------------

## Płyn za ikonami i bliki szkła przed nimi – w bryle ołtarza, więc jadą razem z nim.
func _add_jars() -> void:
	if skin._slab == null or skin._niches == null:
		return
	_low = _fluid("ecto_low")
	skin._slab.add_child(_low)
	skin._slab.move_child(_low, skin._niches.get_index())
	var shine := _picture("glass_low")
	skin._slab.add_child(shine)
	skin._slab.move_child(shine, skin._niches.get_index() + 1)


func _fluid(part: String) -> TextureRect:
	var r := _picture(part)
	var m := ShaderMaterial.new()
	m.shader = FLOW
	m.set_shader_parameter(&"noise_tex", UiAssets.texture(StringName(ID % "noise")))
	m.set_shader_parameter(&"wisp_tex", UiAssets.texture(StringName(ID % "wisp")))
	m.set_shader_parameter(&"size_px", r.size)
	m.set_shader_parameter(&"center", BattleSkin.CENTER)
	m.set_shader_parameter(&"deep", Pal.VOID.lerp(Pal.GRACE_DARK, 0.42))
	m.set_shader_parameter(&"low", Pal.GRACE_DARK)
	m.set_shader_parameter(&"mid", Pal.GRACE)
	m.set_shader_parameter(&"high", Pal.GRACE.lerp(Pal.BONE, 0.62))
	r.material = m
	_mats.append(m)
	return r


func _picture(part: String) -> TextureRect:
	var r := TextureRect.new()
	r.name = part.to_pascal_case()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.texture = UiAssets.texture(StringName(ID % part))
	r.size = r.texture.get_size()
	return r


func _layer(f: Callable) -> Control:
	var l := Control.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size = size
	l.draw.connect(f)
	add_child(l)
	return l
