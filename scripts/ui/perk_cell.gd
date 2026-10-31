# Kafelek perka w drzewku ekranu 09 „Miedzy zyciami” (STYL §8 „09”, plansza 09).
# Stany (LifeSystem.PerkState) odroznione tlem, ramka i dolna linia – nie samym kolorem:
#   OWNED         – tlo BLOOD, ramka ALARM, „POSIADANY”
#   AVAILABLE     – tlo VOID-2, ramka SAND, koszt na „pigulce” BLOOD (jak przycisk kosztu), kursor reki
#   TOO_EXPENSIVE – tlo VOID-2, ramka FLESH-DARK, koszt bez pigulki (FLESH-DARK)
#   LOCKED        – tlo VOID, ramka ASH, sam koszt ASH-LIGHT, ikona jako sylwetka
#   COMING_SOON   – tlo VOID w ukosne kreskowanie VOID-2, ramka ASH, „WKROTCE”
#   KEY_OWNED     – (M8) tlo SCAB, ramka BONE-SHADE, „KLUCZ Z KARTY” – perk niekupowalny, klucz juz jest
# compact = true (M8, odnogi perk_extras): kafelek poziomy – ikona po lewej, nazwa w 1 linii, koszt pod nia.
# Ikona: PerkDef.icon albo res://assets/sprites/icons/icon_perk_<id>.png; brak -> placeholder w kodzie
# (kwadrat 16×16 z konturem VOID i kreskami poziomu 1–3). Tylko kolory Pal, bez AA.
class_name PerkCell
extends Control

signal hovered(perk_id: StringName)
signal clicked(perk_id: StringName)

const SIZE := Vector2(60, 56)
const ICON_POS := Vector2(22, 3)
const NAME_TOP := 21
const NAME_LINE := 7
const COST_Y := 43
const TIGHT := preload("res://assets/fonts/silkscreen_tight.tres")
const SCAR_ICON := preload("res://assets/sprites/board/scar.png")
const ICON_DIR := "res://assets/sprites/icons/icon_perk_%s.png"
## Istniejace placeholdery ikon pod inna nazwa (do czasu podpiecia pola PerkDef.icon przez Projektanta).
const ICON_ALIAS := {&"spare_sand": "zapas_piasku"}
const FLASH_STEP := 0.08
const PS := preload("res://scripts/systems/life_system.gd").PerkState

var perk: PerkDef
## Rozmiar kafelka (M6: ekran 09 ma 8 galezi – kafelek 52×56 zamiast SIZE). Ustawiac przed add_child.
var cell_size: Vector2 = SIZE
var state: int = PS.LOCKED
var selected: bool = false
## M8: kafelek poziomy odnogi (ustawiac przed add_child).
var compact: bool = false

var _name: Label
var _cost: Label
var _cost_icon: TextureRect
var _icon: TextureRect
var _texture: Texture2D
var _hover: bool = false
var _flash: int = 0
var _spark: int = -1
var _timer: Timer


func _init() -> void:
	custom_minimum_size = SIZE
	size = SIZE


## Wezszy/szerszy kafelek; ikona i napisy wysrodkowane wg nowej szerokosci.
func set_cell_size(s: Vector2) -> void:
	cell_size = s
	custom_minimum_size = s
	size = s
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE


func _ready() -> void:
	_icon = TextureRect.new()
	_icon.name = "Icon"
	_icon.position = _icon_pos()
	_icon.size = Vector2(16, 16)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_SCALE
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_icon)
	_name = Label.new()
	_name.name = "Name"
	_name.add_theme_font_override(&"font", TIGHT)
	_name.add_theme_font_size_override(&"font_size", 8)
	_name.add_theme_constant_override(&"line_spacing", NAME_LINE - 11)
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.max_lines_visible = 3
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_name.position = Vector2(1, NAME_TOP)
	_name.size = Vector2(cell_size.x - 2, 24)
	if compact:
		_name.autowrap_mode = TextServer.AUTOWRAP_OFF
		_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_name.max_lines_visible = 1
		_name.position = Vector2(22, 2)
		_name.size = Vector2(cell_size.x - 25, 9)
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_name)
	_cost_icon = UiUtil.sprite(SCAR_ICON, 1)
	_cost_icon.name = "CostIcon"
	add_child(_cost_icon)
	_cost = UiUtil.caption("")
	_cost.name = "Cost"
	_cost.add_theme_font_override(&"font", TIGHT)
	add_child(_cost)
	_timer = Timer.new()
	_timer.wait_time = FLASH_STEP
	_timer.timeout.connect(_on_flash_tick)
	add_child(_timer)
	mouse_entered.connect(func() -> void:
		_hover = true
		queue_redraw()
		hovered.emit(perk.id if perk != null else &""))
	mouse_exited.connect(func() -> void:
		_hover = false
		queue_redraw())
	if perk != null:
		refresh()


func setup(def: PerkDef) -> PerkCell:
	perk = def
	name = "Perk_%s" % def.id
	_texture = def.icon
	if _texture == null:
		var key: String = ICON_ALIAS.get(def.id, String(def.id))
		var path := ICON_DIR % key
		if ResourceLoader.exists(path):
			_texture = load(path) as Texture2D
	if is_inside_tree():
		refresh()
	return self


## Czyta stan z LifeSystem i przerysowuje kafelek.
func refresh() -> void:
	if perk == null or _name == null:
		return
	state = LifeSystem.perk_state(perk.id)
	_name.text = tr(perk.name_key)
	_name.add_theme_color_override(&"font_color", name_color())
	# 1–3 linie nazwy wysrodkowane w pasie y 21..45.
	if not compact:
		var lines := clampi(_name.get_line_count(), 1, 3)
		_name.position.y = NAME_TOP + floori((3 - lines) * NAME_LINE / 2.0) - 3
	match state:
		PS.OWNED:
			_set_cost(tr("BETWEEN_OWNED"), Pal.BONE, false)
		PS.AVAILABLE:
			_set_cost(str(perk.cost_scars), Pal.BONE, true)
		PS.TOO_EXPENSIVE:
			_set_cost(str(perk.cost_scars), Pal.FLESH_DARK, true)
		PS.COMING_SOON:
			_set_cost(tr("BETWEEN_SOON"), Pal.FLESH_DARK, false)
		PS.KEY_OWNED:
			_set_cost(tr("BETWEEN_KEY_OWNED"), Pal.BONE_SHADE, false)
		_:
			_set_cost(str(perk.cost_scars), Pal.ASH_LIGHT, false)
	if _texture != null:
		_icon.texture = _texture if state != PS.LOCKED and state != PS.COMING_SOON \
			else UiUtil.silhouette(_texture, Pal.ASH, Pal.VOID)
	else:
		_icon.texture = null
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if state == PS.AVAILABLE else Control.CURSOR_ARROW
	tooltip_text = ""
	queue_redraw()


func name_color() -> Color:
	match state:
		PS.OWNED, PS.AVAILABLE, PS.KEY_OWNED:
			return Pal.BONE
		PS.TOO_EXPENSIVE:
			return Pal.SAND
	return Pal.ASH_LIGHT


func _set_cost(text: String, color: Color, with_icon: bool) -> void:
	_cost.text = text
	_cost.add_theme_color_override(&"font_color", color)
	var w := int(TIGHT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x)
	var icon_w := int(SCAR_ICON.get_width()) + 2 if with_icon else 0
	var x0 := floori((cell_size.x - w - icon_w) / 2.0)
	var cy := COST_Y
	if compact:
		x0 = 25 if with_icon else 22
		cy = int(cell_size.y) - 12
	_cost_icon.visible = with_icon
	_cost_icon.position = Vector2(x0, cy)
	_cost.position = Vector2(x0 + icon_w, cy - 1)
	_cost.size = Vector2(w + 2, 9)


## Zakup: blysk ramki BONE + 3 klatki iskier (STYL „Zakup perka”); reduce_motion – sam blysk.
func play_bought() -> void:
	_flash = 4
	_spark = -1 if Settings.reduce_motion else 0
	_timer.start()
	queue_redraw()


func _on_flash_tick() -> void:
	_flash = maxi(_flash - 1, 0)
	if _spark >= 0:
		_spark += 1
		if _spark > 2:
			_spark = -1
	if _flash == 0 and _spark < 0:
		_timer.stop()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and perk != null:
		clicked.emit(perk.id)
		accept_event()


func _draw() -> void:
	var w := int(cell_size.x)
	var h := int(cell_size.y)
	var bg := Pal.VOID
	var border := Pal.ASH
	match state:
		PS.OWNED:
			bg = Pal.BLOOD
			border = Pal.ALARM
		PS.AVAILABLE:
			bg = Pal.VOID_2
			border = Pal.SAND
		PS.TOO_EXPENSIVE:
			bg = Pal.VOID_2
			border = Pal.FLESH_DARK
		PS.KEY_OWNED:
			bg = Pal.SCAB
			border = Pal.BONE_SHADE
	draw_rect(Rect2(0, 0, w, h), bg)
	if state == PS.COMING_SOON:
		# Ukosne kreskowanie co 4 px (pikselowo, bez linii z AA).
		for y in range(1, h - 1):
			for x in range(1, w - 1):
				if (x + y) % 4 == 0:
					draw_rect(Rect2(x, y, 1, 1), Pal.VOID_2)
	if _hover or selected or _flash > 0:
		border = Pal.BONE
	_frame(Rect2(0, 0, w, h), border)
	if _flash > 0 and _flash % 2 == 0:
		_frame(Rect2(1, 1, w - 2, h - 2), Pal.BONE)
	# Pigulka kosztu (AVAILABLE): BLOOD z konturem VOID – jak przyciski kosztu.
	if state == PS.AVAILABLE and _cost_icon != null:
		var x0 := int(_cost_icon.position.x) - 3
		var x1 := int(_cost.position.x + _cost.size.x) + 1
		var cy := int(_cost_icon.position.y)
		draw_rect(Rect2(x0, cy - 2, x1 - x0, 13), Pal.VOID)
		draw_rect(Rect2(x0 + 1, cy - 1, x1 - x0 - 2, 11), Pal.BLOOD)
	if _texture == null:
		_draw_placeholder_icon()
	if _spark >= 0:
		_draw_sparks()


## Ikona 16×16 wysrodkowana w poziomie (przy SIZE = ICON_POS).
func _icon_pos() -> Vector2:
	if compact:
		return Vector2(3, floorf((cell_size.y - 16.0) / 2.0))
	return Vector2(floorf((cell_size.x - 16.0) / 2.0), ICON_POS.y)


func _frame(r: Rect2, c: Color) -> void:
	draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 1), c)
	draw_rect(Rect2(r.position.x, r.end.y - 1, r.size.x, 1), c)
	draw_rect(Rect2(r.position.x, r.position.y, 1, r.size.y), c)
	draw_rect(Rect2(r.end.x - 1, r.position.y, 1, r.size.y), c)


## Placeholder ikony (brak grafiki – manifest: icon_perk_<id> missing): kontur VOID, wypelnienie wg stanu,
## kreski poziomu 1–3 (2×8 px).
func _draw_placeholder_icon() -> void:
	var fill := Pal.ASH
	var mark := Pal.BONE_SHADE
	match state:
		PS.OWNED, PS.KEY_OWNED:
			fill = Pal.SCAB
			mark = Pal.BONE
		PS.LOCKED, PS.COMING_SOON:
			fill = Pal.VOID_2
			mark = Pal.ASH_LIGHT
	var o := _icon_pos()
	draw_rect(Rect2(o, Vector2(16, 16)), Pal.VOID)
	draw_rect(Rect2(o + Vector2(1, 1), Vector2(14, 14)), fill)
	var tier := clampi(perk.tier if perk != null else 1, 1, 3)
	var total := tier * 2 + (tier - 1) * 2
	var x := o.x + floori((16 - total) / 2.0)
	for i in tier:
		draw_rect(Rect2(x + i * 4, o.y + 4, 2, 8), mark)


func _draw_sparks() -> void:
	var c := _icon_pos() + Vector2(8, 8)
	var d := 10 + _spark * 2
	for v: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var p := c + v * d
		draw_rect(Rect2(p.x, p.y, 2, 2), Pal.BONE)
		if _spark < 2:
			draw_rect(Rect2(p.x - v.x * 2, p.y - v.y * 2, 1, 1), Pal.BONE_SHADE)
