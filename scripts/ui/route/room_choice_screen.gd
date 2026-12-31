# RoomChoiceScreen – „Co dalej?” (autor 31.12.2026): wybór drzwi to taka sama scena na cały ekran jak spotkania na
# trasie: ilustracja w tle, sztandar i pasek trasy (FullField, RouteStop), a po prawej 2–3 druki drzwi w rzędzie Pasera.
# Wybór, stempel i klawisze – ChoiceFullscreen. Wejście i wyjście to wygaszenie jak na innych przystankach; druki stoją
# od razu. Esc otwiera menu pauzy; po powrocie z menu nic nie wjeżdża drugi raz.
extends ChoiceFullscreen

const FIELD := preload("res://scripts/ui/encounter/full_field.gd")
const ROUTE_STOP := preload("res://scripts/ui/route/route_stop.gd")
const ROUTE := preload("res://scripts/ui/route/route_bar.gd")
const SHEET := preload("res://scripts/ui/route/room_sheet.gd")
const TITLE := "UI_ROUTE_CHOICE"
const BG := &"room_choice_bg"
const BG_ZOOM := 1.2  # tło w lewo: postać i latarnia mieszczą się obok druków

var _stop: ROUTE_STOP
var _seen := ""  # przystanek, na który gracz już wszedł


func _ready() -> void:
	super()
	_dim.visible = false
	_head.visible = false
	var field := FIELD.new(BG, TITLE, BG_ZOOM)
	add_child(field)
	move_child(field, _dim.get_index())
	closed.connect(_fade)


func open(head: Dictionary, offers: Array) -> void:
	super(head, offers)
	_ready_to_pick()
	var here := "%d:%d:%d" % [Run.phase.get_instance_id(), Run.phase.depth, ROUTE.spot(Run.phase.route_nodes())]
	_stop = ROUTE_STOP.new()
	_stop.ride = here != _seen
	add_child(_stop)
	if here != _seen:
		_seen = here
		_fade()


func drop() -> void:
	super()
	if _stop != null:
		_stop.queue_free()
		_stop = null


func _new_sheet() -> ChoiceSheet:
	return SHEET.new()


func _alpha() -> float:
	return 1.0


## Rząd druków przy tej samej prawej krawędzi co wymiany Pasera, także przy dwóch.
func _place() -> void:
	_box.position = ((size - FRAME) * 0.5).max(Vector2.ZERO).round()
	var step := SHEET.BOX.x + SHEET.Bits.TRADE_GAP
	var row := Vector2(_forms.size() * step - SHEET.Bits.TRADE_GAP, SHEET.BOX.y)
	var at := SHEET.Bits.sheet_at(row, SHEET.Bits.TRADE_MID, SHEET.Bits.TRADE_RIGHT)
	for i in _forms.size():
		_forms[i].position = at + Vector2(i * step, 0)


func _input(e: InputEvent) -> void:
	if state == St.OPEN and e.is_action(&"ui_cancel"):
		return  # menu pauzy (main.gd)
	super(e)


func _fade() -> void:
	if TransitionLayer.instance != null and is_instance_valid(TransitionLayer.instance):
		TransitionLayer.instance.play_fade()
