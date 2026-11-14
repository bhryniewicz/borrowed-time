# Definicja Maszyny (data/machines/*.tres). Specyfikacja: docs/mechaniki/03_maszyny.md §2, §5; kamien M2 §5–6.
# Liczby ROBOCZE (balans.md §4.1). Grafika po id z data/assets.json (art_id, icon_id) – bez tekstur w definicji.
class_name MachineDef
extends Resource

const FAMILIES: Array[StringName] = [&"verdict", &"penance", &"trial"]
const SLOT_SIZES: Array[int] = [1, 2, 4]
## Z09 (D206, D218): tag sin usuniety razem z grzechami.
const TAGS: Array[StringName] = [&"series"]
## Reguly szczegolne (M5, mechaniki/03 §2.9): parametry w balance.json → resolve.*.
const RULES: Array[StringName] = [&"wheel_streak", &"cage_slow", &"breath_survivor", &"coil_fixed", &"jar_backfire"]

@export var id: StringName = &""
@export var name_key: String = ""
@export var desc_key: String = ""
## M5: opis reguly szczegolnej (MACHINE_<ID>_RULE; pusty = brak reguly).
@export var rule_key: String = ""
## Q-095 (M5): liczby w opisie z danych – {nazwa: [zrodlo, format]}; zrodlo = sciezka balance.json, liczba albo
## "@pole" definicji (np. "@work_time_s"); format: int | num | pct | mult | mmss (TextFmt).
## Tekst: {nazwa} w strings.csv.
@export var desc_args: Dictionary = {}
## verdict (Wyrok – Krew) / penance (Pokuta – Dusze) / trial (Proba – los ×2).
@export var family: StringName = &"verdict"
@export_range(1, 3) var tier: int = 1
## Gniazda: 1 / 2 / 4 (M4).
@export var slot_size: int = 1
## Koszt budowy kazdej sztuki (D15). Tier I: tylko piasek (D14). ROBOCZE.
@export var cost_sand_s: float = 0.0
@export var cost_blood: int = 0
@export var cost_souls: int = 0
@export var cost_scrap: int = 0
@export var cost_crystal_any: int = 0
## Czas pracy od wejscia ofiary do wyniku (M11). ROBOCZE.
@export var work_time_s: float = 5.0
## Przerwa po cyklu; < 0 = stat machine_cooldown_s (balance machines.cooldown_s, M11: 1 s).
@export var cooldown_s: float = -1.0
@export_range(0, 1) var crystal_slots: int = 0
## Tagi M10: series (tier I – brak).
@export var tags: Array[StringName] = []
## Seria (M5): ile ofiar naraz (2–3); start cyklu, gdy komplet albo po machines.series_wait_s od pierwszej.
@export_range(1, 3) var series_size: int = 1
## Z09 (D218): stala premia do sumy premii lupu (Krew i Dusze; mechaniki/02 §2.3) – zastepuje Grzech: srednia
## wartosc dawnego SIN MATCH (resolve.sin_match_loot 0.5 × szansa trafienia 1/7) ≈ 0.07. ROBOCZE.
@export_range(0.0, 1.0) var loot_bonus_pct: float = 0.0
## Proba: bazowa szansa przezycia w punktach procentowych (0–100). ROBOCZE: tier I 50 (balans.md §7).
@export_range(0, 100) var trial_base_survive: int = 0
## Szansa na Trofeum przy smierci (pkt). K1: Proba tier I 30; Wyrok tier I 0.
@export_range(0, 100) var trophy_chance: int = 0
## Szansa na Ocalonego przy przezyciu (pkt). K1: Proba tier I 30; Pokuta tier I 0.
@export_range(0, 100) var survivor_chance: int = 0
## Mnoznik lupu Maszyny (Zelazna Panna 1.6 – M5). Tier I: 1.0.
@export var loot_mult: float = 1.0
## Regula szczegolna (M5: wheel_streak, cage_slow, coil_fixed, jar_backfire). Tier I: pusta.
@export var special_rule: StringName = &""
## id grafiki/animacji w data/assets.json (Grafik/Animator).
@export var art_id: StringName = &""
@export var icon_id: StringName = &""
@export var note: String = ""


func has_tag(tag: StringName) -> bool:
	return tags.has(tag)


## Wpisy z prefiksem "UWAGA:" to ostrzezenia (DB.validate).
func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id == &"":
		out.append("brak id")
	if not FAMILIES.has(family):
		out.append("nieznana rodzina '%s' (verdict/penance/trial)" % family)
	if not SLOT_SIZES.has(slot_size):
		out.append("slot_size %d spoza {1, 2, 4} (M4)" % slot_size)
	if tier == 1 and crystal_slots > 0:
		out.append("tier I bez slotu krysztalu (mechaniki/04 §2.4)")
	if tier == 1 and cost_scrap > 0:
		out.append("tier I nie kosztuje Zlomu (D14)")
	for t in tags:
		if not TAGS.has(t):
			out.append("nieznany tag '%s' (M10: series)" % t)
	if has_tag(&"series") and slot_size < 2:
		out.append("tag series wymaga slot_size >= 2 (mechaniki/03 §5)")
	if has_tag(&"series") != (series_size > 1):
		out.append("tag series wymaga series_size >= 2 (i odwrotnie)")
	if series_size > slot_size:
		out.append("series_size %d > slot_size %d" % [series_size, slot_size])
	if special_rule != &"" and not RULES.has(special_rule):
		out.append("nieznana regula '%s' (%s)" % [special_rule, RULES])
	if special_rule != &"" and rule_key == "":
		out.append("UWAGA: regula bez rule_key")
	if tier >= 2 and crystal_slots == 0:
		out.append("UWAGA: tier II+ bez slotu krysztalu (mechaniki/04 §2.4)")
	if tier >= 2 and (cost_blood + cost_souls <= 0 or cost_scrap <= 0):
		out.append("tier II+ kosztuje walute i Zlom (D14, M5 §6)")
	if family == &"trial" and trial_base_survive <= 0:
		out.append("Proba bez trial_base_survive")
	if work_time_s <= 0.0:
		out.append("work_time_s musi byc > 0")
	if name_key == "":
		out.append("brak name_key")
	return out
