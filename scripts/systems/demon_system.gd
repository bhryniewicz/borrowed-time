# Demon – tylko odczyt dla UI: faza wygladu z etapu Niepokoju i nastroj z profilu runu. Bez ticku i bez wlasnego stanu.
# Dymki demona, oferty (Drobny Druk) i samouczek usuniete z gry 22.12.2026 (decyzja autora) – demon nic nie mowi.
class_name DemonSystem
extends RefCounted


## Nastroj na tablicy (W3) z profilu runu: hungry / intrigued / neutral.
func mood() -> StringName:
	return Run.profile.mood() if Run.profile != null else &"neutral"


## v3 (autor 09.11.2026): faza demona (wyglad 1–3) wg etapu Niepokoju – demon.phase_by_stage[etap 0–6]
## (feedback 14.11.2026: 0–2 → 1, 3–4 → 2, 5–6 → 3). Tylko odczyt dla UI.
func phase() -> int:
	var ys := Run.years_sys
	var stage := ys.unrest_stage if ys != null else 0
	var table: Array = DB.balance.get_value("demon.phase_by_stage", [])
	var out := 1
	if not table.is_empty():
		out = int(table[clampi(stage, 0, table.size() - 1)])
	return out


## {mood, phase} – snapshot run.demon.
func state_json() -> Dictionary:
	return {"mood": String(mood()), "phase": phase()}
