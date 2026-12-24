# Wybór Kajdan z progu fali = NIEPRAWIDŁOWOŚCI (autor 24.12.2026): ten sam wspólny ekran na cały ekran co po wizycie
# kontrolera (ChoiceFullscreen; treść – ChoiceOffers.shackles), inny jest tylko opis pod tytułem.
# Nakładkę otwiera i zamyka Piwnica (screen_opened / screen_closed `shackle_pick`), piasek stoi (pauza `shackles`
# z systemu). Decyzja `pick_shackle {shackle}` idzie dopiero po pieczątce i zaniku druków – po niej Piwnica zwalnia
# ten węzeł, a przy kolejnym wyborze z rzędu (`shackle_offer`) druki wracają. UI tylko czyta stan i woła GameAPI.
class_name ShacklePickScreen
extends SurvivorForms


## Kontrakt ekranów Piwnicy – ten bierze wszystko ze snapshotu.
func setup(_args: Dictionary) -> void:
	pass


func _ready() -> void:
	super()
	name = "ShacklePickScreen"
	EventBus.shackle_offer.connect(func(_p: Dictionary) -> void: _open())
	_open()


## Druki z bieżącej oferty; bez oferty ekran zostaje pusty (zamknie go Piwnica).
func _open() -> void:
	_options.assign(ChoiceOffers.shackles())
	if not _options.is_empty():
		_show_forms()


func _head() -> Dictionary:
	return ChoiceOffers.shackle_head(false)


func _offers() -> Array:
	return _options


## Decyzja nie w chwili uderzenia: `pick_shackle` zwalnia nakładkę od razu, więc idzie na końcu (`_after_close`).
func _decide() -> void:
	pass


func _after_close() -> void:
	if _picked == "":
		return
	var id := _picked
	_picked = ""
	var r := GameAPI.decide({"id": "pick_shackle", "params": {"shackle": id}})
	if not bool(r.get("ok", false)):
		push_warning("ShacklePickScreen: %s odrzucone (%s)" % [id, r])
		_open()
