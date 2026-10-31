# Grzech potepionego (KONCEPT §5). Instancje: res://data/sins/<id>.tres. Specyfikacja: docs/mechaniki/trap_trial.md.
# Grzech jest losowany na ofiare (VictimSystem, wagi spawn_weight); pulapka z TrapDef.sin_bonus daje SIN MATCH.
class_name SinDef
extends Resource

const IDS: Array[StringName] = [&"greed", &"wrath", &"sloth", &"pride", &"envy", &"gluttony", &"lust"]
const HELPERS_DIR := "res://data/helpers/"

@export var id: StringName
@export var name_key: String                                  # SIN_<ID> w strings.csv (tabliczka)
@export var helper_class: StringName = &"executioner"        # HelperDef.id podpowiadany po nawroceniu (KONCEPT §6), ROBOCZE poza wrath/sloth
@export_range(0.0, 100.0) var spawn_weight: float = 1.0      # waga losowania grzechu ofiary, ROBOCZE


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id == &"":
		out.append("brak id")
	elif not IDS.has(id):
		out.append("UWAGA: id '%s' spoza 7 grzechow KONCEPTU" % id)
	if helper_class == &"":
		out.append("brak helper_class")
	elif not ResourceLoader.exists(HELPERS_DIR + String(helper_class) + ".tres"):
		out.append("helper_class '%s' nie istnieje w %s" % [helper_class, HELPERS_DIR])
	if spawn_weight <= 0.0:
		out.append("UWAGA: spawn_weight 0 – grzech nigdy nie wypadnie")
	return out
