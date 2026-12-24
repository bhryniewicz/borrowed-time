# ControllerVisitFlow – „Wizyta kontrolera” w grze (autor 24.12.2026): zdarzenie `controller_visit` → bębny dobiegają
# końca razem z pokazem wygranej → wejście (ControllerVisitFx, wersja A) → kartki rozporządzeń na cały ekran
# (ChoiceFullscreen; tyle, ile kart w `run.years_state.offer.cards`), z nagłówkiem jak każdy wybór.
# Od zdarzenia do kartek trzyma znacznik `Hourglass.PAUSE_CONTROLLER_ANIM` (piasek leci; oferta czeka na `forms_due`).
# Wybór: pieczątka po kliknięciu → `pick_shackle`, gdy kartki zgasną. Przy pustej puli Kajdan samo wejście bez kartek.
# Oferty z progów fal otwiera jak dotąd Piwnica (ShacklePickScreen); ona też woła `open_cards()`, gdy `owns_offer()`.
class_name ControllerVisitFlow
extends Node

const PHOTO_CUT := Rect2(0.07, 0.07, 0.86, 0.86)  # ikona bez czerwonej ramki kafla

var grid: ReelGrid
var fx: ControllerVisitFx

var _cell := -1
var _waiting := false  # wizyta zgłoszona, bębny jeszcze w ruchu
var _offer := false
var _layer: CanvasLayer
var _choice: ChoiceFullscreen
var _ids: Array[String] = []
var _picked := ""


func _ready() -> void:
	name = "ControllerVisitFlow"
	fx = ControllerVisitFx.new()
	fx.forms_due.connect(_on_forms_due)
	add_child(fx)
	_layer = CanvasLayer.new()
	_layer.layer = ControllerVisitFx.CARDS_LAYER
	add_child(_layer)
	EventBus.controller_visit.connect(_on_visit)
	EventBus.life_started.connect(func(_p: Dictionary) -> void: reset())
	EventBus.run_loaded.connect(func(_p: Dictionary) -> void: reset())
	EventBus.life_ended.connect(func(_p: Dictionary) -> void: reset())


func _exit_tree() -> void:
	_release()


## Bieżąca oferta Kajdan pochodzi od kontrolera.
static func owns_offer() -> bool:
	return str((ShackleBits.shackle_state().get("offer", {}) as Dictionary).get("source", "")) == ControllerVisit.SOURCE


func choice() -> ChoiceFullscreen:
	return _choice


func reset() -> void:
	_waiting = false
	_picked = ""
	_release()
	fx.stop()
	_drop_choice()


func _release() -> void:
	if Hourglass.anim_running(Hourglass.PAUSE_CONTROLLER_ANIM):
		Hourglass.pop_pause(Hourglass.PAUSE_CONTROLLER_ANIM)


func _on_visit(p: Dictionary) -> void:
	var cells: Array = p.get("cells", [])
	_cell = int(cells[0]) if not cells.is_empty() else -1
	_offer = bool(p.get("offer", false))
	_waiting = true
	if _offer and not Hourglass.anim_running(Hourglass.PAUSE_CONTROLLER_ANIM):
		Hourglass.push_pause(Hourglass.PAUSE_CONTROLLER_ANIM)
	fx.prepare()


func _process(_delta: float) -> void:
	if _waiting and not Hourglass.is_paused() and (grid == null or not grid.busy()):
		_waiting = false
		fx.play(grid, _cell)


func _on_forms_due() -> void:
	_release()
	if not _offer:
		fx.dismiss()


## Kartki z bieżącej oferty.
func open_cards() -> void:
	var cards: Array = (ShackleBits.shackle_state().get("offer", {}) as Dictionary).get("cards", [])
	if cards.is_empty():
		return
	fx.cards_open()
	_drop_choice()
	_ids.clear()
	var offers: Array = []
	for c: Dictionary in cards:
		_ids.append(str(c.get("id", "")))
		offers.append({"doc": tr("UI_DECREE_NO_FMT").format({"n": offers.size() + 1}),
			"name": ShackleBits.shackle_name(c), "photo": String(ShackleBits.icon_id(c)), "cut": PHOTO_CUT,
			"cols": [{"label": tr("UI_DECREE_LOSE"), "text": ShackleBits.shackle_desc(c), "bad": true}]})
	_choice = ChoiceFullscreen.new()
	_choice.name = "ControllerCards"
	_layer.add_child(_choice)
	_choice.picked.connect(func(i: int) -> void:
		_picked = _ids[i]
		fx.dismiss(PerkPickScreen.REST_S))
	_choice.closed.connect(_decide)
	_choice.open({"title": tr("UI_VISIT_TITLE"), "line": tr("UI_VISIT_LINE")}, offers)


func _decide() -> void:
	var id := _picked
	_picked = ""
	_drop_choice()
	if id == "":
		return
	var r := GameAPI.decide({"id": "pick_shackle", "params": {"shackle": id}})
	if not bool(r.get("ok", false)):
		push_warning("ControllerVisitFlow: %s odrzucone (%s)" % [id, r])
		open_cards()


func _drop_choice() -> void:
	if _choice != null:
		_choice.queue_free()
		_choice = null
