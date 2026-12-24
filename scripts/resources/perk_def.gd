# Definicja perka (data/perks/<id>.tres; dane – Projektant perkow, klasa – Mechanik). Pula perkow zdobywanych W BIEGU
# (druki wyboru, pasek perkow w Piwnicy); Akta pracownika usuniete 24.12.2026 – bez cen, galezi i wymagan.
# Efekty w formacie katalogu: [{"type": "<id z data/effects_catalog.json>", …}] – EffectSystem.apply_life_start()
# naklada Run.perks ze zrodlem perk:<id>.
class_name PerkDef
extends Resource

## implemented – efekty dzialaja; waiting_for_effect – typ/stat jeszcze bez czytelnika.
const STATUSES: Array[StringName] = [&"implemented", &"waiting_for_effect"]

@export var id: StringName = &""
@export var name_key: String = ""
@export var desc_key: String = ""
## Q-111 (M8): liczby w opisie (TextFmt, jak MachineDef) – {nazwa: [zrodlo, format]}, np.
## {"pct": ["@effects.0.value", "inv_pct"]}; {} = opis bez liczb z danych. UI: TextFmt.text(def).
@export var desc_args: Dictionary = {}
## [{"type": "stat_mod", "stat": "start_sand", "op": "add", "value": 30}, …]
@export var effects: Array[Dictionary] = []
## id ikony 24×24 w data/assets.json (icon_perk_<id>).
@export var icon_id: StringName = &""
@export var status: StringName = &"implemented"
@export_multiline var note: String = ""


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id == &"":
		out.append("brak id")
	if not STATUSES.has(status):
		out.append("status '%s' spoza %s" % [status, STATUSES])
	if effects.is_empty():
		out.append("brak efektow")
	if name_key == "" or desc_key == "":
		out.append("brak name_key/desc_key")
	for e in effects:
		if not e.has("type"):
			out.append("efekt bez pola type: %s" % e)
	return out
