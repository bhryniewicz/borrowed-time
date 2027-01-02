# RoomChoiceScreen – „Co dalej?” (autor 31.12.2026; portale 1.01.2027; druki z boku jak u Pasera 2.01.2027): scena na
# cały ekran jak spotkania na trasie – ożywiona ilustracja trzech portali, sztandar i pasek trasy (FullField,
# RouteStop), a po prawej rząd druków (RoomSlip) w miejscu druków Pasera. Przed wyborem portale to samo tło. Wybiera
# klik w druk, strzałki i Enter, klawisz 1–3 (ChoiceFullscreen). Po stemplu kadr wchodzi w portal (RoomPortals), barwa
# portalu zalewa ekran i dopiero wtedy rusza roleta (StopShutter), po której zapada decyzja. Esc otwiera menu pauzy;
# po powrocie z menu nic nie wjeżdża drugi raz. Czasy: `ui.room_portals`.
extends ChoiceFullscreen

const FIELD := preload("res://scripts/ui/encounter/full_field.gd")
const ROUTE_STOP := preload("res://scripts/ui/route/route_stop.gd")
const SHUTTER := preload("res://scripts/ui/transitions/stop_shutter.gd")
const PORTALS := preload("res://scripts/ui/route/room_portals.gd")
const SLIP := preload("res://scripts/ui/route/room_slip.gd")
const TITLE := "UI_ROUTE_CHOICE"
const BG := &"room_choice_bg"
const BG_ZOOM := 1.04  # tło lekko przesunięte w lewo: środkowy portal cały obok trzech druków
const CAST_OUT := 0.3  # w tej części wejścia w portal znikają druki i sztandar

var portals: PORTALS
var _stage: Control
var _stop: ROUTE_STOP
var _seen := ""  # przystanek, na który gracz już wszedł


func _ready() -> void:
	super()
	_dim.visible = false
	_head.visible = false
	var field := FIELD.new(BG, TITLE, BG_ZOOM)
	add_child(field)
	move_child(field, _dim.get_index())
	_stage = field.stage
	var bg := field.get_node(^"Background") as TextureRect
	portals = PORTALS.new(bg)
	bg.add_child(portals)
	field.resized.connect(_place)  # `stage` stoi już na nowym miejscu
	closed.connect(_roll)


func open(head: Dictionary, offers: Array) -> void:
	super(head, offers)
	portals.open(offers.size())
	_ready_to_pick()
	_place()
	var here := ROUTE_STOP.spot_key()
	var fresh := here != _seen
	_cast(0.0)  # zniknęły przy poprzednim wyborze
	_seen = here
	if fresh:
		_roll()  # przed nowym paskiem: kopia rusza z miejsca starego
	_stop = ROUTE_STOP.new()
	_stop.ride = fresh
	add_child(_stop)
	if fresh and TransitionLayer.rolls():
		TransitionLayer.instance.enter_full(self)


func drop() -> void:
	super()
	if _stop != null:
		_stop.queue_free()
		_stop = null


func _new_sheet() -> ChoiceSheet:
	return SLIP.new()


func _alpha() -> float:
	return 1.0


## Druki w jednym rzędzie, dokładnie tam, gdzie trzy druki Pasera; mniej druków – bliżej prawego brzegu.
func _place() -> void:
	_box.position = _stage.position
	var step := SLIP.BOX.x + SLIP.Bits.TRADE_GAP
	var row := Vector2(_forms.size() * step - SLIP.Bits.TRADE_GAP, SLIP.BOX.y)
	var at := SLIP.Bits.sheet_at(row, SLIP.Bits.TRADE_MID, SLIP.Bits.TRADE_RIGHT)
	for i in _forms.size():
		_forms[i].position = at + Vector2(i * step, 0)


func _input(e: InputEvent) -> void:
	if state == St.OPEN and e.is_action(&"ui_cancel"):
		return  # menu pauzy (main.gd)
	super(e)


## Druki wjeżdżają po otwarciu rolety (StopShutter).
func stop_sheets() -> Array:
	return _forms


func _process(delta: float) -> void:
	if state == St.HIDDEN:
		return
	_t += delta
	portals.advance(delta)
	if state == St.PICK and _hit and _t >= PORTALS.value("rest_s"):
		state = St.OUT
		_t = 0.0
	if state != St.OUT:
		return
	var u := _t / maxf(0.01, PORTALS.value("enter_s"))
	if Settings.reduce_motion or u >= 1.0:
		drop()
		closed.emit()
		return
	portals.enter(_cursor, u)
	_cast(u / CAST_OUT)


## Druki gasną, sztandar odjeżdża w lewo; `u` 0…1.
func _cast(u: float) -> void:
	_box.modulate.a = 1.0 - clampf(u, 0.0, 1.0)
	var banner := get_node(^"Field/ScreenBanner") as Control
	SHUTTER.shift(banner, -banner.size.x * pow(clampf(u, 0.0, 1.0), 2.0))


func _roll() -> void:
	if TransitionLayer.instance != null and is_instance_valid(TransitionLayer.instance):
		TransitionLayer.instance.play_full()
