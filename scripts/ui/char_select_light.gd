# Snop światła z góry na wybraną postać (wybór postaci „Szereg skazańców”, 18.12.2026): trapez z miękkimi bokami
# i pionowym wygaszaniem, jaśniejszy rdzeń, plama na posadzce i pył w snopie. Rysowane wielokątami z alfą
# w wierzchołkach (jak SoftLight) na warstwie BLEND_MODE_ADD. Kolory podaje ekran (Pal – barwy promienia
# przywołania Maszyn, MachineSummonFx.colors_for); `power` 0..1 – zgaszenie / zapalenie przy zmianie postaci.
# „Ogranicz ruch”: pył stoi.
class_name CharSelectLight
extends Control

const TOP := -20.0
const W_TOP := 150.0
const W_BOT := 520.0
const STRENGTH := 0.55
const CORE_A := 0.3
const POOL := Vector2(250, 42)
const POOL_A := 0.65
const DUST_N := 70
const DUST_A := 0.6
const DUST_SPEED := 14.0  # px/s w górę
## Profil w poprzek snopu (u od −1 do 1 → alfa względna).
const ACROSS := [[-1.0, 0.0], [-0.72, 0.55], [-0.3, 0.92], [0.0, 1.0], [0.3, 0.92], [0.72, 0.55], [1.0, 0.0]]
const ROWS := 10

var cx := 960.0
var feet := 690.0
var outer := Pal.BONE_SHADE
var core := Pal.BONE
var dust := Pal.BONE
var power := 1.0:
	set(v):
		power = v
		queue_redraw()

var _t := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m


func set_colors(c_outer: Color, c_core: Color, c_dust: Color) -> void:
	outer = c_outer
	core = c_core
	dust = c_dust
	queue_redraw()


func _process(delta: float) -> void:
	if Settings.reduce_motion or power <= 0.0:
		return
	_t += delta
	queue_redraw()


func _draw() -> void:
	if power <= 0.0:
		return
	var bottom := feet + 30.0
	_trapezoid(W_TOP, W_BOT, bottom, Color(outer, STRENGTH * power))
	_trapezoid(W_TOP * 0.4, W_BOT * 0.5, bottom, Color(core, CORE_A * power))
	SoftLight.disc(self, Vector2(cx, feet + 2.0), POOL.x, Color(outer, POOL_A * power), Vector2(1.0, POOL.y / POOL.x))
	SoftLight.disc(self, Vector2(cx, feet + 2.0), POOL.x * 0.5, Color(core, 0.25 * power),
		Vector2(1.0, POOL.y / POOL.x))
	_dust(bottom)


## Trapez od TOP do `bottom`: w poprzek profil ACROSS, w pionie 1 → 0,45, ostatnie 12 % do zera.
func _trapezoid(w0: float, w1: float, bottom: float, col: Color) -> void:
	var h := bottom - TOP
	for r in ROWS:
		var v0 := float(r) / ROWS
		var v1 := float(r + 1) / ROWS
		var y0 := TOP + h * v0
		var y1 := TOP + h * v1
		var hw0 := lerpf(w0, w1, v0) * 0.5
		var hw1 := lerpf(w0, w1, v1) * 0.5
		var a0 := _vfade(v0)
		var a1 := _vfade(v1)
		for k in ACROSS.size() - 1:
			var u0: float = ACROSS[k][0]
			var u1: float = ACROSS[k + 1][0]
			var p0: float = ACROSS[k][1]
			var p1: float = ACROSS[k + 1][1]
			draw_polygon(PackedVector2Array([Vector2(cx + u0 * hw0, y0), Vector2(cx + u1 * hw0, y0),
				Vector2(cx + u1 * hw1, y1), Vector2(cx + u0 * hw1, y1)]), PackedColorArray([
				Color(col, col.a * a0 * p0), Color(col, col.a * a0 * p1), Color(col, col.a * a1 * p1),
				Color(col, col.a * a1 * p0)]))


static func _vfade(v: float) -> float:
	var a := 1.0 - 0.55 * v
	return a * clampf((1.0 - v) / 0.12, 0.0, 1.0)


## Pył: stałe ziarna (hash indeksu – bez globalnego RNG), dryf w górę i migotanie.
func _dust(bottom: float) -> void:
	var h := bottom - 60.0
	for i in DUST_N:
		var rx := _hash(i * 3 + 1)
		var ry := _hash(i * 3 + 2)
		var rs := _hash(i * 3 + 3)
		var y := fposmod(ry * h - _t * DUST_SPEED * (0.5 + rs), h) + 20.0
		var v := clampf((y - TOP) / (bottom - TOP), 0.0, 1.0)
		var half := lerpf(W_TOP, W_BOT, v) * 0.5 * 0.85
		var x := cx + (rx * 2.0 - 1.0) * half + sin(_t * 0.7 + float(i)) * 3.0
		var tw := 0.55 + 0.45 * sin(_t * (1.0 + rs * 2.0) + float(i) * 1.7)
		var a := DUST_A * power * (0.35 + 0.5 * rs) * tw * _vfade(v)
		var r := 1.0 + rs * 1.2
		SoftLight.disc(self, Vector2(x, y), r * 2.2, Color(dust, a), Vector2.ONE, 8)


static func _hash(n: int) -> float:
	return fposmod(sin(float(n) * 12.9898) * 43758.5453, 1.0)
