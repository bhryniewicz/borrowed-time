# Obiekt planszy postawiony przez umiejetnosc pulapki: bariera, krag, mgla, prog… Tworzy go TrapField.add_zone
# (w umiejetnosci: base.gd spawn_zone). Liczby dziala z `props` – klucze i znaczenie: field.gd ZONE_PROPS.
extends RefCounted

var id: int = 0
## Nazwa ksztaltu dla UI (wall, ring, mist, ward, threshold, time…) – logika jej nie czyta.
var kind: StringName = &""
## Id pulapki, ktora ja postawila, i klucz umiejetnosci.
var machine: int = -1
var ability: StringName = &""
## Miejsce posadzki, w ktorym stoi, i miejsca, ktore obejmuje (puste przy everywhere).
var cell: int = -1
var cells: Array[int] = []
var everywhere: bool = false
## Zycie bariery; hp_max 0 = niezniszczalna.
var hp: float = 0.0
var hp_max: float = 0.0
## Tick czasu zycia, w ktorym znika (0 = do konca fali), i dlugosc w tickach.
var until: int = 0
var ticks: int = 0
var props: Dictionary = {}


func prop(name: StringName) -> float:
	return float(props.get(String(name), 0.0))


func covers_cell(c: int) -> bool:
	return everywhere or cells.has(c)


func covers_machine(m: MachineSystem.MachineInst) -> bool:
	return m != null and covers_cell(m.cells[0])


## Punkty zycia do pokazania (0 tylko przy rozbitej).
func points() -> int:
	return maxi(0, ceili(hp - ResolveSystem.EPS))


func to_json() -> Dictionary:
	return {"id": id, "kind": String(kind), "machine": machine, "ability": String(ability), "cell": cell,
		"cells": cells.duplicate(), "everywhere": everywhere, "hp": points(), "hp_max": ceili(hp_max),
		"left_s": DB.balance.ticks_to_s(maxi(0, until - Run.life_time_ticks)) if until > 0 else -1.0,
		"duration_s": DB.balance.ticks_to_s(ticks), "props": props.duplicate()}
