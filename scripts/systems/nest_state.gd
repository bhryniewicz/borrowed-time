# Stan jednego Gniazda w biezacym zyciu (trzyma go Run.nests). Zmienia go tylko TrapSystem /
# VictimSystem / ResolveSystem; UI czyta. Specyfikacja: docs/mechaniki/trap_verdict.md.
class_name NestState
extends RefCounted

var id: int = 0
var unlocked: bool = false
var schematic: SchematicDef = null
var durability: int = 0              # pozostale uzycia
var max_durability: int = 0
var broken: bool = false             # trwalosc 0 – stoi z *Used, blokuje gniazdo do rozbiorki
var cooldown: float = 0.0            # s czasu gry do gotowosci dzwigni (operate_time)
var spent_parts: Dictionary = {}     # czesci zuzyte na budowe (do zwrotu przy rozbiorce)
var victim: Dictionary = {}          # {} albo {"id", "look", "def", "sin"} (VictimSystem)
var trial_help: int = 0              # Proba: liczba HELP dla obecnej ofiary (zeruje sie po rozstrzygnieciu)
var trial_hinder: int = 0            # Proba: liczba HINDER dla obecnej ofiary
var led_by: StringName = &""         # M6: id pomocnika (Spowiednika) prowadzacego Probe z obecna ofiara; &"" = gracz


func _init(nest_id: int = 0, is_unlocked: bool = false) -> void:
	id = nest_id
	unlocked = is_unlocked


func trap() -> TrapDef:
	return schematic.trap if schematic != null else null


func has_trap() -> bool:
	return schematic != null


func has_victim() -> bool:
	return not victim.is_empty()


func victim_id() -> StringName:
	return victim.get("id", &"")


## Czy mozna tu wprowadzic ofiare: odblokowane, sprawna pulapka, brak ofiary.
func can_admit() -> bool:
	return unlocked and has_trap() and not broken and not has_victim()


## Czy mozna pociagnac dzwignie (Wyrok): sprawna pulapka, ofiara w srodku, odnowienie skonczone.
func is_ready() -> bool:
	return unlocked and has_trap() and not broken and has_victim() and cooldown <= 0.0


func clear_trap() -> void:
	schematic = null
	durability = 0
	max_durability = 0
	broken = false
	cooldown = 0.0
	spent_parts = {}
	trial_help = 0
	trial_hinder = 0
	led_by = &""
