# Czesc do budowy pulapek (KONCEPT §7). Instancje: res://data/parts/<id>.tres.
class_name PartDef
extends Resource

@export var id: StringName
@export var name_key: String                       # PART_<ID> w strings.csv
@export_range(1, 5) var rarity: int = 1             # 1 pospolita … 5 legendarna, ROBOCZE
@export var icon: Texture2D
## M6 Warsztat: Krew za wyrobienie 1 sztuki (0 = nie da sie wyrobic). docs/mechaniki/automation.md
@export_range(0, 1000) var craft_blood: int = 0                # ROBOCZE
## M6 zsyp demona: waga losowania (0 = nie spada ze zsypu).
@export_range(0.0, 100.0) var chute_weight: float = 0.0       # ROBOCZE


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id == &"":
		out.append("brak id")
	if rarity < 1 or rarity > 5:
		out.append("rarity %d poza zakresem 1–5" % rarity)
	if craft_blood < 0:
		out.append("craft_blood < 0")
	if chute_weight < 0.0:
		out.append("chute_weight < 0")
	return out
