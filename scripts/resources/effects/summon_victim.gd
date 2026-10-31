# Karta Ofiary (na reke): dokłada ofiare na koniec kolejki drzwi.
# victim / sin = null -> losowane jak zwykla ofiara (VictimSystem.make_victim, Rng).
class_name SummonVictim
extends CardEffect

const BLOCK_QUEUE_FULL := &"queue_full"

@export var victim: VictimDef
@export var sin: SinDef


func apply(_run: Node, _source: StringName) -> bool:
	if not can_apply():
		return false
	Run.victim_counter += 1
	var v := VictimSystem.make_victim(StringName("victim_%d" % Run.victim_counter))
	if victim != null:
		v["def"] = victim.id
		v["look"] = victim.look
	if sin != null:
		v["sin"] = sin.id
	Run.queue.append(v)
	Events.queue_changed.emit()
	return true


func can_apply() -> bool:
	return not Hourglass.is_life_over() and not VictimSystem.is_queue_full()


func block_reason() -> StringName:
	if Hourglass.is_life_over():
		return BLOCK_CANNOT_APPLY
	return BLOCK_QUEUE_FULL if VictimSystem.is_queue_full() else &""


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if victim == null and sin == null:
		out.append("UWAGA: SummonVictim bez victim i sin – zwykla losowa ofiara")
	return out
