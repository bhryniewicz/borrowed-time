# ControllerVisitFlow – „Wizyta kontrolera” w grze (autor 24.12.2026): zdarzenie `controller_visit` → bębny dobiegają
# końca razem z pokazem wygranej → wejście (ControllerVisitFx, wersja A) → kartki rozporządzeń na cały ekran
# (ChoiceFullscreen; tyle, ile kart w `run.years_state.offer.cards`), z nagłówkiem jak każdy wybór.
# Od zdarzenia do kartek trzyma znacznik `Hourglass.PAUSE_CONTROLLER_ANIM` (piasek leci; oferta czeka na `forms_due`).
# Wybór: pieczątka po kliknięciu → `pick_shackle`, gdy kartki zgasną. Przy pustej puli Kajdan samo wejście bez kartek.
# Kontrola z Działu umów (`source` = contracts): ten sam pokaz i kartki nad pełnym ekranem spotkania – rusza, gdy
# pieczątka na umowie już stoi (SIGN_S); pauza spotkania jej nie wstrzymuje, menu tak.
# Wczytane życie z otwartą ofertą: same kartki, bez wejścia.
# Oferty z progów fal otwiera jak dotąd Piwnica (ShacklePickScreen); ona też woła `open_cards()`, gdy `owns_offer()`.
class_name ControllerVisitFlow
extends Node

const Contracts := preload("res://scripts/systems/encounters/contracts.gd")
const SIGN_S := 0.8  # tyle widać podpisaną umowę przed syrenami
const OWN_PAUSES: Array[StringName] = [Hourglass.PAUSE_ENCOUNTER, Hourglass.PAUSE_WAVE_READY]

var grid: ReelGrid
var fx: ControllerVisitFx

var _cell := -1
var _waiting := false  # wizyta zgłoszona, bębny jeszcze w ruchu
var _offer := false
var _signed := false  # wezwana umową, nie symbolem
var _hold := 0.0
var _layer: CanvasLayer
var _choice: ChoiceFullscreen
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
	EventBus.run_loaded.connect(func(_p: Dictionary) -> void:
		reset()
		if owns_offer():
			open_cards())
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
	_signed = str(p.get("source", "")) == String(Contracts.SOURCE)
	_hold = SIGN_S if _signed else 0.0
	_waiting = true
	if _offer and not Hourglass.anim_running(Hourglass.PAUSE_CONTROLLER_ANIM):
		Hourglass.push_pause(Hourglass.PAUSE_CONTROLLER_ANIM)
	fx.prepare()


func _process(delta: float) -> void:
	if not _waiting or _held() or (grid != null and grid.busy()):
		return
	_hold -= delta
	if _hold <= 0.0:
		_waiting = false
		fx.play(grid, _cell)


## Inna decyzja albo menu ma pierwszeństwo; umowa trwa w spotkaniu, więc jego pauza się nie liczy.
func _held() -> bool:
	if not _signed:
		return Hourglass.is_blocked()
	return Hourglass.pause_reasons().any(func(r: StringName) -> bool: return not r in OWN_PAUSES)


func _on_forms_due() -> void:
	_release()
	if not _offer:
		fx.dismiss()


## Kartki z bieżącej oferty.
func open_cards() -> void:
	var offers := ChoiceOffers.shackles()
	if offers.is_empty():
		return
	fx.cards_open()
	_drop_choice()
	_choice = ChoiceFullscreen.new()
	_choice.name = "ControllerCards"
	_layer.add_child(_choice)
	_choice.picked.connect(func(i: int) -> void:
		_picked = str(offers[i]["key"])
		fx.dismiss(ChoiceFullscreen.REST_S))
	_choice.closed.connect(_decide)
	_choice.open(ChoiceOffers.shackle_head(true), offers)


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
