# Tabela wynikow hazardu (M7): Kolo Demona (TrapDef.roulette_table) i Kosc Demona (Gra z Demonem).
# Instancje: res://data/gamble/<id>.tres. Specyfikacja: docs/mechaniki/gamble.md.
# Szanse = weight / suma wag; mnoznik w grze = floor2(fair_mult x (1 - marza)) – GambleMath.
class_name GambleTableDef
extends Resource

const EV_EPS := 0.001

@export var id: StringName
@export var name_key: String                                  # GAMBLE_<ID> w strings.csv
@export var outcomes: Array[GambleOutcome] = []


## Szanse wynikow (suma 1; same zera przy pustej tabeli).
func chances() -> Array[float]:
	var out: Array[float] = []
	var total := 0.0
	for o in outcomes:
		var w := maxf(o.weight, 0.0) if o != null else 0.0
		out.append(w)
		total += w
	if total > 0.0:
		for i in out.size():
			out[i] /= total
	return out


## Wartosc oczekiwana przed marza: suma p x fair_mult (projekt: 1.0).
func fair_ev() -> float:
	var p := chances()
	var ev := 0.0
	for i in outcomes.size():
		if outcomes[i] != null and outcomes[i].pays():
			ev += p[i] * outcomes[i].fair_mult
	return ev


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id == &"":
		out.append("brak id")
	if outcomes.is_empty():
		out.append("tabela bez wynikow")
		return out
	var total := 0.0
	var any_pay := false
	for o in outcomes:
		if o == null:
			out.append("pusty wpis w outcomes")
			continue
		out.append_array(o._validate())
		total += maxf(o.weight, 0.0)
		any_pay = any_pay or o.pays()
	if total <= 0.0:
		out.append("suma wag <= 0")
	if not any_pay:
		out.append("UWAGA: tabela bez zadnej wygranej")
	var ev := fair_ev()
	if absf(ev - 1.0) > EV_EPS:
		out.append("UWAGA: uczciwe EV tabeli = %.4f (projekt: 1.0; marza dochodzi z Balance)" % ev)
	return out
