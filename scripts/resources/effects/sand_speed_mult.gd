# Klatwa / blogoslawienstwo czasu: tempo piasku x mult przez duration s czasu gry (bez pauz).
# Hourglass.add_time_mult(source, ...): ta sama karta drugi raz odnawia czas (nie kumuluje sie).
class_name SandSpeedMult
extends CardEffect

@export_range(0.0, 10.0) var mult: float = 2.0         # ROBOCZE
@export_range(0.0, 600.0) var duration: float = 20.0   # s czasu gry; 0 = do konca zycia, ROBOCZE


func apply(_run: Node, source: StringName) -> bool:
	if not can_apply():
		return false
	Hourglass.add_time_mult(source, mult, duration)
	return true


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if is_equal_approx(mult, 1.0):
		out.append("SandSpeedMult: mult = 1 (karta nic nie robi)")
	if duration <= 0.0:
		out.append("UWAGA: SandSpeedMult bez duration – dziala do konca zycia")
	return out
