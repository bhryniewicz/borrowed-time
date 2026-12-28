# Jedne drzwi ekranu „Co dalej?” (RoomChoiceScreen): ta sama rodzina co drzwi firm (SideDealDoors) – malowana futryna,
# uchylane skrzydło i widok pokoju za nim. Sala walki: popielate, Sklep: brązowe (choice_*_door_*), oferta: drzwi
# firmy tego piętra. Tabliczka: ikona rodzaju z paska trasy (route_*), nazwa, opis i liczba stworów z danych, przycisk;
# klik w same drzwi robi to samo → `entered(index)`. Tylko rysuje drzwi z run.phase.choice.options.
extends Control

signal entered(index: int)

const Bits := preload("res://scripts/ui/side_deal/side_deal_bits.gd")
const Doors := preload("res://scripts/ui/side_deal/side_deal_doors.gd")
const ROUTE := preload("res://scripts/ui/route/route_bar.gd")
const SHOP := "shop"
const EVENT := "event"
const HEIGHT := 850.0
const ACCENT := {"battle": Pal.SCAB, SHOP: Pal.GOLD_DARK}
const SHOP_VIEW := Rect2(-9, -30, 1000, 771)  # lada z kupcem w świetle drzwi
const PHOTO_VIEW := Rect2(108, 40, 707, 600)
const PLATE_Y := 634.0
const PLATE_H := 202.0
const PLATE_MAX_W := 640.0
const PLATE_EDGE := 18.0
const STRIPE_H := 12.0
const ICON_K := 0.75
const ICON_CUT := Rect2(2, 40, 124, 108)  # okienko bez ram paska
const TEXT_X := 124.0
const BUTTON := Vector2(300, 64)
const FAR := Color(0.5, 0.5, 0.56)  # drzwi, których gracz nie wybrał

var button: PlaqueButton
var data: Dictionary = {}
var at := 0  # klatka skrzydła: 0 – zamknięte, ostatnia – otwarte na oścież
var chosen := false
var locked := false
var _t := 0.0
var _view: Control
var _rim: ColorRect
var _leaf: TextureRect


## `door` – wpis options, `photo` – zdjęcie piętra za drzwiami sali, `w` – szerokość na ekranie.
func setup(door: Dictionary, photo: StringName, w: float) -> void:
	data = door
	name = "Door_%d" % int(door["index"])
	size = Vector2(w, HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(LevelPaper.rect(Rect2(Vector2.ZERO, size).grow(Doors.FRAME + 3.0), Pal.VOID))
	_rim = LevelPaper.rect(Rect2(Vector2.ZERO, size).grow(Doors.FRAME), Pal.ASH_LIGHT)
	add_child(_rim)
	var room := Control.new()
	room.name = "Room"
	room.size = size
	room.clip_contents = true
	room.mouse_filter = Control.MOUSE_FILTER_PASS
	room.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	room.gui_input.connect(_clicked)
	add_child(room)
	_view = Control.new()
	_view.position.x = roundf((w - Doors.DOOR_ART.x) * 0.5)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.modulate = Doors.CALM
	room.add_child(_view)
	_view.add_child(LevelPaper.rect(Rect2(Vector2.ZERO, Doors.DOOR_ART), Pal.VOID_DEEP))
	_behind(photo)
	_leaf = LevelPaper.art(Bits.frame(_art("door_leaf"), 0), Doors.LEAF)
	_leaf.name = "Leaf"
	_view.add_child(_leaf)
	_view.add_child(LevelPaper.art(UiAssets.texture(_art("door_frame")), Rect2(Vector2.ZERO, Doors.DOOR_ART)))
	_plate(room)


## Ikona rodzaju pokoju – ta sama, którą po wyborze pokaże pasek trasy.
static func icon_id(door: Dictionary) -> StringName:
	return ROUTE.node_id({"kind": door["kind"], "state": ROUTE.CURRENT})


## Wskazane są najwyżej jedne drzwi: te z fokusem klawiatury albo – gdy nikt go nie ma – te pod kursorem.
func hovered() -> bool:
	if not is_visible_in_tree():
		return false
	if get_viewport().gui_get_focus_owner() != null:
		return button.has_focus()
	return Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position())


## Ruch myszy odbiera głos klawiaturze.
func _mouse_leads() -> void:
	if get_viewport().gui_get_focus_owner() != null:
		get_viewport().gui_release_focus()


## Po decyzji: wybrane stoją otworem, reszta gaśnie.
func lock(picked: bool) -> void:
	locked = true
	chosen = picked
	button.disabled = true


func _process(delta: float) -> void:
	var on := chosen if locked else hovered()
	modulate = FAR if locked and not chosen else Color.WHITE
	_view.modulate = Color.WHITE if on else Doors.CALM
	_rim.color = Pal.BONE if on else Pal.ASH_LIGHT
	_swing(Doors.OPEN_FRAMES - 1 if on else 0, delta)


func _swing(to: int, delta: float) -> void:
	_t = 0.0 if at == to else _t + delta
	if at == to or (_t < Doors.FRAME_S and not Settings.reduce_motion):
		return
	at = to if Settings.reduce_motion else at + signi(to - at)
	_t = 0.0
	_leaf.texture = Bits.frame(_art("door_leaf"), at)


func _art(what: String) -> StringName:
	if data["kind"] == EVENT:
		return Bits.art(str(data["firm"]), what)
	return StringName("choice_%s_%s" % [data["kind"], what])


func _behind(photo: StringName) -> void:
	match str(data["kind"]):
		EVENT:
			var firm := str(data["firm"])
			_view.add_child(LevelPaper.art(UiAssets.texture(Bits.art(firm, "booth")),
				Rect2(Doors.BOOTH_AT[firm], Doors.BOOTH)))
			_view.add_child(LevelPaper.art(Bits.frame(Bits.art(firm, "rep"), Bits.POLITE), Doors.REP))
		SHOP:
			_view.add_child(LevelPaper.art(UiAssets.texture(&"shop_bg"), SHOP_VIEW))
		_:
			_view.add_child(LevelPaper.art(UiAssets.texture(photo), PHOTO_VIEW))


func _accent() -> Color:
	return Bits.accent(str(data["firm"])) if data["kind"] == EVENT else ACCENT[data["kind"]]


func _plate(room: Control) -> void:
	var w := minf(size.x - PLATE_EDGE * 2.0, PLATE_MAX_W)
	var plate := Control.new()
	plate.name = "Plate"
	plate.position = Vector2(roundf((size.x - w) * 0.5), PLATE_Y)
	plate.size = Vector2(w, PLATE_H)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.add_child(plate)
	plate.add_child(LevelPaper.rect(Rect2(Vector2(6, 6), plate.size), Pal.INK))
	plate.add_child(LevelPaper.rect(Rect2(Vector2.ZERO, plate.size), Pal.VOID))
	plate.add_child(LevelPaper.rect(Rect2(3, 3, w - 6, PLATE_H - 6), Pal.BONE))
	plate.add_child(LevelPaper.rect(Rect2(3, 3, w - 6, STRIPE_H), _accent()))
	var icon := AtlasTexture.new()
	icon.atlas = UiAssets.texture(icon_id(data))
	icon.region = ICON_CUT
	var pic := LevelPaper.art(icon, Rect2(Vector2(18, 30), ICON_CUT.size * ICON_K))
	pic.name = "Icon"
	plate.add_child(LevelPaper.rect(Rect2(pic.position, pic.size).grow(3.0), Pal.VOID))
	plate.add_child(pic)
	var text_w := w - TEXT_X - 18.0
	plate.add_child(Bits.typed(tr(str(data["name_key"])), 30, Pal.INK, Rect2(TEXT_X, 22, text_w, 38), true, 20))
	plate.add_child(Bits.typed(tr(str(data["desc_key"])), 22, Pal.INK, Rect2(TEXT_X, 62, text_w, 56)))
	if int(data["count"]) > 0:
		plate.add_child(Bits.typed(Bits.text("UI_CHOICE_COUNT_FMT", {"n": int(data["count"])}), 24, Pal.BLOOD,
			Rect2(18, 146, w - BUTTON.x - 48, 32), true))
	button = PlaqueButton.make_plain(tr("ACTION_CHOICE_PICK"), BUTTON)
	button.name = "Open"
	button.position = Vector2(w - 18 - button.custom_minimum_size.x, 124)
	button.pressed.connect(func() -> void: entered.emit(int(data["index"])))
	button.mouse_entered.connect(_mouse_leads)
	plate.add_child(button)
	button.resized.connect(func() -> void: button.position.x = w - 18 - button.size.x)


func _clicked(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_mouse_leads()
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and not button.disabled:
		get_viewport().set_input_as_handled()
		button.pressed.emit()
