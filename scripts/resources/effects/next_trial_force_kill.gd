# Pakt (na reke): nastepne count Prob konczy sie smiercia. ResolveSystem.trial_chance zwraca wtedy 0
# (UI pokazuje 0%, rzut tez 0 – uczciwie). Licznik: Run.forced_trial_kills (czysci nowe zycie).
class_name NextTrialForceKill
extends CardEffect

@export_range(1, 10) var count: int = 1   # ROBOCZE


func apply(_run: Node, _source: StringName) -> bool:
	if not can_apply():
		return false
	Run.forced_trial_kills += count
	Events.pact_changed.emit(Run.forced_trial_kills)
	return true


## M7: Pakt po postawieniu Zakladu o Probe zrobilby pewniak – blokada do rozstrzygniecia zakladu.
func block_reason() -> StringName:
	if not can_apply():
		return BLOCK_CANNOT_APPLY
	if ResolveSystem.has_trial_bet():
		return &"bet_placed"
	return &""


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if count < 1:
		out.append("NextTrialForceKill: count < 1")
	return out
