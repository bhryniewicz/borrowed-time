# ReelBonusLower – dół prawego panelu na czas bonusu (autor 24.12.2026: „napis BONUS wyrzucony, zębatki też, wstaw po
# prostu zwykłą ścianę”): mur zasłania kieszeń liczników i łuki zakładek (`lower_wall.png`,
# art/v3/gen_bonus_lower_wall.py). Pusty – zostają bęben z wajchą, zegar i przycisk menu.
# Tylko na dolot nagrody na murze pod zegarem pojawia się JEDEN element – cel lotu (`counter_point()`): licznik zdobytej
# waluty (ikona nad liczbą, jak w ResourceRowJ4) albo ikona MASZYN (schemat). Czas leci do zegara.
# Leży w paśmie odsłanianym przez tę samą kurtynę co rama bonusowa (ReelBonus), nad licznikami i zakładkami – dlatego
# znikają i wracają dokładnie z krwią. Czas podaje ReelBonus (advance). „Ogranicz ruch”: samo przenikanie, bez wjazdu.
# UI tylko czyta (Run, ResourceRowJ4.shown).
class_name ReelBonusLower
extends Control

const DESIGN_H := 1080.0
const WALL_Y := 694.0  # góra grafiki muru (px panelu)
const EXTRA_Y := 700.0  # wyższy panel (inne proporcje ekranu): stąd powtarzane są dwa rzędy cegieł …
const EXTRA_H := 120.0
const FOOT_Y := 941.0  # … a wszystko od tej spoiny w dół trzyma się posadzki
const WALL := &"side_panel_bonus_wall"
const CENTER := Vector2(261, 772)  # środek elementu na murze
const SHOW_S := 0.30
const HATCH_S := SHOW_S  # wyprzedzenie zejścia ikony MASZYN (ReelBonusDrum.tab_due)
const RISE := 14.0
const ICON_H := 64.0
const ICON_GAP := 6.0
const NUM_SIZE := 40
const BUMP_S := 0.12
const ICONS := {&"blood": &"side_cur_v6_blood", &"souls": &"side_cur_v6_soul"}
const MACHINES := &"machines"

var res_row: ResourceRowJ4
var panel_h := DESIGN_H:
	set(v):
		if panel_h != v:
			panel_h = v
			queue_redraw()

var _wall: Texture2D
var _rest := Pal.BONE_SHADE  # liczba w spoczynku
var _box: Control  # licznik albo ikona MASZYN
var _icon: TextureRect
var _num: Label
var _gear: TabSignal
var _key := &""  # co stoi na murze (&"" – nic)
var _want := &""
var _k := 0.0
var _shown := 0
var _bump := 0.0


func _init() -> void:
	name = "BonusLower"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1920, 1080)


func _ready() -> void:
	if _wall == null:
		set_skin(WALL, false)
	_box = Control.new()
	_box.name = "Counter"
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	_icon = TextureRect.new()
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_icon)
	_num = UiBits.label("0", &"LabelTitle", Pal.BONE_SHADE)
	_num.add_theme_font_size_override(&"font_size", NUM_SIZE)
	_num.add_theme_color_override(&"font_shadow_color", Pal.INK)
	_num.add_theme_constant_override(&"shadow_offset_x", 3)
	_num.add_theme_constant_override(&"shadow_offset_y", 3)
	_num.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_box.add_child(_num)
	_gear = TabSignal.new()
	_gear.tab = MACHINES
	_box.add_child(_gear)
	reset()


# --- sterowanie (ReelBonus) ---

## Mur skórki bonusu i barwa licznika (elektryczna – `volt`).
func set_skin(wall: StringName, volt: bool) -> void:
	_wall = UiAssets.texture(wall, Vector2i(519, 356))
	UiAssets.apply_filter(self, wall)
	_rest = Pal.VOLT if volt else Pal.BONE_SHADE
	queue_redraw()


## Początek bonusu / powrót maszyny: pusty mur – bez ruchu.
func reset() -> void:
	_want = &""
	_key = &""
	_k = 0.0
	_bump = 0.0
	_apply()


## Element na murze: &"blood" / &"souls" – licznik, &"machines" – ikona MASZYN, &"" – pusty mur.
func show_item(key: StringName) -> void:
	_want = key if key == MACHINES or ICONS.has(key) else &""


## Co stoi na murze (&"" – nic).
func counter() -> StringName:
	return _key


## Cel lotu nagrody (px panelu) – środek ikony.
func counter_point() -> Vector2:
	return CENTER if _key == MACHINES else CENTER + _icon.position + _icon.size * 0.5


## Schemat doleciał – ikona MASZYN podskakuje.
func land() -> void:
	_gear.hop()


func advance(delta: float) -> void:
	if _want != _key and _want != &"" and _k <= 0.0:
		_key = _want
		_fit()
	_k = move_toward(_k, 1.0 if _want != &"" and _want == _key else 0.0, delta / SHOW_S)
	if _k <= 0.0 and _want == &"":
		_key = &""
	_bump = maxf(0.0, _bump - delta)
	_read()
	_apply()


# --- wygląd ---

func _read() -> void:
	if not ICONS.has(_key) or res_row == null:
		return
	var n := res_row.shown(_key)
	if n == _shown:
		return
	if n > _shown and not Settings.reduce_motion:
		_bump = BUMP_S
	_fit()


## Ikona nad liczbą, grupa na środku; ikona stoi w miejscu, gdy liczba rośnie.
func _fit() -> void:
	var gear := _key == MACHINES
	_icon.visible = not gear
	_num.visible = not gear
	_gear.visible = false
	if gear:
		var tex := UiAssets.texture(&"panel_tab_machines", PanelTabButton.ICON_SIZE)
		_gear.place(tex, -tex.get_size() * 0.5, true)
		return
	_shown = res_row.shown(_key) if res_row != null else 0
	ResourceRowJ4.fit_icon(_icon, CurrencySkin.icon(ICONS[_key]), ICON_H)
	_num.text = UiBits.short_num(_shown)
	_num.reset_size()
	var h := ICON_H + ICON_GAP + _num.size.y
	_icon.position = Vector2(roundf(-_icon.size.x * 0.5), roundf(-h * 0.5))
	_num.position = Vector2(roundf(-_num.size.x * 0.5), _icon.position.y + ICON_H + ICON_GAP)


func _apply() -> void:
	var u := smoothstep(0.0, 1.0, _k)
	_box.visible = _key != &"" and _k > 0.0
	_box.modulate.a = u
	_box.position = CENTER + Vector2(0, 0.0 if Settings.reduce_motion else roundf(RISE * (1.0 - u)))
	_num.add_theme_color_override(&"font_color", Pal.BONE if _bump > 0.0 else _rest)


func _draw() -> void:
	var sz := _wall.get_size()
	var top := FOOT_Y - WALL_Y
	var extra := maxf(0.0, panel_h - DESIGN_H)
	draw_texture_rect_region(_wall, Rect2(0, WALL_Y, sz.x, top), Rect2(0, 0, sz.x, top))
	var y := 0.0
	while y < extra:
		var h := minf(EXTRA_H, extra - y)
		draw_texture_rect_region(_wall, Rect2(0, FOOT_Y + y, sz.x, h), Rect2(0, EXTRA_Y - WALL_Y, sz.x, h))
		y += h
	draw_texture_rect_region(_wall, Rect2(0, FOOT_Y + extra, sz.x, sz.y - top), Rect2(0, top, sz.x, sz.y - top))
