# PanelEdgeLight – światło padające z prawego panelu (automatu) na pole gry (21.12.2026, uwaga autora: dawna łuna
# `reel_morph_poswiata` ×3 NEAREST to ditherowa kratka – „kwadraciki” z bliska). Teraz gładko: wielokąty z alfą
# w wierzchołkach (jak SoftLight) – najjaśniej przy krawędzi panelu, gaśnie w lewo na `width` px. Dwie warstwy:
# podbarwienie (zwykłe mieszanie, `blood` → `scab`) i światło (BLEND_MODE_ADD, `alarm`) tuż przy krawędzi.
# Nierówności jak od świec: wolne fale jasności i zasięgu wzdłuż krawędzi; „oddychanie” ±~7 % (okres kilka s).
# „Ogranicz ruch” – obraz statyczny (czas zamrożony). Tryb bonus: ReelBonus podaje `boost` (łuna przemiany 0..1).
# To efekt świetlny na ilustracji świata (filtr liniowy) – gradient dozwolony; kolory tylko z `Pal`.
# Rysuje w układzie panelu: x = 0 to lewa krawędź panelu, światło na x < 0 (rama panelu rysuje się nad nim).
# Skórka elektryczna bonusu (`volt`): łuna przechodzi z czerwieni w `volt` razem z `boost`.
class_name PanelEdgeLight
extends Control

## Wariant natężenia: &"calm" (domyślny, spokojny) albo &"strong" (mocniejszy). Sonda: `--light=a|b`.
static var variant: StringName = &"calm"

## [zasięg px, alfa podbarwienia, alfa światła ADD, zasięg światła ADD (część zasięgu)]
const VARIANTS := {
	&"calm": [165.0, 0.17, 0.12, 0.60],
	&"strong": [205.0, 0.26, 0.20, 0.66],
}
## profil spadku w poprzek (u = odległość od krawędzi / zasięg → alfa względna) – przybliżenie gaussa
const FALLOFF := [[0.0, 1.0], [0.04, 0.8], [0.12, 0.55], [0.28, 0.3], [0.5, 0.12], [0.75, 0.035], [1.0, 0.0]]
const ROW_H := 20.0
const BREATH := [[4.7, 0.05], [1.9, 0.02]]  # [okres s, amplituda] – razem ±7 %
const BONUS_GAIN := 0.9  # mnożnik jasności w bonusie: 1 + BONUS_GAIN × boost
const VOLT_GAIN := -0.5  # błękit świeci dużo mocniej niż czerwień – w bonusie elektrycznym ciszej
const BONUS_REACH := 0.25  # dodatkowy zasięg w bonusie: × (1 + BONUS_REACH × boost)

## łuna przemiany automatu bonusowego (0 = zwykły automat); ustawia ReelBonus
var boost := 0.0:
	set(v):
		if not is_equal_approx(v, boost):
			boost = v
			_dirty = true

## bonus w skórce elektrycznej – barwa prądu zamiast czerwieni
var volt := false

var _t := 0.0
var _add: Control
var _dirty := true


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_add = Control.new()
	_add.name = "Add"
	_add.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_add.material = m
	_add.draw.connect(_draw_add)
	add_child(_add)


func _process(delta: float) -> void:
	if not Settings.reduce_motion:
		_t += delta
		_dirty = true
	elif _t != 0.0:
		_t = 0.0
		_dirty = true
	if _dirty:
		_dirty = false
		queue_redraw()
		_add.queue_redraw()


func _params() -> Array:
	return VARIANTS.get(variant, VARIANTS[&"calm"])


## Jasność całości: oddychanie × bonus.
func _level() -> float:
	var k := 1.0
	for b: Array in BREATH:
		k += float(b[1]) * sin(TAU * _t / float(b[0]))
	return k * (1.0 + (VOLT_GAIN if volt else BONUS_GAIN) * clampf(boost, 0.0, 1.2))


## Nierówność wzdłuż krawędzi (jak od świec) – jasność i zasięg w wierszu `y`; wolne, płynne fale.
func _row(y: float) -> Vector2:
	var b := 1.0 + 0.08 * sin(y * 0.0105 + _t * 0.3) + 0.04 * sin(y * 0.031 - _t * 0.5 + 1.3)
	b += 0.22 * exp(-pow((y - 250.0) / 150.0, 2.0))  # świeczniki w górnej części sali – cieplej
	var r := 1.0 + 0.07 * sin(y * 0.0072 - _t * 0.25 + 0.7) + 0.03 * sin(y * 0.023 + _t * 0.45)
	return Vector2(b, r)


func _height() -> float:
	return maxf(get_viewport_rect().size.y, 1080.0)


## Pas gradientu w poprzek, wiersz po wierszu (wierzchołki z alfą – interpolacja daje gładki spadek, brzeg alfa 0).
func _band(ci: CanvasItem, reach: float, col_in: Color, col_out: Color, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var h := _height()
	var rows := int(ceilf(h / ROW_H))
	var prev: Array = []
	for j in rows + 1:
		var y := minf(float(j) * ROW_H, h)
		var rw := _row(y)
		var cur: Array = []
		for f: Array in FALLOFF:
			var u: float = f[0]
			var c := col_in.lerp(col_out, u)
			c.a = clampf(alpha * float(f[1]) * rw.x, 0.0, 1.0)
			cur.append([Vector2(-u * reach * rw.y, y), c])
		if not prev.is_empty():
			for i in FALLOFF.size() - 1:
				ci.draw_polygon(PackedVector2Array([prev[i][0], prev[i + 1][0], cur[i + 1][0], cur[i][0]]),
					PackedColorArray([prev[i][1], prev[i + 1][1], cur[i + 1][1], cur[i][1]]))
		prev = cur


## Barwa łuny: czerwona, a w bonusie elektrycznym – `to` (w pełni przy połowie `boost`).
func _hue(base: Color, to: Color) -> Color:
	return base.lerp(to, clampf(boost * 2.0, 0.0, 1.0)) if volt else base


func _reach() -> float:
	return float(_params()[0]) * (1.0 + BONUS_REACH * clampf(boost, 0.0, 1.2))


func _draw() -> void:
	var p := _params()
	_band(self, _reach(), _hue(Pal.BLOOD, Pal.VOLT_DARK), _hue(Pal.SCAB, Pal.VOLT_DARK),
		float(p[1]) * _level())


func _draw_add() -> void:
	var p := _params()
	_band(_add, _reach() * float(p[3]), _hue(Pal.ALARM, Pal.VOLT), _hue(Pal.BLOOD, Pal.VOLT_DARK),
		float(p[2]) * _level())
