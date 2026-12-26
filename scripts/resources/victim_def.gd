# Definicja Ciezaru ofiary (data/victims/*.tres): wycena i udzial w fali.
class_name VictimDef
extends Resource

const ONLY_VALUES: Array[StringName] = [&"", &"blood", &"souls"]

## contrite / light / medium / heavy / hardened / timebomb
@export var id: StringName = &""
@export var name_key: String = ""
## Udzial w fali, gdy data/floors.json nie ma pul pieter (creature_pool.gd): waga wzgledna.
@export var weight_share: float = 0.0
## Wycena bazowa (przed postepem zycia i mnoznikami Zsypu).
@export var blood: int = 0
@export var souls: int = 0
## Ofiara jednej waluty: &"blood" (Zatwardzialy) / &"souls" (Skruszony) / &"" (obie).
@export var only: StringName = &""
## Petla pietra: zycie na pietrze 1 (× phase.creature.depth_hp_mult). ROBOCZE.
@export var hp: float = 1.0
## Bomba zegarowa (time_bomb.gd): ile s zegara pietra zabiera jego smierc (0 = zwykly stwor). ROBOCZE.
@export var kill_time_s: float = 0.0
## Stwor z bomba odchodzi po tylu s od dojscia do pulapki, jesli nikt go nie zabije. ROBOCZE.
@export var leave_s: float = 0.0
## id grafiki w data/assets.json (warianty plain/mask/sack: <art_id>_<look>).
@export var art_id: StringName = &""


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id == &"":
		out.append("brak id")
	if not ONLY_VALUES.has(only):
		out.append("only '%s' spoza {'', blood, souls}" % only)
	if only == &"blood" and souls != 0:
		out.append("only=blood, a souls != 0")
	if only == &"souls" and blood != 0:
		out.append("only=souls, a blood != 0")
	if weight_share < 0.0 or weight_share > 1.0:
		out.append("weight_share poza 0–1")
	if hp <= 0.0:
		out.append("hp musi byc > 0")
	if kill_time_s < 0.0 or (kill_time_s > 0.0) != (leave_s > 0.0):
		out.append("kill_time_s >= 0, a leave_s > 0 dokladnie wtedy, gdy kill_time_s > 0")
	if name_key == "":
		out.append("brak name_key")
	return out
