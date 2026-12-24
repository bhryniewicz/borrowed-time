# SurvivorForms – baza wyborów z druków w grze: trzyma wspólny ekran na cały ekran (ChoiceFullscreen) na własnej
# warstwie nad prawym panelem i przekłada wybór na decyzję. Skąd oferta, kiedy otworzyć i jaka pauza – określa
# pochodna: ReelSurvivorChoice (los Ocalonego z automatu), ShacklePickScreen (nieprawidłowości z progów fal).
# Domyślna treść = los Ocalonego (SurvivorOptions). Decyzja idzie w chwili uderzenia pieczątki. UI nic nie liczy.
class_name SurvivorForms
extends Control

enum St { HIDDEN, IN, OPEN, PICK, OUT }  # te same stany co ChoiceFullscreen.St

const LAYER := 2  # warstwa węzła w panelu; sam ekran wyboru – CHOICE_LAYER
const CHOICE_LAYER := 48  # nad panelem, zakładkami i pokazami mocy, pod przejściami (50)

var state: St:
	get:
		return int(_view.state) as St if _view != null else St.HIDDEN
var _picked := ""
var _decided := false
var _options: Array[Dictionary] = []
var _view: ChoiceFullscreen


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var layer := CanvasLayer.new()
	layer.name = "ChoiceLayer"
	layer.layer = CHOICE_LAYER
	add_child(layer)
	_view = ChoiceFullscreen.new()
	_view.name = "Choice"
	layer.add_child(_view)
	_view.picked.connect(func(i: int) -> void:
		_picked = str(_options[i]["key"])
		_decide())
	_view.closed.connect(func() -> void: _after_close())


# --- do nadpisania w pochodnych ---

## Świeże opcje z akcji GameAPI.
func _read_options() -> Array[Dictionary]:
	return []


## Podpis pod nagłówkiem.
func _sub_text() -> String:
	return tr("UI_REEL_SURVIVOR_SUB")


func _head() -> Dictionary:
	return ChoiceOffers.survivor_head(_sub_text())


func _offers() -> Array:
	return _options.map(func(o: Dictionary) -> Dictionary: return ChoiceOffers.survivor(o))


## Po wykonanej decyzji / po zniknięciu ekranu.
func _after_decide(_ok: bool) -> void:
	pass


func _after_close() -> void:
	pass


# --- przebieg ---

func view() -> ChoiceFullscreen:
	return _view


func forms() -> Array[ChoiceSheet]:
	return _view.forms()


func _show_forms() -> void:
	_picked = ""
	_decided = false
	_view.open(_head(), _offers())


## Krok pokazu wołany z `_process` pochodnych – ekran wyboru liczy czas sam.
func _step(_delta: float) -> void:
	pass


func _on_chosen(key: String) -> void:
	_view.pick(_options.find_custom(func(o: Dictionary) -> bool: return str(o["key"]) == key))


func _option(key: String) -> Dictionary:
	for o in _options:
		if o["key"] == key:
			return o
	return {}


func _decide() -> void:
	if _decided or _picked == "":
		return
	_decided = true
	var r := SurvivorBits.decide(_option(_picked).get("action", {}))
	if not bool(r.get("ok", false)):
		push_warning("%s: %s odrzucone (%s)" % [name, _picked, r])
	_after_decide(bool(r.get("ok", false)))


func _close_now() -> void:
	_view.drop()
	_after_close()
