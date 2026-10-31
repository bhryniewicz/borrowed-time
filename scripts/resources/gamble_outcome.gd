# Jeden wynik w tabeli hazardu (GambleTableDef): pole Kola Demona albo sciana Kosci Demona (M7).
# Specyfikacja: docs/mechaniki/gamble.md. Zwykle sub_resource w data/gamble/<id>.tres.
class_name GambleOutcome
extends Resource

## PAY = wyplata stawka x mnoznik; BACKFIRE = odbicie (stawka przepada); KILL = stawka przepada, ofiara ginie
## (tylko Ruletka); CURSE = stawka przepada + losowa karta Przeklenstwa; ENVELOPE = wyplata + darmowa Koperta.
enum Kind { PAY, BACKFIRE, KILL, CURSE, ENVELOPE }

@export var id: StringName
@export var label_key: String                                 # GAMBLE_OUT_<ID> w strings.csv
@export var kind: Kind = Kind.PAY
@export_range(0.0, 100.0) var weight: float = 1.0            # waga losowania (np. liczba pol na kole), ROBOCZE
@export_range(0.0, 100.0) var fair_mult: float = 0.0         # uczciwy mnoznik stawki (przed marza), ROBOCZE
@export var envelope_id: StringName = &""                     # ENVELOPE: Koperta otwierana po zamknieciu okna


## Czy wynik zwraca stawke x mnoznik (wygrana).
func pays() -> bool:
	return kind == Kind.PAY or kind == Kind.ENVELOPE


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id == &"":
		out.append("GambleOutcome: brak id")
	if weight < 0.0:
		out.append("GambleOutcome %s: weight < 0" % id)
	if pays() and fair_mult <= 0.0:
		out.append("GambleOutcome %s: wygrana z fair_mult <= 0" % id)
	if not pays() and fair_mult > 0.0:
		out.append("GambleOutcome %s: przegrana (BACKFIRE/KILL/CURSE) z fair_mult > 0" % id)
	if kind == Kind.ENVELOPE and envelope_id == &"":
		out.append("GambleOutcome %s: ENVELOPE bez envelope_id" % id)
	return out
