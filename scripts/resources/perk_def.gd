# Definicja perka Drzewa Blizn (data/perks/<id>.tres; dane – Projektant perkow, klasa – Mechanik).
# Cena w grze = base_cost + Meta.perks_owned.size() × scar_tree.price_step_per_perk (B3, ScarTreeSystem.price).
# Efekty w formacie katalogu: [{"type": "<id z data/effects_catalog.json>", …}] – nakladane na start zycia przez
# EffectSystem.apply_life_start() ze zrodlem perk:<id>; Pakty dodatkowo price_effects (cena dzialajaca zawsze, zrodlo
# pact:<id>). Specyfikacja: docs/mechaniki/00_przeglad_petla_gry.md §10, docs/perki/00 §6.1, docs/perki/01.
class_name PerkDef
extends Resource

const BRANCHES: Array[StringName] = [
	&"hourglass", &"machines", &"draftsman", &"victims", &"helpers", &"gamble", &"junction", &"pact", &"capstone",
]
## Gałęzie zwykle (tier 1–4); reszta ma tier 0.
const LINEAR_BRANCHES: Array[StringName] = [&"hourglass", &"machines", &"draftsman", &"victims", &"helpers", &"gamble"]
const SHAPES: Array[StringName] = [&"circle", &"octagon", &"diamond", &"pact", &"capstone"]
## implemented – efekty dzialaja; waiting_for_effect – widoczny, kupowalny, NOT YET IN GAME (typ/stat bez czytelnika);
## placeholder – wolny wezel bez efektow (niekupowalny).
const STATUSES: Array[StringName] = [&"implemented", &"waiting_for_effect", &"placeholder"]

@export var id: StringName = &""
@export var name_key: String = ""
@export var desc_key: String = ""
## Q-111 (M8): liczby w opisie (TextFmt, jak MachineDef) – {nazwa: [zrodlo, format]}, np.
## {"pct": ["@effects.0.value", "inv_pct"]}; {} = opis bez liczb z danych. UI: TextFmt.text(def).
@export var desc_args: Dictionary = {}
@export var branch: StringName = &"hourglass"
## 1–4 w galezi; 0 dla zbiegu, Paktu i szczytu.
@export_range(0, 4) var tier: int = 1
## Blizny (bez doplaty za wyryte). ROBOCZE (perki/01 §2–5).
@export var base_cost: int = 0
## id perkow; requires_any = 0 → wszystkie, > 0 → co najmniej tyle z listy (Druga Szansa: 2 z 3 Paktow).
@export var requires: Array[StringName] = []
@export var requires_any: int = 0
## [{"type": "stat_mod", "stat": "start_sand", "op": "add", "value": 30}, …]
@export var effects: Array[Dictionary] = []
## Tylko Pakty: cena dzialajaca zawsze (od Kregu V tylko aktywny Pakt – Meta.active_pact, L5).
@export var price_effects: Array[Dictionary] = []
## id ikony 24×24 w data/assets.json (icon_perk_<id>).
@export var icon_id: StringName = &""
## Pozycja wezla w px swiata drzewa 720×700 (na ekranie ×3). Dana, nie kod – grafik moze korygowac.
@export var pos: Vector2 = Vector2.ZERO
@export var shape: StringName = &"circle"
@export var status: StringName = &"implemented"
## Kamien, w ktorym efekt zacznie dzialac (tylko waiting_for_effect, np. "M4").
@export var effect_milestone: String = ""
@export_multiline var note: String = ""


func is_pact() -> bool:
	return branch == &"pact"


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id == &"":
		out.append("brak id")
	if not BRANCHES.has(branch):
		out.append("branch '%s' spoza %s" % [branch, BRANCHES])
	if LINEAR_BRANCHES.has(branch):
		if tier < 1 or tier > 4:
			out.append("tier %d – w galezi %s ma byc 1–4" % [tier, branch])
	elif tier != 0:
		out.append("tier %d – zbieg/Pakt/szczyt ma tier 0" % tier)
	if not SHAPES.has(shape):
		out.append("shape '%s' spoza %s" % [shape, SHAPES])
	if not STATUSES.has(status):
		out.append("status '%s' spoza %s" % [status, STATUSES])
	if base_cost < 0:
		out.append("base_cost < 0")
	if requires_any < 0 or requires_any > requires.size():
		out.append("requires_any %d poza 0–%d (liczba requires)" % [requires_any, requires.size()])
	if requires.has(id):
		out.append("perk wymaga sam siebie")
	if not price_effects.is_empty() and not is_pact():
		out.append("price_effects tylko dla Paktow (branch pact)")
	if status == &"placeholder" and not effects.is_empty():
		out.append("UWAGA: placeholder z efektami – efekty i tak sie nie naloza (niekupowalny)")
	if status != &"placeholder" and effects.is_empty():
		out.append("brak efektow (status %s)" % status)
	if status == &"waiting_for_effect" and effect_milestone == "":
		out.append("UWAGA: waiting_for_effect bez effect_milestone")
	if name_key == "" or desc_key == "":
		out.append("brak name_key/desc_key")
	for e in effects + price_effects:
		if not e.has("type"):
			out.append("efekt bez pola type: %s" % e)
	return out
