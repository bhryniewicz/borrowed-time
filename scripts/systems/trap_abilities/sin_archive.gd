# Pieczec progu (Archiwum grzechow): po kilku przybylych stworach pieczetuje wejscie. Kazdy nowy stwor dostaje na progu
# stempel: spowolnienie i obrazenia. Po max_marks stemplach pieczec znika przed czasem (powod used).
# memory.marks = ile stempli juz poszlo. Liczby: data/trap_abilities/sin_archive.json.
extends "res://scripts/systems/trap_abilities/base.gd"

const END_USED: StringName = &"used"


## Pieczetuje tylko wtedy, gdy ktos jeszcze spadnie; stworow juz stojacych nie rusza.
func aim() -> Dictionary:
	var coming := Run.phase.to_spawn + Run.phase.queue > 0 or Run.phase.boss_out != null
	return {"victims": [], "machines": [machine()], "extra": {"marks": int(num("max_marks"))}} if coming else {}


func apply(_target: Dictionary) -> void:
	memory["marks"] = 0
	spawn_zone(&"threshold", {"everywhere": true})


func creature_landed(v: VictimSystem.VictimInst) -> void:
	if not is_active() or v.hp <= 0.0:
		return
	memory["marks"] = int(memory.get("marks", 0)) + 1
	status(v, &"slow", num("slow_s"), num("slow"))
	damage(v, num("damage"))
	if int(memory["marks"]) >= int(num("max_marks")):
		stop(END_USED)
