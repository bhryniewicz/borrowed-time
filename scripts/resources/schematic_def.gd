# Definicja schematu Maszyny na Stole kreslarskim (data/schematics/<id>.tres; M5, mechaniki/09 §2, §5).
# id = id Maszyny (legendarne zaslepki: legendary_<rodzina>, bez Maszyny). Klasa i plik – Mechanik. Decyzja autora
# 21.12.2026: zakupu, Stolu kreslarskiego, celow i oferty demona nie ma – pola cost, offerable i goal (poza
# goal.kind not_in_mvp legendarnych) sa MARTWE: zostaja tylko, by stare .tres sie wczytywaly. Stan wezla liczy
# SchematicSystem.
class_name SchematicDef
extends Resource

const FAMILIES: Array[StringName] = MachineDef.FAMILIES
## Rodzaje celu (D5b): none (tier I), family_victims (tier II: ofiary w rodzinie), family_victims_plus_loot
## (tier III: ofiary + Ocalony z Maszyny rodziny), not_in_mvp (legendarne – zawsze zamkniete).
const GOAL_KINDS: Array[StringName] = [&"none", &"family_victims", &"family_victims_plus_loot", &"not_in_mvp"]
## Tier legendarnej zaslepki (poza MVP).
const TIER_LEGENDARY := 4

@export var id: StringName = &""
## Maszyna odblokowywana schematem (pusta tylko dla legendarnej zaslepki).
@export var machine_id: StringName = &""
@export var family: StringName = &"mech"
@export_range(1, 4) var tier: int = 1
## Poprzednicy (id schematow). requires_any = 0 → wszyscy kupieni; > 0 → co najmniej tylu (tier III: 1 z 2 tier II).
@export var requires: Array[StringName] = []
@export var requires_any: int = 0
## {kind, victims?, loot?} – MARTWE poza kind not_in_mvp (legendarne; ReelSystem.schematic_candidates je pomija).
@export var goal: Dictionary = {"kind": "none"}
## MARTWE od 21.12.2026 (dawna cena odblokowania; logika nie czyta).
@export var cost: Dictionary = {}
## MARTWE od 21.12.2026 (oferty demona nie ma).
@export var offerable: bool = true
@export var legendary: bool = false
## Pozycja wezla na pergaminie w jednostkach siatki (x: kolumna 0–8 – 3 na rodzine, y: 0 legendarny … 3 tier I).
## Dana, nie kod – Grafik przelicza na px.
@export var pos: Vector2 = Vector2.ZERO
## id czarnej sylwetki w data/assets.json (Maszyna znana z poprzednich zyc – S2).
@export var silhouette_id: StringName = &""
@export_multiline var note: String = ""


func goal_kind() -> StringName:
	return StringName(str(goal.get("kind", "none")))


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if resource_path.begins_with(MachineDef.ARCHIVE_DIR):
		return out
	if id == &"":
		out.append("brak id")
	if not FAMILIES.has(family):
		out.append("nieznana rodzina '%s'" % family)
	if not GOAL_KINDS.has(goal_kind()):
		out.append("goal.kind '%s' spoza %s" % [goal_kind(), GOAL_KINDS])
	if legendary:
		if tier != TIER_LEGENDARY:
			out.append("legendarny schemat ma tier %d" % TIER_LEGENDARY)
		if goal_kind() != &"not_in_mvp":
			out.append("legendarny schemat ma goal.kind not_in_mvp")
	else:
		if machine_id == &"":
			out.append("brak machine_id")
		elif machine_id != id:
			out.append("id schematu = id Maszyny (mechaniki/09 §5)")
		if tier < 1 or tier > 3:
			out.append("tier %d poza 1–3" % tier)
		if tier >= 2 and requires.is_empty():
			out.append("tier II+ wymaga poprzednika")
	if requires_any < 0 or requires_any > requires.size():
		out.append("requires_any %d poza 0–%d" % [requires_any, requires.size()])
	if requires.has(id):
		out.append("schemat wymaga sam siebie")
	return out
