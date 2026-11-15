# Drzwi Zaplecza na polu Piwnicy v3 J4 (pakiet J4-F; wzór `assets/UI/door-sign.png`): ilustracja v3 `map_door`
# (116×180) i tabliczka `BACKROOM n` (Silkscreen 16 `bone`, tło `void`, krawędź `blood` 2 w obrysie `ink`, cień 6;
# kwadracik `blood` = coś czeka). Drugie wejście na Zaplecze – klik = `open_backroom` (ta sama akcja co zakładka
# ROOMS). Licznik `n` = `run.cellar_panel.backroom.count` (API.md §4.11: Ocaleni na Progu + nowe Trofea + gotowe
# kotły Alembiku); brak pola – tabliczka bez liczby. Kwadracik tylko przy n > 0.
# Na ekranie: drzwi (1336, 272), tabliczka wyśrodkowana pod drzwiami, góra 456.
# Piwnica v4 (Z14, D222; makieta `.wdoor`): drzwi w prawej ścianie na wysokości posadzki (1338, 272) 104×172 –
# jedyne wejście na Zaplecze obok klawisza `Tab` (cellar.gd). Zamknięte (`cellar_door_closed`), najechanie uchyla
# (podmiana na `map_door` – ruch tylko klatką; „Ogranicz ruch” nie dotyczy – to stan, nie animacja).
class_name J4BackroomDoor
extends Control

const DOOR_AT := Vector2(1338, 272)
const DOOR := Vector2(104, 172)
const DOOR_CLOSED := &"cellar_door_closed"
const DOOR_AJAR := &"map_door"
const PLATE_TOP := 456.0

var _door: TextureRect
var _plate: J4Box
var _dot: Control
var _label: Label
var _n := -2


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_door = UiAssets.boxed(DOOR_CLOSED, DOOR)
	_door.position = DOOR_AT
	_door.tooltip_text = tr("UI_OPEN_BACKROOM_TAB")
	J4Bits.clickable(_door, _open)
	_door.mouse_entered.connect(_ajar.bind(true))
	_door.mouse_exited.connect(_ajar.bind(false))
	add_child(_door)
	for h: String in ["backroom_button", "tab_rooms", "keys"]:  # samouczek modalny (D250)
		TutorialHint.tag(_door, h)
	_plate = J4Box.make([[Pal.INK, 2], [Pal.BLOOD, 2]], Pal.VOID, 6, Vector4(8, 4, 10, 4))
	var row := UiBits.hbox(8)
	_dot = J4Bits.waiting_dot()
	row.add_child(_dot)
	_label = J4Bits.label("", &"LabelLabel", Pal.BONE)
	row.add_child(_label)
	_plate.add_child(row)
	_plate.tooltip_text = tr("UI_OPEN_BACKROOM_TAB")
	J4Bits.clickable(_plate, _open)
	_plate.mouse_entered.connect(_ajar.bind(true))
	_plate.mouse_exited.connect(_ajar.bind(false))
	add_child(_plate)
	_show(-1)


## Co klatkę z warstwy Piwnicy J4: licznik ze snapshotu.
func sync(snap: Dictionary, _delta: float) -> void:
	var cp: Variant = snap.get("cellar_panel", {})
	var br: Variant = (cp as Dictionary).get("backroom", {}) if cp is Dictionary else {}
	_show(int((br as Dictionary).get("count", -1)) if br is Dictionary else -1)


func _show(n: int) -> void:
	if n == _n:
		return
	_n = n
	_label.text = tr("UI_J4_BACKROOM_FMT").format({"n": n}) if n > 0 else tr("UI_J4_BACKROOM")
	_dot.visible = n > 0
	_plate.reset_size()
	_plate.position = Vector2(roundf(DOOR_AT.x + DOOR.x * 0.5 - _plate.size.x * 0.5), PLATE_TOP)


## Najechanie uchyla drzwi (Z14).
func _ajar(on: bool) -> void:
	UiAssets.fit(_door, DOOR_AJAR if on else DOOR_CLOSED, DOOR)


func _open() -> void:
	GameAPI.decide({"id": &"open_backroom", "params": {}})
