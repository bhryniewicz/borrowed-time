# SummaryGamble – wspólny kontrakt oferty „wszystko albo nic” za premię na raporcie (LifeSummaryScreen). Dwa wyglądy
# (LifeSummaryScreen.GAMBLE_LOOK): SummaryGambleDrum – przyciski na raporcie i rzut monetą, SummaryGambleAnnex – osobny
# dokument z notowaniem. Oferta: {stake, win, chance [0…1]}. Wynik daje `decide(stake: bool) -> {accepted, won}` (ekran:
# GameAPI gamble_shares) w chwili wyboru – tu nic się nie losuje.
class_name SummaryGamble
extends Control

signal chosen(stake: bool)
signal settled(value: int, won: bool)  # pieczątka wyniku uderzyła
signal closed  # premia bez zmian

const VERDICT_WON := &"stamp_paid"
const VERDICT_LOST := &"stamp_forfeit"  # premia przepadła – co innego niż umorzona kara (`stamp_waived`)

var note := ""  # dopisek przy RAZEM po rozstrzygnięciu
var _offer: Dictionary = {}
var _decide: Callable
var _won := false
var _state := &""  # &"" schowana | &"open" czeka na decyzję | &"draw" losowanie | &"done"


## Czeka na decyzję albo losuje – strzałka „dalej” jeszcze się nie pokazuje.
func pending() -> bool:
	return _state != &"done"


## Decyzja w logice; zwraca, czy zakład przyjęto.
func _settle_in_logic(stake: bool) -> bool:
	_state = &"draw"
	var r: Dictionary = _decide.call(stake)
	_won = bool(r.get("won", false))
	var accepted := bool(r.get("accepted", false))
	chosen.emit(accepted)
	return accepted


func open() -> void:
	pass


## `stake` – gram o wszystko, inaczej biorę premię.
func choose(_stake: bool) -> void:
	pass


## Klik w trakcie losowania – od razu wynik.
func skip() -> bool:
	return false


## Klawiatura / pad: pierwsze naciśnięcie wskazuje bezpieczne pole, dalej działa zwykły fokus.
func focus_first() -> void:
	pass


## Środek pieczątki wyniku – stąd lecą monety.
func verdict_mid() -> Vector2:
	return size * 0.5
