# Krok samouczka w glosie demona (M9). Pliki: data/tutorials/<id>.tres. System: TutorialSystem.
# Specyfikacja: docs/mechaniki/tutorial.md.
class_name TutorialDef
extends Resource

## Dodatkowy warunek sprawdzany w chwili sygnalu (czyta stan, nie ladunek sygnalu).
enum Condition { NONE, QUEUE_NOT_EMPTY, SOULS_POSITIVE }

const EVENTS_SCRIPT := "res://scripts/autoload/events.gd"

@export var id: StringName
## Nazwa sygnalu w Events, ktory wyzwala dymek (np. &"build_opened").
@export var trigger: StringName
@export var condition: Condition = Condition.NONE
@export var text_key: String                                   # TUT_<ID> w strings.csv
## Dymek pauzuje piasek (&"tutorial"), gdy trwa zycie.
@export var pauses_sand: bool = true
## Kolejnosc, gdy kilka dymkow czeka naraz (mniejszy = wczesniej).
@export_range(0, 100) var priority: int = 10


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id == &"":
		out.append("brak id")
	if text_key == "":
		out.append("brak text_key")
	if trigger == &"":
		out.append("brak trigger")
	else:
		var ev := load(EVENTS_SCRIPT) as Script
		if ev != null and not ev.has_script_signal(trigger):
			out.append("trigger '%s' nie jest sygnalem Events" % trigger)
	return out
