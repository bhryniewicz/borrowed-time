# MachineBuildSlot – jeden kamienny slot Maszyny w spisie MASZYNY (26.12.2026, wytyczne autora): rysunek Maszyny we
# wnęce (ta sama bryła, która stanie w Piwnicy), nazwa, poziom (romby), koszt ikonami z liczbami i pole ZBUDUJ. Tu i
# tylko tu się buduje; karta Maszyny jest dla stojącej sztuki.
# Stany: `ready` – światło we wnęce, pole ZBUDUJ w kolorze krwi; `blocked` – przygaszony rysunek, szare pole z powodem
# odmowy z logiki, brakujące zasoby liczbą `alarm` w ramce; `locked` – sylwetka i kłódka, bez ceny. Stojąca Maszyna –
# plakietka `STOI ×n`. Dwa układy (`a` – rząd czterech, `b` – siatka 2×2): geometria w build-slot.json.
# Czas w cenie = zegarek (rysunek ClockNiche.MINI). Tylko wygląd: dane podaje MachinesScreen (`show_state`).
class_name MachineBuildSlot
extends Control

signal build_pressed(machine: StringName)
signal art_pressed(machine: StringName)
signal pointed(machine: StringName, on: bool)

const GEO_PATH := "res://assets/ui/machines/build/build-slot.json"
const ART_PX := 128.0
const ART_FOOT := Vector2(64, 125)  # podstawa bryły w pliku 128 px
const FOOT_GAP := 12.0  # od dołu wnęki
const ART_LIT := 1.3
const LOCKED := 0.88  # przygaszony kamień Maszyny bez schematu
const SHADOW := Vector2(6, 6)
const COST_ICON := Vector2(32, 40)
const CLOCK_PX := 4.0  # MINI 8×8 → 32 px
const LOCK := Vector2(88, 108)
const CHAMFER := 12.0
const SHAKE_S := 0.28
const SHAKE_PX := 8.0
const PRESS := Vector2(0, 3)
const BREATH := Vector2(2.4, 0.22)

static var _geo: Dictionary = {}

var def: MachineDef
var state := &"locked"
var fresh := 0.0:
	set(v):
		if not is_equal_approx(v, fresh):
			fresh = v
			queue_redraw()
			_top.queue_redraw()
var hot := false:
	set(v):
		if v != hot:
			hot = v
			_top.queue_redraw()

var _g: Dictionary = {}
var _layout: StringName
var _title := ""
var _count := 0
var _why := ""
var _costs: Array = []  # [klucz, tekst, brakuje]
var _art: TextureRect
var _anim: UiAnim
var _top: Control
var _button: Button
var _home := Vector2.ZERO
var _shake := SHAKE_S


static func geo(layout: StringName) -> Dictionary:
	if _geo.is_empty():
		_geo = JSON.parse_string(FileAccess.get_file_as_string(GEO_PATH))
	return _geo[String(layout)]


static func slot_size(layout: StringName) -> Vector2:
	var s: Array = geo(layout)["size"]
	return Vector2(s[0], s[1])


func _init(p_def: MachineDef, p_layout: StringName) -> void:
	def = p_def
	_layout = p_layout
	_g = geo(p_layout)
	name = "Hit_%s" % def.id
	size = slot_size(p_layout)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_entered.connect(func() -> void: pointed.emit(def.id, true))
	mouse_exited.connect(func() -> void: pointed.emit(def.id, false))
	var win := _rect("window")
	var clip := Control.new()  # rysunek nie wychodzi poza wnękę
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.position = win.position
	clip.size = win.size
	add_child(clip)
	var k := float(_g["machine"])
	_art = TextureRect.new()
	_art.name = "Art"
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.texture = UiAssets.texture(def.art_id, Vector2i(int(ART_PX), int(ART_PX)))
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.size = Vector2.ONE * ART_PX * k
	_art.position = (Vector2(win.size.x * 0.5, win.size.y - FOOT_GAP) - ART_FOOT * k).round()
	clip.add_child(_art)
	_anim = UiAnim.new(_art)
	_art.add_child(_anim)
	_top = Control.new()
	_top.name = "Top"
	_top.size = size
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.draw.connect(_draw_top)
	add_child(_top)
	_make_button()


func _make_button() -> void:
	_button = Button.new()
	_button.name = "Buy_%s" % def.id
	_button.focus_mode = Control.FOCUS_NONE
	_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var r := _rect("build")
	_button.position = r.position
	_button.size = r.size
	for st: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled", &"hover_pressed"]:
		_button.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	_button.draw.connect(_draw_button)
	_button.mouse_entered.connect(func() -> void:
		AudioHub.play("ui_hover")
		pointed.emit(def.id, true))
	_button.mouse_exited.connect(func() -> void: pointed.emit(def.id, false))
	_button.pressed.connect(func() -> void: build_pressed.emit(def.id))
	add_child(_button)


func _rect(key: String) -> Rect2:
	var r: Array = _g[key]
	return Rect2(r[0], r[1], r[2], r[3])


func button() -> Button:
	return _button


## `d`: state, title, count (ile stoi), why (powód odmowy, gotowy tekst), costs [[klucz waluty, tekst, brakuje]].
func show_state(d: Dictionary) -> void:
	state = d["state"]
	_title = d["title"]
	_count = d["count"]
	_why = d["why"]
	_costs = d["costs"]
	var locked := state == &"locked"
	_button.visible = not locked
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _count > 0 else Control.CURSOR_ARROW
	var k := 0.6 if state == &"blocked" else ART_LIT
	_art.modulate = Pal.VOID_DEEP if locked else Color(k, k, k)
	if locked:
		_anim.stop()
	else:
		_anim.play(def.art_id, &"idle")
	queue_redraw()
	_button.queue_redraw()
	_top.queue_redraw()


## Odmowa: slot drga („Ogranicz ruch” – tylko dźwięk).
func deny() -> void:
	AudioHub.play("ui_error" if state != &"locked" else "ui_lock")
	if Settings.reduce_motion:
		return
	if _shake >= SHAKE_S:
		_home = position
	_shake = 0.0


func _process(delta: float) -> void:
	if _shake >= SHAKE_S:
		return
	_shake = minf(SHAKE_S, _shake + delta)
	var d := 1.0 - _shake / SHAKE_S
	position = _home + Vector2(snappedf(SHAKE_PX * d * sin(_shake * 60.0), 2.0), 0)


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		art_pressed.emit(def.id)


# --- rysunek -------------------------------------------------------------------------------------------------------

func _draw() -> void:
	var tex := UiAssets.texture(StringName("mbuild_slot_%s%s" % [_layout, "_dark" if state == &"blocked" else ""]))
	draw_texture(tex, SHADOW, Pal.INK)
	draw_texture(tex, Vector2.ZERO, Color.WHITE if state != &"locked" else Color(LOCKED, LOCKED, LOCKED))
	var win := _rect("window")
	if fresh > 0.0:
		draw_texture_rect(TabBackdrop.soft_disc(), win.grow(-8), false, Color(Pal.BONE, 0.6 * fresh))
	_draw_name()
	if state != &"locked":
		_draw_costs()


func _draw_name() -> void:
	var f := get_theme_font(&"font", &"LabelTitle")
	var r := _rect("name")
	var tier: Array = _g["tier"]
	var lit := state != &"locked"
	var px := 24 if f.get_string_size(_title.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x <= r.size.x else 16
	var col: Color = {&"ready": Pal.BONE, &"blocked": Pal.FLESH}.get(state, Pal.FLESH_DARK)
	var step := 24.0
	var x := float(tier[0]) - (step * (def.tier - 1) * 0.5 if _centered() else -10.0)
	if _centered():
		text_mid(self, f, _title, Vector2(r.get_center().x, r.position.y + 25), px, col)
	else:
		_text(f, _title, Vector2(r.position.x, r.position.y + 25), px, col)
	for i in def.tier:
		diamond(self, Vector2(x + step * i, float(tier[1])), 8, Pal.VOID)
		diamond(self, Vector2(x + step * i, float(tier[1])), 6, Pal.BONE_SHADE if lit else Pal.FLESH_DARK)
	if not lit:  # zamiast ceny i pola budowy
		var no := tr("UI_NO_SCHEMATIC")
		if _centered():
			text_mid(self, f, no, _rect("cost").get_center() + Vector2(0, 6), 16, Pal.FLESH_DARK)
		else:
			var b := _rect("build")
			text_mid(self, f, no, Vector2(b.get_center().x, b.get_center().y + 6), 16, Pal.FLESH_DARK)


func _centered() -> bool:
	return _layout == &"a"


func _text(f: Font, s: String, at: Vector2, px: int, col: Color) -> void:
	draw_string(f, at + Vector2(2, 2), s.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, px, Pal.INK)
	draw_string(f, at, s.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


## Pola ceny: ikona nad liczbą; w układzie `a` obok siebie, w `b` jedno pod drugim.
func _draw_costs() -> void:
	var r := _rect("cost")
	var f := get_theme_font(&"font", &"LabelTitle")
	var n := maxi(1, _costs.size())
	var side := r.size.x > r.size.y
	var cell := Vector2(r.size.x / n, r.size.y) if side else Vector2(r.size.x, r.size.y / maxi(3, n))
	var start := r.position if side else r.position + Vector2(0, (r.size.y - cell.y * n) * 0.5)
	if _costs.is_empty():
		text_mid(self, f, tr("UI_PRICE_FREE"), r.get_center() + Vector2(0, 8), 24, Pal.BONE)
	for i in _costs.size():
		var c := Rect2(start + (Vector2(cell.x * i, 0) if side else Vector2(0, cell.y * i)), cell)
		var mid := c.get_center().round()
		var poor := bool(_costs[i][2])
		var box := Rect2(mid - Vector2(COST_ICON.x * 0.5, 38), COST_ICON)
		_draw_currency(str(_costs[i][0]), box)
		text_mid(self, f, str(_costs[i][1]), mid + Vector2(0, 32), 24, Pal.ALARM if poor else Pal.BONE)
		if poor:  # nie tylko kolor: ramka wokół brakującego zasobu
			var w := minf(cell.x - 8.0, 86.0)
			_box(self, Rect2(mid - Vector2(roundf(w * 0.5), 44), Vector2(roundf(w), 88)), Pal.ALARM, 2.0)


func _draw_currency(key: String, box: Rect2) -> void:
	if key == "sand_s":
		var w := CLOCK_PX * ClockNiche.MINI.size()
		var at := box.position + (box.size - Vector2(w, w)) * 0.5
		draw_clock(self, at.round(), CLOCK_PX)
		return
	var id := StringName({"blood": "icon_blood", "souls": "icon_soul", "scrap": "icon_scrap"}.get(key, "icon_blood"))
	var tex := UiAssets.texture(id)
	if key == "souls":  # rysunek ma szeroki margines w pliku
		box = box.grow(8)
	var s := tex.get_size() * minf(box.size.x / tex.get_width(), box.size.y / tex.get_height())
	draw_texture_rect(tex, Rect2((box.position + (box.size - s) * 0.5).round(), s.round()), false)


func _draw_top() -> void:
	var win := _rect("window")
	var f := get_theme_font(&"font", &"LabelLabel")
	if state == &"locked":
		_top.draw_texture_rect(UiAssets.texture(&"mbuild_lock"), Rect2((win.get_center() - LOCK * 0.5
			+ Vector2(0, 40)).round(), LOCK), false)
	if _count > 0:
		var s := tr("UI_MACHINES_STANDS_FMT").format({"n": _count})
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 24
		var r := Rect2(win.position + Vector2(10, 10), Vector2(w, 34))
		_top.draw_rect(r.grow(2), Pal.INK)
		_top.draw_rect(r, Pal.BONE_SHADE)
		_top.draw_rect(r.grow(-2), Pal.VOID)
		_top.draw_string(f, r.position + Vector2(12, 23), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Pal.BONE)
	if fresh > 0.0:
		var c := Vector2(win.end.x - 26, win.position.y + 26)
		diamond(_top, c, 13, Pal.INK)
		diamond(_top, c, 10, Pal.BONE)
	if hot:
		stone_ring(_top, Rect2(Vector2.ZERO, size), Pal.FLESH if state != &"locked" else Pal.FLESH_DARK, 2.0)


func _draw_button() -> void:
	var f := get_theme_font(&"font", &"LabelTitle")
	var r := Rect2(Vector2.ZERO, _button.size)
	var on := state == &"ready"
	var down := on and _button.get_draw_mode() in [BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED]
	_button.draw_rect(Rect2(r.position + Vector2(4, 4), r.size), Pal.INK)
	if down:
		r.position += PRESS
	_button.draw_rect(r, Pal.VOID)
	var face := r.grow(-2)
	_button.draw_rect(face, Pal.BLOOD if on else Pal.VOID_2)
	_button.draw_rect(Rect2(face.position, Vector2(face.size.x, 4)), Pal.ALARM if on else Pal.WALL_SEAM)
	_button.draw_rect(Rect2(face.position + Vector2(0, face.size.y - 4), Vector2(face.size.x, 4)),
		Pal.SCAB if on else Pal.VOID)
	if _button.is_hovered():
		_box(_button, r.grow(2), Pal.BONE if on else Pal.FLESH_DARK, 2.0)
	var mid := r.get_center()
	if on or _why == "":
		text_mid(_button, f, tr("UI_BUILD"), mid + Vector2(0, 9), 24, Pal.BONE if on else Pal.FLESH_DARK)
	else:
		text_mid(_button, f, tr("UI_BUILD"), mid + Vector2(0, -1), 24, Pal.FLESH_DARK)
		text_mid(_button, f, _why, mid + Vector2(0, 20), 16, Pal.ALARM)


# --- wspólne kształty ----------------------------------------------------------------------------------------------

## Napis WIELKIMI LITERAMI na środku `at` (linia bazowa) z twardym cieniem.
static func text_mid(ci: CanvasItem, f: Font, s: String, at: Vector2, px: int, col: Color) -> void:
	var t := s.to_upper()
	var x := roundf(at.x - f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * 0.5)
	ci.draw_string(f, Vector2(x + 2, at.y + 2), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Pal.INK)
	ci.draw_string(f, Vector2(x, at.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


static func diamond(ci: CanvasItem, c: Vector2, n: int, col: Color) -> void:
	for y in range(-n, n + 1):  # schodki po pikselu – bez antyaliasingu
		var w := n - absi(y)
		ci.draw_rect(Rect2(roundf(c.x) - w, roundf(c.y) + y, w * 2 + 1, 1), col)


## Zegarek czasu (rysunek ClockNiche.MINI) z obrysem `void`.
static func draw_clock(ci: CanvasItem, at: Vector2, px: float) -> void:
	var col := {"#": Pal.FLESH_DARK, "o": Pal.BONE, "x": Pal.VOID}
	for y in ClockNiche.MINI.size():
		for x in ClockNiche.MINI[y].length():
			if col.has(ClockNiche.MINI[y][x]):
				ci.draw_rect(Rect2(at + Vector2(x, y) * px, Vector2(px, px)), col[ClockNiche.MINI[y][x]])


## Obwódka po krawędzi kamienia (ścięte rogi).
static func stone_ring(ci: CanvasItem, r: Rect2, col: Color, w: float) -> void:
	var pts := CharStoneRow._chamfer(r.grow(-w * 0.5), CHAMFER)
	pts.append(pts[0])
	ci.draw_polyline(pts, col, w)


static func _box(ci: CanvasItem, r: Rect2, col: Color, w: float) -> void:
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x, w)), col)
	ci.draw_rect(Rect2(r.position.x, r.end.y - w, r.size.x, w), col)
	ci.draw_rect(Rect2(r.position, Vector2(w, r.size.y)), col)
	ci.draw_rect(Rect2(r.end.x - w, r.position.y, w, r.size.y), col)
