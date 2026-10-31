# Typ pulapki (KONCEPT §5). Instancje: res://data/traps/<id>.tres. Specyfikacja: docs/mechaniki/trap_verdict.md.
# Poziomy, koszt i czesci sa w SchematicDef (data/schematics/), nie tutaj.
class_name TrapDef
extends Resource

enum Kind { VERDICT, TRIAL, ROULETTE }
## Rodzaj premii za dopasowanie grzechu (SIN MATCH): wiecej Krwi albo wieksza szansa przezycia (tylko Proba).
enum SinMatch { BLOOD, SURVIVAL }
## Ruletka (M7, docs/mechaniki/gamble.md): Beben (naboje do wyboru), Trzy Fiolki (pije po kolei, wyplata), Kolo (tabela).
enum RouletteMode { DRUM, VIALS, WHEEL }

@export var id: StringName
@export var name_key: String                                  # TRAP_<ID> w strings.csv
@export var kind: Kind = Kind.VERDICT
@export var sprite_idle: Texture2D
@export var sprite_used: Texture2D                            # zepsuta / po uzyciu (*Used)
@export_range(1, 50) var base_durability: int = 5            # uzycia do zepsucia, ROBOCZE
@export_range(0.0, 60.0) var operate_time: float = 2.0       # s czasu gry: odnowienie po uzyciu (cooldown), ROBOCZE
@export_range(0, 20) var soul_yield: int = 1                 # Dusze za smierc ofiary, ROBOCZE
@export_range(0, 100) var blood_yield: int = 0               # Krew za smierc ofiary, ROBOCZE
@export_range(0.0, 600.0) var sand_yield: float = 0.0        # s piasku od razu za smierc (M2: 0), ROBOCZE
@export_range(0.0, 1.0) var base_survival: float = 0.0       # tylko Proba (M3), ROBOCZE
@export var sin_bonus: SinDef                                 # grzech, na ktory pulapka jest skuteczniejsza (SIN MATCH), ROBOCZE
@export var sin_match_kind: SinMatch = SinMatch.BLOOD         # premia SIN MATCH: Balance.sin_match_blood albo sin_match_survival, ROBOCZE
@export var task_key: String = ""                             # opis zadania Proby na ekranie 08 (TRAP_<ID>_TASK)
# --- Ruletka (M7) ---
@export var roulette_mode: RouletteMode = RouletteMode.DRUM
@export_range(2, 12) var roulette_slots: int = 6              # DRUM: komory, VIALS: fiolki, ROBOCZE
@export_range(1, 11) var roulette_deadly: int = 1             # VIALS: fiolki z trucizna, ROBOCZE
## DRUM: liczby naboi do wyboru (np. [1, 3, 5]); VIALS: po ilu wypitych wolno wyplacic (np. [1, 2]). ROBOCZE
@export var roulette_rounds: Array[int] = []
@export var roulette_table: GambleTableDef                     # WHEEL: pola kola (data/gamble/), ROBOCZE


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id == &"":
		out.append("brak id")
	if base_durability < 1:
		out.append("base_durability < 1")
	if sin_bonus == null:
		out.append("UWAGA: brak sin_bonus – pulapka bez SIN MATCH")
	match kind:
		Kind.VERDICT:
			if base_survival > 0.0:
				out.append("UWAGA: Wyrok z base_survival > 0 – pole ignorowane (Wyrok zawsze zabija)")
			if soul_yield <= 0 and blood_yield <= 0 and sand_yield <= 0.0:
				out.append("Wyrok bez zadnej nagrody (soul/blood/sand_yield = 0)")
			if sin_match_kind == SinMatch.SURVIVAL:
				out.append("Wyrok z sin_match_kind SURVIVAL – Wyrok zawsze zabija, uzyj BLOOD")
		Kind.TRIAL:
			if base_survival <= 0.0:
				out.append("Proba bez base_survival")
			if task_key == "":
				out.append("UWAGA: Proba bez task_key (opis zadania na ekranie 08)")
		Kind.ROULETTE:
			if base_survival > 0.0:
				out.append("UWAGA: Ruletka z base_survival > 0 – pole ignorowane (szanse z roulette_*)")
			if sin_match_kind == SinMatch.SURVIVAL:
				out.append("Ruletka z sin_match_kind SURVIVAL – szanse Ruletki sa stale, uzyj BLOOD")
			_validate_roulette(out)
	return out


func _validate_roulette(out: PackedStringArray) -> void:
	match roulette_mode:
		RouletteMode.DRUM:
			if roulette_rounds.is_empty():
				out.append("Beben bez roulette_rounds (liczby naboi)")
			for k in roulette_rounds:
				if k < 1 or k >= roulette_slots:
					out.append("Beben: %d naboi poza 1..%d (pewny wynik)" % [k, roulette_slots - 1])
		RouletteMode.VIALS:
			if roulette_deadly < 1 or roulette_deadly >= roulette_slots:
				out.append("Fiolki: roulette_deadly %d poza 1..%d" % [roulette_deadly, roulette_slots - 1])
			if roulette_rounds.is_empty():
				out.append("Fiolki bez roulette_rounds (punkty wyplaty)")
			for j in roulette_rounds:
				if j < 1 or j > roulette_slots - roulette_deadly:
					out.append("Fiolki: wyplata po %d poza 1..%d (dalej pewna smierc)" % [j, roulette_slots - roulette_deadly])
		RouletteMode.WHEEL:
			if roulette_table == null:
				out.append("Kolo bez roulette_table")
