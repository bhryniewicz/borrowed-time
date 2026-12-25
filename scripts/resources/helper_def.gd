# Pomocnik (data/helpers/*.tres) – Kat (executioner) i Spowiednik (confessor).
# Liczby to sciezki balance.json (tekst) – --override dziala na balance.helpers.*.
# Stan w zyciu: HelperSystem (Run.helpers). Specyfikacja: docs/mechaniki/07_pomocnicy.md, kamien M6 §5–6.
class_name HelperDef
extends Resource

const FAMILIES: Array[StringName] = MachineDef.FAMILIES
const UPKEEP_CURRENCIES: Array[StringName] = [&"blood", &"sand", &"souls"]

@export var id: StringName = &""
@export var name_key: String = ""
@export var desc_key: String = ""
## Liczby w opisie (TextFmt, Q-125): {nazwa: [zrodlo, format]};
## {} = opis bez liczb.
@export var desc_args: Dictionary = {}
## Rodziny Maszyn, przy ktorych moze stac (przy pulapce daje tylko tempo: stat helper_machine_speed_mult).
@export var families: Array[StringName] = []
## Utrzymanie: waluta (blood – Krew int, sand – sekundy piasku, souls – Dusze int: Q-325), ilosc i okres (sciezki
## balance.json).
@export var upkeep_currency: StringName = &"blood"
@export var upkeep_amount: String = ""
@export var upkeep_every_s: String = "helpers.upkeep_every_s"
## Grafika (data/assets.json – Grafik): ikona 32 px i sprite/SpriteFrames na posadzce.
@export var icon_id: StringName = &""
@export var art_id: StringName = &""
@export var note: String = ""


func num(field: StringName, default: float = 0.0) -> float:
	var path := str(get(field))
	if path == "":
		return default
	return DB.balance.resolve_num(path, default)


func fits_family(family: StringName) -> bool:
	return families.has(family)


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id == &"":
		out.append("brak id")
	if name_key == "":
		out.append("brak name_key")
	if families.is_empty():
		out.append("brak rodzin Maszyn")
	for f in families:
		if not FAMILIES.has(f):
			out.append("nieznana rodzina '%s'" % f)
	if not UPKEEP_CURRENCIES.has(upkeep_currency):
		out.append("nieznana waluta utrzymania '%s'" % upkeep_currency)
	for field: StringName in [&"upkeep_amount", &"upkeep_every_s"]:
		var path := str(get(field))
		if path != "" and DB.balance != null and not DB.balance.has_value(path):
			out.append("%s: brak sciezki '%s' w balance.json" % [field, path])
	return out
