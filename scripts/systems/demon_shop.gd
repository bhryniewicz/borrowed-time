# Demon (autoload DemonShop). M2: SELL A SOUL – 1 Dusza -> +soul_sand_value s piasku.
# M3: Nastroj demona (Run.demon_mood -1 HUNGRY .. +1 INTRIGUED) i dymek (demon_spoke). Bez skutkow w grze (P-007).
# Specyfikacje: docs/mechaniki/trap_verdict.md, docs/mechaniki/trap_trial.md.
extends Node

## Zdarzenia dymka. Kwestie = klucze DEMON_<ZDARZENIE>_<n> (n = 1, 2, ...) w localization/strings.csv.
const SAY_KILL := &"kill"
const SAY_SPARE := &"spare"
const SAY_SIN_MATCH := &"sin_match"
const SAY_CONVERT := &"convert"
## M6 nierownowaga pomocnikow (HelperSystem): za duzo Katow / za duzo Spowiednikow.
const SAY_BORED := &"bored"
const SAY_ANGRY := &"angry"
## Gorna granica szukania kolejnych kluczy kwestii (techniczna).
const MAX_LINES := 32

# zdarzenie -> liczba kwestii (liczone raz z tlumaczen)
var _line_counts: Dictionary = {}


func _ready() -> void:
	Events.helper_joined.connect(_on_helper_joined)


## Piasek za jedna Dusze (s), z perkami.
func soul_price() -> float:
	return Run.stat(&"soul_sand_value")


func can_sell_soul() -> bool:
	return Run.souls > 0 and not Hourglass.is_life_over()


## Sprzedaje 1 Dusze: Run.souls -1, Hourglass.add_sand(+soul_price, &"sell_soul"), soul_sold. false = brak Dusz / koniec zycia.
func sell_soul() -> bool:
	if not can_sell_soul():
		return false
	var gain := soul_price()
	Run.souls -= 1
	Hourglass.add_sand(gain, &"sell_soul")
	Events.soul_sold.emit(gain)
	return true


# --- Nastroj (M3) ---

## Nastroj -1 (HUNGRY) .. +1 (INTRIGUED).
func mood() -> float:
	return Run.demon_mood


## Klucz etykiety nastroju: MOOD_HUNGRY (< 0), MOOD_INTRIGUED (> 0), "" (0 – rowno).
func mood_key() -> String:
	if Run.demon_mood < 0.0:
		return "MOOD_HUNGRY"
	if Run.demon_mood > 0.0:
		return "MOOD_INTRIGUED"
	return ""


## Przesuwa nastroj (clamp -1..1) i emituje demon_mood_changed.
func shift_mood(delta: float) -> void:
	Run.demon_mood = clampf(Run.demon_mood + delta, -1.0, 1.0)
	Events.demon_mood_changed.emit(Run.demon_mood)


## Zabicie (Wyrok lub Proba): nastroj w strone HUNGRY; dymek SIN_MATCH przy dopasowaniu, KILL po Probie.
func react_kill(sin_match: bool, trial: bool = false) -> void:
	shift_mood(-Run.stat(&"mood_step"))
	if sin_match:
		say(SAY_SIN_MATCH)
	elif trial:
		say(SAY_KILL)


## Ocalenie (Proba): nastroj w strone INTRIGUED + dymek SPARE.
func react_spare() -> void:
	shift_mood(Run.stat(&"mood_step"))
	say(SAY_SPARE)


## Emituje demon_spoke z losowa (Rng) kwestia zdarzenia. false = brak kwestii w tlumaczeniach.
func say(event: StringName) -> bool:
	var count := line_count(event)
	if count <= 0:
		return false
	var n := Rng.randi_range(1, count)
	Events.demon_spoke.emit(_line_key(event, n))
	return true


## Liczba kwestii DEMON_<ZDARZENIE>_<n> dostepnych w tlumaczeniach.
func line_count(event: StringName) -> int:
	if _line_counts.has(event):
		return int(_line_counts[event])
	var count := 0
	while count < MAX_LINES:
		var key := _line_key(event, count + 1)
		if tr(key) == key:
			break
		count += 1
	_line_counts[event] = count
	return count


func _line_key(event: StringName, n: int) -> String:
	return "DEMON_%s_%d" % [String(event).to_upper(), n]


func _on_helper_joined(_survivor_id: StringName, _helper_id: StringName) -> void:
	say(SAY_CONVERT)
