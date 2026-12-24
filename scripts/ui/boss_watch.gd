# BossWatch – PRÓBA (autor 24.12.2026 chce zobaczyć w grze; domyślnie WYŁĄCZONY, włącza go sonda `--watch=1`):
# zegarek kieszonkowy z czerwoną tarczą – jedna wskazówka, czerwony sektor = czas, który został. Rysowany w kodzie na
# siatce CELLS (piksel = U px ekranu), płaskie kolory palety. Wisi u góry, na prawo od paska życia bossa.
# Pełna tarcza = czas w chwili wejścia bossa; dolany czas tarczy nie przepełnia. Czyta tylko Hourglass.
class_name BossWatch
extends Control

const ENABLED := false
const U := 3.0
const CELLS := Vector2i(41, 49)
const MID := Vector2(20, 28)
const R_OUT := 19.5  # koperta z obrysem
const R_CASE := 18.5
const R_IN := 15.5
const R_FACE := 14.5
const GAP := 26.0  # od paska bossa
const STEPS := 60

var hud: PhaseHud
var _full_s := 0.0
var _step := -1
var _tex: ImageTexture


static func attach(phase_hud: PhaseHud) -> BossWatch:
	var w := BossWatch.new()
	w.hud = phase_hud
	phase_hud.add_child(w)
	return w


func _init() -> void:
	name = "BossWatch"
	size = Vector2(CELLS) * U
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false


func _process(_delta: float) -> void:
	visible = hud.boss.visible
	if not visible:
		_full_s = 0.0
		return
	var left := Hourglass.sand_s()
	if _full_s <= 0.0:
		_full_s = maxf(1.0, left)
	position = Vector2(hud.boss.position.x + PhaseBossBar.FULL.x + GAP, 0)
	var step := ceili(clampf(left / _full_s, 0.0, 1.0) * STEPS)
	if step != _step:
		_step = step
		_tex = ImageTexture.create_from_image(_paint(float(step) / STEPS))
		queue_redraw()


func _draw() -> void:
	if _tex != null:
		draw_texture_rect(_tex, Rect2(Vector2.ZERO, size), false)


static func _paint(frac: float) -> Image:
	var img := Image.create_empty(CELLS.x, CELLS.y, false, Image.FORMAT_RGBA8)
	var tip := Vector2.from_angle(frac * TAU - PI * 0.5)
	for y in CELLS.y:
		for x in CELLS.x:
			var p := Vector2(x, y) - MID
			var c := _face(p, frac) if p.length() < R_IN else _case(p)
			if c.a > 0.0:
				img.set_pixel(x, y, c)
	for i in range(-5, 13):  # wskazówka: obrys i trzon, na końcu szersza
		var at := MID + tip * i
		var w := 2 if i in [9, 10] else 1
		img.fill_rect(Rect2i(Vector2i(at.round()) - Vector2i(w, w), Vector2i.ONE * (w * 2 + 1)), Pal.VOID)
	for i in range(-4, 12):
		img.set_pixelv(Vector2i((MID + tip * i).round()), Pal.BONE)
	img.fill_rect(Rect2i(Vector2i(MID) - Vector2i(2, 2), Vector2i(5, 5)), Pal.VOID)
	img.fill_rect(Rect2i(Vector2i(MID) - Vector2i(1, 1), Vector2i(3, 3)), Pal.BONE)
	return img


## Tarcza: czerwień w sektorze czasu, który został (od godziny dwunastej), reszta ciemna; kreski godzin.
static func _face(p: Vector2, frac: float) -> Color:
	var r := p.length()
	if r >= R_FACE:
		return Pal.VOID
	var a := fposmod(p.angle() + PI * 0.5, TAU)
	var lit := frac > 0.0 and a <= frac * TAU
	var near := absf(wrapf(a, -TAU / 24.0, TAU / 24.0)) * r
	var quarter := absf(wrapf(a, -PI * 0.25, PI * 0.25)) * r < 1.0
	if r > (9.5 if quarter else 11.5) and r < 13.5 and near < (1.0 if quarter else 0.6):
		return Pal.VOID if lit else Pal.ASH_LIGHT
	if not lit:
		return Pal.VOID_2
	return Pal.BLOOD if r > 12.5 or p.y > 8.0 else Pal.ALARM


## Koperta, koronka i pałąk.
static func _case(p: Vector2) -> Color:
	var r := p.length()
	if r < R_CASE:
		return Pal.ASH_LIGHT if p.x + p.y < -14.0 else (Pal.WALL_SEAM if p.x + p.y > 12.0 else Pal.PANEL)
	if r < R_OUT:
		return Pal.VOID
	if absf(p.x) <= 3.0 and p.y < 0.0 and p.y > -22.0:
		return Pal.VOID if absf(p.x) > 2.0 else (Pal.FLESH if p.x < 0.0 else Pal.FLESH_DARK)
	var ring := (p - Vector2(0, -24)).length()
	if ring < 4.6 and ring > 1.4:
		return Pal.PANEL if ring > 2.4 and ring < 3.6 else Pal.VOID
	return Color(Pal.VOID, 0.0)
