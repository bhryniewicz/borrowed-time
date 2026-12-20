# Definicja Ciezaru grzechu ofiary (data/victims/*.tres): wycena, udzial w fali, mnoznik czasu pracy.
# Specyfikacja: docs/mechaniki/05_ofiary_i_zsyp.md §2.4, 02_krew_i_dusze.md §2.1 (O3). Liczby [K] z balans.md §3.1.
class_name VictimDef
extends Resource

const ONLY_VALUES: Array[StringName] = [&"", &"blood", &"souls"]

## contrite / light / medium / heavy / hardened / innocent
@export var id: StringName = &""
@export var name_key: String = ""
## Udzial w fali (Sito 0). Zwykli (is_rare false): waga wzgledna w puli zwyklych (O3; × (1 − udzial rzadkich)).
## Rzadcy: udzial informacyjny przy Sicie 0 (Niewinny 0.03, Szczegolny 0.02 / ich liczba – ROBOCZE); podzial z
## balance.json → victims.rare_pct_base / innocent_share_of_rare i Sita (VictimSystem.share_table, DB.validate).
@export var weight_share: float = 0.0
## Wycena bazowa (przed postepem zycia i mnoznikami Zsypu).
@export var blood: int = 0
@export var souls: int = 0
## Ofiara jednej waluty: &"blood" (Zatwardzialy) / &"souls" (Skruszony) / &"" (obie).
@export var only: StringName = &""
@export var is_rare: bool = false
## Mnoznik czasu pracy Maszyny (Niewinny 1.5 – M11).
@export var work_time_mult: float = 1.0
## Dodatek do szansy przezycia w Probie (pkt; Szczegolny −15 – M7).
@export var trial_points_add: int = 0
## Poswiata rzadkich (M7, tylko UI).
@export var glow: bool = false
## Szczegolny Potepiony (M7): clockmaker/smith/usurer/gambler/priest/heretic/peddler/succubus; pusty = zwykly.
@export var special_id: StringName = &""
## M7: rodzaj specjalnego Trofeum zabitego Szczegolnego (data/trophies.json: clock/hammer/purse/deck/rosary).
@export var trophy_special: StringName = &""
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
	if work_time_mult <= 0.0:
		out.append("work_time_mult musi byc > 0")
	if name_key == "":
		out.append("brak name_key")
	if special_id != &"" and not is_rare:
		out.append("Szczegolny (special_id) musi byc is_rare (O5)")
	if special_id != &"" and trophy_special == &"":
		out.append("Szczegolny bez trophy_special (Z2)")
	if special_id == &"" and trophy_special != &"":
		out.append("trophy_special tylko dla Szczegolnych")
	return out
