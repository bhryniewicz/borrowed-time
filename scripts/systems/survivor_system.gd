# Ocaleni – zalazek M2 (ROBOCZE, M2 §2): Ocalony idzie od razu do Choru (Run.choir_count, max
# survivors.choir_slots_start – P2); Chor placi survivors.choir_income × czlonkowie co survivors.choir_every_s
# (zegar Run.life_time_ticks, stoi w pauzie). Pelny Chor -> Ocalony przepada (to: "none"). M6: karta Ocalonego
# (CHOIR / ALEMBIC / RECRUIT) zastapi ten skrot. Specyfikacja: docs/mechaniki/06_ocaleni_chor_alembik.md. Run.survivors.
class_name SurvivorSystem
extends RefCounted

const TO_CHOIR: StringName = &"choir"
const TO_NONE: StringName = &"none"

var choir_ticks: int = 0
var survivors_total: int = 0


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	pass


func tick(_ticks: int = 1) -> void:
	var every := DB.balance.s_to_ticks(float(DB.balance.get_value("survivors.choir_every_s", 0.0)))
	if every <= 0:
		return
	choir_ticks += 1
	if choir_ticks < every:
		return
	choir_ticks = 0
	if Run.choir_count > 0:
		Run.earn(&"souls", int(DB.balance.get_value("survivors.choir_income", 0)) * Run.choir_count, &"choir")


func choir_slots() -> int:
	return int(DB.balance.get_value("survivors.choir_slots_start", 0))


## Ocalony z Maszyny (ResolveSystem). Do Choru, gdy jest miejsce.
func on_survivor(m: MachineSystem.MachineInst, v: VictimSystem.VictimInst) -> void:
	survivors_total += 1
	var to := TO_NONE
	if Run.choir_count < choir_slots():
		Run.choir_count += 1
		to = TO_CHOIR
	EventBus.emit(&"survivor_appeared", {
		"machine": m.id, "def": String(m.def_id), "victim": v.id, "weight": String(v.weight_id),
		"to": String(to), "choir_count": Run.choir_count, "choir_slots": choir_slots(),
	})


func next_payment_s() -> float:
	var every := DB.balance.s_to_ticks(float(DB.balance.get_value("survivors.choir_every_s", 0.0)))
	return DB.balance.ticks_to_s(maxi(0, every - choir_ticks))


func to_json() -> Dictionary:
	return {
		"choir_count": Run.choir_count, "choir_slots": choir_slots(), "next_payment_s": next_payment_s(),
		"income": int(DB.balance.get_value("survivors.choir_income", 0)) * Run.choir_count,
		"survivors_total": survivors_total,
	}
