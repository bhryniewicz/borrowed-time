# MachineSlot – jedno gniazdo ekranu MASZYNY (pixel art, `slot_*` z art/v3/gen_machine_slots.py). Dwa rodzaje:
# - wnęka rodzaju Maszyny (KIND, duża; siatka 62×55 ×4 – grafiki ×3 rysowane ×4/3, piksele zostają całe): stan
#   `ready` – światło w środku, `blocked` – ciemno i plakietka z tym, czego brakuje (waluta albo puste gniazdo),
#   `locked` – krata z kłódką i sylwetka; poziom I–III = romby na zworniku, pas koloru rodziny na półce, liczba
#   zbudowanych `×n`;
# - gniazdo Piwnicy (CELL × liczba miejsc): `used` – Maszyna, `empty` – wolne (przerywany obrys), `sealed` – zamurowane.
# Wyróżnienia: wybrane – ramka `bone`, najechane – `flesh`, `hint` – gniazda, które zajęłaby wskazana Maszyna
# (`bone`; gdy się nie zmieści – `alarm`), `fresh` – światło i romb nowego schematu. Tylko wygląd – nic nie liczy.
class_name MachineSlot
extends Control

const KIND := Vector2(248, 220)
const CELL := Vector2(84, 100)
const CELL_GAP := 2.0
const ICON_KIND := Rect2(40, 28, 168, 168)
const ICON_CELL := Vector4(4, 12, 4, 10)  # odstępy ikony od brzegów gniazda: romby u góry, pas rodziny na dole
const GEM := Rect2(38, 60, 32, 32)  # kryształ w rogu gniazda: x od prawej krawędzi; mały rysunek 32 px
const STRIP := Rect2(20, 204, 208, 8)
const PLATE := 34.0
const BREATH := Vector2(2.4, 0.22)  # oddech światła nowego schematu: okres (s), amplituda

var def: MachineDef
var state := &"empty"
var cells := 0  # 0 – wnęka rodzaju, 1/2/4 – gniazdo Piwnicy
var count := 0
var lack := &""  # ikona brakującej waluty; &"slot" – brak gniazd
var crystal := &"":  # kryształ w gnieździe Maszyny – osobny węzeł (ukryty: SHOW_CRYSTALS_ON_MACHINE)
	set(v):
		if v == crystal:
			return
		crystal = v
		if _gem != null:
			_gem.queue_free()
			_gem = null
		if v != &"" and cells > 0 and MachineView.SHOW_CRYSTALS_ON_MACHINE:
			_gem = UiAssets.boxed(StringName("icon_crystal_%s" % v), GEM.size)
			_gem.position = Vector2(size.x - GEM.position.x, GEM.position.y)
			add_child(_gem)
		queue_redraw()
var selected := false:
	set(v):
		selected = v
		queue_redraw()
var hot := false:
	set(v):
		hot = v
		queue_redraw()
var hint := 0:  # 1 – zajmie to gniazdo, 2 – nie zmieści się
	set(v):
		if v != hint:
			hint = v
			queue_redraw()
var fresh := 0.0:  # siła światła nowego schematu 0…1
	set(v):
		if not is_equal_approx(v, fresh):
			fresh = v
			queue_redraw()

var _gem: TextureRect


static func cell_w(n: int) -> float:
	return CELL.x * n + CELL_GAP * (n - 1)


func _init(p_cells := 0) -> void:
	cells = p_cells
	size = KIND if cells == 0 else Vector2(cell_w(cells), CELL.y)
	custom_minimum_size = size
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	draw_rect(Rect2(Vector2(5, 5), size), Pal.VOID_DEEP)  # twardy cień
	if cells == 0:
		_draw_kind()
	else:
		_draw_cell()
	_draw_frame()


func _tex(id: StringName) -> void:
	draw_texture_rect(UiAssets.texture(id, Vector2i(size)), Rect2(Vector2.ZERO, size), false)


func _draw_kind() -> void:
	_tex(&"slot_kind_lit" if state == &"ready" else &"slot_kind_dark")
	if fresh > 0.0:
		draw_texture_rect(TabBackdrop.soft_disc(), Rect2(37, 19, 174, 178), false, Color(Pal.BONE, 0.6 * fresh))
	var tint := Color.WHITE
	if state == &"blocked":
		tint = Color.WHITE.lerp(Pal.VOID, 0.5)
	elif state == &"locked":
		tint = Color.WHITE.lerp(Pal.VOID, 0.35)
	_draw_icon(ICON_KIND, tint)
	if state == &"locked":
		_tex(&"slot_kind_bars")
	var fam: Color = _family_color()
	draw_rect(STRIP, fam if state != &"locked" else fam.lerp(Pal.VOID, 0.7))
	_draw_tier(Vector2(KIND.x * 0.5, 14), 6.0, state != &"locked")
	if count > 0:
		_draw_count()
	if lack != &"":
		_draw_lack()
	if fresh > 0.0:
		_diamond(Vector2(KIND.x - 28, 30), 11.0, Pal.INK)
		_diamond(Vector2(KIND.x - 28, 30), 8.0, Pal.BONE)


func _draw_cell() -> void:
	match state:
		&"sealed":
			_tex(&"slot_floor_sealed")
			return
		&"empty":
			_tex(&"slot_floor_empty")
			return
	_tex(StringName("slot_floor_%d" % cells))
	_draw_icon(Rect2(ICON_CELL.x, ICON_CELL.y, size.x - ICON_CELL.x - ICON_CELL.z, size.y - ICON_CELL.y - ICON_CELL.w))
	draw_rect(Rect2(10, 92, size.x - 20, 4), _family_color())
	_draw_tier(Vector2(size.x * 0.5, 6), 4.0, true)
	if _gem != null:
		draw_rect(_gem.get_rect().grow(2), Pal.VOID)


## Barwa rodziny pułapki – ta sama, co światło jej kamienia.
func _family_color() -> Color:
	return (MachineFamilyStones.LIGHT.get(def.family, {}) as Dictionary).get("main", Pal.PANEL)


## Ikona Maszyny: sam rysunek (bez pustego marginesu pliku) na środku pola, w największej całej skali, jaka się mieści.
func _draw_icon(box: Rect2, tint := Color.WHITE) -> void:
	var tex := UiAssets.texture(def.icon_id)
	var src := CellarArt.bbox(tex, String(def.icon_id))
	var k := maxf(1.0, floorf(minf(box.size.x / src.size.x, box.size.y / src.size.y)))
	draw_texture_rect_region(tex, Rect2((box.get_center() - src.size * k * 0.5).round(), src.size * k), src, tint)


## Poziom Maszyny: 1–3 romby.
func _draw_tier(c: Vector2, r: float, lit: bool) -> void:
	var step := r * 2.0 + 4.0
	draw_rect(Rect2(c.x - step * def.tier * 0.5 - 3, c.y - r - 3, step * def.tier + 6, r * 2.0 + 6), Pal.VOID)
	for i in def.tier:
		_diamond(c + Vector2((i - (def.tier - 1) * 0.5) * step, 0), r, Pal.BONE if lit else Pal.FLESH_DARK)


func _diamond(c: Vector2, r: float, col: Color) -> void:
	var n := int(r)
	for y in range(-n, n + 1):  # schodki po pikselu – bez antyaliasingu
		var w := n - absi(y)
		draw_rect(Rect2(roundf(c.x) - w, roundf(c.y) + y, w * 2 + 1, 1), col)


func _plate(at: Vector2, w: float, edge: Color) -> void:
	draw_rect(Rect2(at, Vector2(w, PLATE)), Pal.INK)
	draw_rect(Rect2(at + Vector2(2, 2), Vector2(w - 4, PLATE - 4)), edge)
	draw_rect(Rect2(at + Vector2(4, 4), Vector2(w - 8, PLATE - 8)), Pal.VOID)


func _draw_count() -> void:
	var f := get_theme_font(&"font", &"LabelLabel")
	var s := "×%d" % count
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 18
	var at := Vector2(KIND.x - w - 8, KIND.y - PLATE - 22)
	_plate(at, w, Pal.BONE_SHADE)
	draw_string(f, at + Vector2(9, 23), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Pal.BONE)


## Czego brakuje: ikona waluty albo puste gniazdo w ramce `alarm`.
func _draw_lack() -> void:
	var at := Vector2(8, KIND.y - PLATE - 22)
	_plate(at, PLATE, Pal.ALARM)
	var box := Rect2(at + Vector2(6, 6), Vector2(PLATE - 12, PLATE - 12))
	if lack == &"slot":
		for r: Rect2 in [Rect2(box.position, Vector2(4, 22)), Rect2(box.position + Vector2(18, 0), Vector2(4, 22)),
				Rect2(box.position, Vector2(22, 4)), Rect2(box.position + Vector2(0, 18), Vector2(22, 4))]:
			draw_rect(r, Pal.BONE)
		return
	var tex := UiAssets.texture(lack)
	draw_texture_rect(tex, MachineSheet._fit_rect(tex, box), false)


func _draw_frame() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if hint > 0:
		_ring(r.grow(-1), Pal.ALARM if hint == 2 else Pal.BONE_SHADE, 3.0)
	if selected:
		_ring(r.grow(6), Pal.INK, 3.0)
		_ring(r.grow(3), Pal.BONE, 3.0)
	elif hot:
		_ring(r.grow(3), Pal.FLESH, 3.0)


func _ring(r: Rect2, col: Color, w: float) -> void:
	draw_rect(Rect2(r.position, Vector2(r.size.x, w)), col)
	draw_rect(Rect2(r.position.x, r.end.y - w, r.size.x, w), col)
	draw_rect(Rect2(r.position, Vector2(w, r.size.y)), col)
	draw_rect(Rect2(r.end.x - w, r.position.y, w, r.size.y), col)
