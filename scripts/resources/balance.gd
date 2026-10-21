# Rejestr statow (D-005). Kazde pole = stat z zakresem @export_range.
# Wartosc efektywna liczy Run.stat(): (baza + suma add) * iloczyn mult, przycieta do zakresu.
# Opis pol: docs/mechaniki/STATY.md. Instancja: res://data/balance.tres (nigdy nie zapisuj do niej w grze).
class_name Balance
extends Resource

# --- Klepsydra (M1) ---
@export_range(1.0, 3600.0) var start_sand: float = 180.0          # s piasku na starcie zycia, ROBOCZE
@export_range(0.0, 10.0) var sand_rate: float = 1.0               # s piasku na s gry, ROBOCZE
@export_range(0.0, 600.0) var alarm_threshold: float = 30.0       # alarm ponizej tylu s, ROBOCZE
@export_range(0.0, 1.0) var time_mult_min: float = 0.0            # dolna granica iloczynu mnoznikow czasowych, ROBOCZE
@export_range(1.0, 10.0) var time_mult_max: float = 3.0           # gorna granica iloczynu mnoznikow czasowych, ROBOCZE
@export_range(1.0, 600.0) var debug_sand_step: float = 60.0       # F1/F2 w buildzie debug (nie perkowac)

# --- Zaplecze na kolejne kamienie (jeszcze nieuzywane) ---
@export_range(1.0, 9.0, 1.0) var start_nests: float = 1.0         # M2, ROBOCZE
@export_range(1.0, 10.0, 1.0) var queue_size: float = 1.0         # M2, ROBOCZE
@export_range(1.0, 5.0) var scar_mult: float = 1.5                # M5, ROBOCZE
@export_range(0.0, 2.0) var sin_match_blood: float = 0.5          # M3, ROBOCZE
@export_range(0.0, 0.5) var sin_match_survival: float = 0.2       # M3, ROBOCZE
@export_range(1.0, 1000.0, 1.0) var years_goal: float = 100.0     # M5, ROBOCZE


## Zakresy statow z @export_range: {nazwa: Vector2(min, max)}.
func stat_ranges() -> Dictionary:
	var out := {}
	for p in get_property_list():
		if not (p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		if p.hint != PROPERTY_HINT_RANGE:
			continue
		var parts := String(p.hint_string).split(",")
		if parts.size() < 2:
			continue
		out[StringName(p.name)] = Vector2(float(parts[0]), float(parts[1]))
	return out


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	var ranges := stat_ranges()
	for name: StringName in ranges:
		var r: Vector2 = ranges[name]
		var v := float(get(name))
		if v < r.x or v > r.y:
			out.append("%s = %s poza zakresem [%s, %s]" % [name, v, r.x, r.y])
	if alarm_threshold >= start_sand:
		out.append("UWAGA: alarm_threshold >= start_sand – alarm od pierwszej sekundy")
	if time_mult_min > 1.0 or time_mult_max < 1.0:
		out.append("zakres mnoznikow czasowych musi zawierac 1.0")
	return out
