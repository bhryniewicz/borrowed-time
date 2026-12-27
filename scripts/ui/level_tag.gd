# LevelTag – pasek z wybranym poziomem trudności na ekranie wyboru postaci (26.12.2026): świstek druku firmy
# (`form_level_tag`) między kamieniami postaci a strzałką startu. Klik = to samo okno co po „dalej” (LevelModal),
# najechanie – jaśniejszy papier, czerwona nazwa i dymek z liczbami poziomu. Tylko czyta StartFlow.difficulties(postać).
extends Control

signal pressed

const LevelSheet := preload("res://scripts/ui/level_sheet.gd")
const SIZE := Vector2(360, 108)
const HEAD := Rect2(34, 18, 296, 24)
const NAME := Rect2(34, 44, 296, 50)
const NAME_PX := 34
const SHADOW := Vector2(6, 8)
const SHADOW_A := 0.6
const DIM := 0.16  # w spoczynku papier lekko przygaszony – nie bije jaśniej niż karta postaci
const TIP_GAP := 12.0

var _art: TextureRect
var _name: Label
var _tip: PanelContainer
var _tip_text: Label


func _init() -> void:
	name = "LevelTag"
	size = SIZE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _ready() -> void:
	var tex := UiAssets.texture(&"form_level_tag", Vector2i(SIZE))
	var shade := LevelPaper.art(tex, Rect2(SHADOW, SIZE))
	shade.self_modulate = Color(Pal.VOID, SHADOW_A)
	add_child(shade)
	_art = LevelPaper.art(tex, Rect2(Vector2.ZERO, SIZE))
	add_child(_art)
	var head := LevelPaper.ink(tr("UI_LEVEL_TAG"), 16, Pal.BONE, HEAD, HORIZONTAL_ALIGNMENT_CENTER)
	head.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(head)
	_name = LevelPaper.ink("", NAME_PX, Pal.INK, NAME, HORIZONTAL_ALIGNMENT_CENTER)
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_name)
	_tip = UiTip.panel()
	_tip.name = "Tip"
	_tip.visible = false
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_text = UiTip.text("", SIZE.x)
	_tip.add_child(_tip_text)
	add_child(_tip)
	mouse_entered.connect(_point.bind(true))
	mouse_exited.connect(_point.bind(false))
	_point(false)


## Poziom najbliższego zlecenia postaci `who`.
func refresh(who: StringName) -> void:
	for l: Dictionary in StartFlow.difficulties(who):
		if bool(l.get("selected", false)):
			_name.text = tr(str(l.get("name_key", "")))
			LevelSheet.fit(_name, NAME_PX, 20, NAME.size.x)
			_tip_text.text = tr(str(l.get("desc_key", ""))).format(l.get("desc_args", {}))


func text() -> String:
	return _name.text


func _point(on: bool) -> void:
	if on:
		AudioHub.play("ui_hover")
	_art.modulate = Color.WHITE if on else LevelPaper.shade(DIM)
	_name.add_theme_color_override(&"font_color", Pal.BLOOD if on else Pal.INK)
	_tip.visible = on
	if on:
		_place_tip()
		_place_tip.call_deferred()  # wysokość znana dopiero po zawinięciu tekstu


func _place_tip() -> void:
	_tip.reset_size()
	_tip.position = Vector2((SIZE.x - _tip.size.x) * 0.5, -TIP_GAP - _tip.size.y).round()


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_tip.visible = false
		AudioHub.play("ui_lock")
		pressed.emit()
