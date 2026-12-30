# Rzut moneta (decyzja autora 26.12.2026): wspolny wynik losowan „wszystko albo nic” – premia na raporcie
# (ShareGambleSystem), umorzenie kary w Dziale Umow (CreditSystem) i zaklad diabla na trasie
# (encounters/wager.gd). Strona `demon` = wygrana (×2), `controller` (melonik, firma zabiera stawke; nazwa ROBOCZA)
# = przegrana. Szansa demona z danych (win_chance obu miejsc, 50%),
# losowanie ze strumienia miejsca. Skutek rozlicza system miejsca. Bez class_name: preload.
# Zdarzenie: coin_tossed, tuz przed zdarzeniem *_resolved miejsca.
extends RefCounted

const SIDE_DEMON := "demon"
const SIDE_CONTROLLER := "controller"
const SIDE_NONE := ""  # nie rzucano
## Miejsce rzutu (coin_tossed.place); zaklad: Wager.PLACE.
const PLACE_BONUS := "bonus"
const PLACE_TERM := "term"


## Jeden rzut: {side, won, chance (szansa demona 0–1)}.
static func toss(stream: StringName, chance: float) -> Dictionary:
	var won := Rng.roll(stream, chance)
	return {"side": side_of(won), "won": won, "chance": chance}


static func side_of(won: bool) -> String:
	return SIDE_DEMON if won else SIDE_CONTROLLER


static func announce(place: String, coin: Dictionary) -> void:
	EventBus.emit(&"coin_tossed", coin.merged({"place": place}))
