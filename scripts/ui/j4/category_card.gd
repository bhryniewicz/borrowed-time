# CategoryCard (Piwnica J4, prawy panel – pakiet J4-P, 09.11.2026): karta kategorii 156×196 px ekranu + cień 4.
# Wzorzec: ~/Downloads/borrowed-time-v3-game/assets/UI/category-card-*.png (2×) i zrzut Screens/cellar-j4/cellar.webp.
# Chrome płaski (UI, Pal): obrys ink 4, ramka flesh-dark 3, ink 2, wnętrze void; ilustracja v3 (id z assets.json,
# filtr liniowy, wariant `_reduced` wg Settings.blood_mode), kreska ink 3, pas nazwy 32 (void-2, Silkscreen 16 bone),
# opcjonalnie ink 2 + pas stanu 24 (void, Silkscreen 16; aktywny – bone z małym znacznikiem alarm,
# wyciszony – flesh-dark).
# Czerwony znacznik 22×22 w prawym górnym rogu (wystaje 4 px nad kartę) = coś czeka na decyzję – kolor nie jest jedynym
# nośnikiem (linia stanu mówi co). `clickable == false` – bez podświetlenia, bez kliknięcia (PERK TREE w życiu).
# Karta niczego nie liczy: tekst stanu, znacznik i podpowiedź ustawia rodzic.
class_name CategoryCard
extends Control

signal pressed(id: StringName)

const CARD := Vector2(156, 196)
const SHADOW := 4
const INSET := 9  # obrys 4 + ramka 3 + ink 2
const NAME_H := 32
const STATUS_H := 24
const MARK := 22

var id: StringName = &""
var clickable := true:
	set(v):
		clickable = v
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if v else Control.CURSOR_ARROW
		queue_redraw()
var marked := false:
	set(v):
		marked = v
		if _mark != null:
			_mark.visible = v

var _art_id: StringName = &""
var _art: TextureRect
var _name: Label
var _status_row: HBoxContainer
var _status_dot: Control
var _status_icon: TextureRect
var _status: Label
var _mark: Control
var _hover := false
var _has_status := false


func _init() -> void:
	custom_minimum_size = CARD + Vector2(SHADOW, SHADOW)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_NONE
	_art = TextureRect.new()
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art.position = Vector2(INSET, INSET)
	add_child(_art)
	_name = UiBits.label("", &"LabelLabel", Pal.BONE)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.uppercase = true
	_name.clip_text = true
	add_child(_name)
	_status_row = UiBits.hbox(6)
	add_child(_status_row)
	_status_dot = Control.new()
	_status_dot.custom_minimum_size = Vector2(8, 8)
	_status_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_dot.draw.connect(_draw_dot)
	_status_row.add_child(_status_dot)
	_status_icon = TextureRect.new()
	_status_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_icon.visible = false
	_status_row.add_child(_status_icon)
	_status = UiBits.label("", &"LabelLabel", Pal.FLESH_DARK)
	_status.uppercase = true
	_status_row.add_child(_status)
	_mark = Control.new()  # znacznik nad ilustracją (dziecko rysuje się nad _draw rodzica)
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mark.position = Vector2(CARD.x - MARK + 2, -4)
	_mark.size = Vector2(MARK + SHADOW, MARK + SHADOW)
	_mark.visible = false
	_mark.draw.connect(_draw_mark)
	add_child(_mark)
	mouse_entered.connect(func() -> void:
		_hover = true
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_hover = false
		queue_redraw())


func _ready() -> void:
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void: _apply_art())
	_layout()


## id kategorii, klucz nazwy (`tr`) i id ilustracji z assets.json.
func setup(card_id: StringName, name_key: String, art_id: StringName) -> void:
	id = card_id
	name = "Card_%s" % String(card_id)
	_name.text = tr(name_key)
	_name.set_meta(&"key", name_key)
	_art_id = art_id
	_apply_art()
	_layout()


## Zmiana nazwy karty w locie (PERK TREE: w życiu THE MACHINE).
func set_name_key(name_key: String) -> void:
	if String(_name.get_meta(&"key", "")) == name_key:
		return
	_name.text = tr(name_key)
	_name.set_meta(&"key", name_key)


## Linia stanu: "" = brak pasa (ilustracja wyższa, jak BUILD na wzorcu). `active` – tekst bone + mały znacznik alarm.
## `icon_id` – ikona przed tekstem (np. blizna przy PERK TREE).
func set_status(text: String, active := false, icon_id: StringName = &"") -> void:
	var had := _has_status
	_has_status = text != ""
	_status.text = text
	_status.add_theme_color_override(&"font_color", Pal.BONE if active else Pal.FLESH_DARK)
	_status_dot.visible = active
	_status_icon.visible = icon_id != &""
	if icon_id != &"":
		UiAssets.fit(_status_icon, icon_id, Vector2(16, 16))
		_status_icon.custom_minimum_size = Vector2(16, 16)
	if had != _has_status:
		_layout()
	else:
		_status_row.reset_size()
		_center_status()
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _name != null and _name.has_meta(&"key"):
		_name.text = tr(String(_name.get_meta(&"key")))


func _gui_input(event: InputEvent) -> void:
	if not clickable:
		return
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
		accept_event()
		pressed.emit(id)


func _art_h() -> float:
	var inner := CARD.y - 2 * INSET
	return inner - 3 - NAME_H - ((2 + STATUS_H) if _has_status else 0)


func _layout() -> void:
	var w := CARD.x - 2 * INSET
	_art.size = Vector2(w, _art_h())
	var ny := INSET + _art_h() + 3
	_name.position = Vector2(INSET, ny)
	_name.size = Vector2(w, NAME_H)
	_status_row.visible = _has_status
	_center_status()
	queue_redraw()


func _center_status() -> void:
	var w := CARD.x - 2 * INSET
	var sy := INSET + _art_h() + 3 + NAME_H + 2
	_status.clip_text = false
	_status.custom_minimum_size = Vector2(0, STATUS_H)
	_status_row.reset_size()
	if _status_row.size.x > w - 8:  # za długi tekst – obcięty do szerokości pasa (pełny w podpowiedzi)
		_status.clip_text = true
		_status.custom_minimum_size.x = maxf(0.0, _status.size.x - (_status_row.size.x - (w - 8)))
		_status_row.reset_size()
	var rw := minf(_status_row.size.x, w - 8)
	_status_row.size = Vector2(rw, STATUS_H)
	_status_row.position = Vector2(roundf(INSET + (w - rw) / 2.0), sy)


func _apply_art() -> void:
	if _art_id == &"":
		return
	var aid := UiAssets.blood_variant(_art_id)
	_art.texture = UiAssets.texture(aid, Vector2i(138, 117))
	UiAssets.apply_filter(_art, aid)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, CARD)
	draw_rect(Rect2(Vector2(SHADOW, SHADOW), CARD), Pal.INK)  # twardy cień
	draw_rect(r, Pal.INK)
	var frame := Pal.BONE_SHADE if (_hover and clickable) else Pal.FLESH_DARK
	draw_rect(r.grow(-4), frame)
	draw_rect(r.grow(-7), Pal.INK)
	draw_rect(r.grow(-INSET), Pal.VOID)
	var w := CARD.x - 2 * INSET
	var y := INSET + _art_h()
	draw_rect(Rect2(INSET, y, w, 3), Pal.INK)
	draw_rect(Rect2(INSET, y + 3, w, NAME_H), Pal.VOID_2)
	if _has_status:
		draw_rect(Rect2(INSET, y + 3 + NAME_H, w, 2), Pal.INK)
		draw_rect(Rect2(INSET, y + 5 + NAME_H, w, STATUS_H), Pal.VOID)


## Czerwony znacznik 22×22 (ink, alarm, bevel blood) + cień 4.
func _draw_mark() -> void:
	_mark.draw_rect(Rect2(Vector2(SHADOW, SHADOW), Vector2(MARK, MARK)), Pal.INK)
	_mark.draw_rect(Rect2(Vector2.ZERO, Vector2(MARK, MARK)), Pal.INK)
	_mark.draw_rect(Rect2(2, 2, MARK - 4, MARK - 4), Pal.ALARM)
	_mark.draw_rect(Rect2(2, MARK - 6, MARK - 4, 4), Pal.BLOOD)
	_mark.draw_rect(Rect2(MARK - 6, 2, 4, MARK - 4), Pal.BLOOD)


## Mały znacznik 8×8 przed linią stanu (ink 1 + alarm 6×6).
func _draw_dot() -> void:
	_status_dot.draw_rect(Rect2(0, 0, 8, 8), Pal.INK)
	_status_dot.draw_rect(Rect2(1, 1, 6, 6), Pal.ALARM)
