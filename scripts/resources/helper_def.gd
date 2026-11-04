# Pomocnik (data/helpers/*.tres) – Kat (executioner) i Spowiednik (confessor): P5–P7, D16, D91.
# Liczby to sciezki balance.json (tekst) – --override dziala na balance.helpers.* (np. A/B trial_points 10 vs 15).
# Stan w zyciu: HelperSystem (Run.helpers). Specyfikacja: docs/mechaniki/07_pomocnicy.md, kamien M6 §5–6.
class_name HelperDef
extends Resource

const FAMILIES: Array[StringName] = [&"verdict", &"penance", &"trial"]
const UPKEEP_CURRENCIES: Array[StringName] = [&"blood", &"sand"]
const SIGNS: Array[int] = [-1, 1]

@export var id: StringName = &""
@export var name_key: String = ""
@export var desc_key: String = ""
## Liczby w opisie (TextFmt, Q-125): {nazwa: [zrodlo, format]}, np. {"pts": ["@trial_points", "int"]};
## {} = opis bez liczb.
@export var desc_args: Dictionary = {}
## Rodziny Maszyn, przy ktorych moze stac (Kat: Wyrok, Proba; Spowiednik: Pokuta, Proba).
@export var families: Array[StringName] = []
## Ciezary, ktore bierze sam (P6; ROBOCZE: Kat + Zatwardzialy, Spowiednik + Skruszony). Rzadkich nigdy.
@export var weights: Array[StringName] = []
## Punkty przezycia w Probie: znak × balance[trial_points] (D16: Spowiednik +, Kat −).
@export var trial_points: String = "helpers.trial_points"
@export var trial_points_sign: int = 1
## Mnoznik Krwi w swojej Maszynie (1.15 = +15% do sumy premii); "" = brak premii.
@export var loot_mult_blood: String = ""
## Punkty szansy Trofeum przy smierci w Probie; "" = brak.
@export var trophy_pts: String = ""
## Utrzymanie: waluta (blood – Krew int, sand – sekundy piasku), ilosc i okres (sciezki balance.json).
@export var upkeep_currency: StringName = &"blood"
@export var upkeep_amount: String = ""
@export var upkeep_every_s: String = "helpers.upkeep_every_s"
## Pozycja Lady z najmem tej klasy (data/counter_items.json).
@export var hire_item: StringName = &""
## Czas przyprowadzenia ofiary (s) przed helper_speed_mult.
@export var fetch_s: String = "helpers.fetch_s"
## Grafika (data/assets.json – Grafik): ikona 32 px i sprite/SpriteFrames na posadzce.
@export var icon_id: StringName = &""
@export var art_id: StringName = &""
@export var note: String = ""


func num(field: StringName, default: float = 0.0) -> float:
	var path := str(get(field))
	if path == "":
		return default
	return DB.balance.resolve_num(path, default)


func trial_pts() -> float:
	return trial_points_sign * num(&"trial_points")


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
	if weights.is_empty():
		out.append("brak Ciezarow (weights)")
	for w in weights:
		var vd := DB.victim(w)
		if vd == null:
			out.append("nieznany Ciezar '%s'" % w)
		elif bool(vd.get(&"is_rare")):
			out.append("Ciezar rzadki '%s' – pomocnik nigdy nie bierze rzadkich (O5)" % w)
	if not SIGNS.has(trial_points_sign):
		out.append("trial_points_sign musi byc -1 albo 1")
	if not UPKEEP_CURRENCIES.has(upkeep_currency):
		out.append("nieznana waluta utrzymania '%s'" % upkeep_currency)
	for field: StringName in [&"trial_points", &"loot_mult_blood", &"trophy_pts", &"upkeep_amount",
			&"upkeep_every_s", &"fetch_s"]:
		var path := str(get(field))
		if path != "" and DB.balance != null and not DB.balance.has_value(path):
			out.append("%s: brak sciezki '%s' w balance.json" % [field, path])
	if hire_item != &"" and DB.counter_item(hire_item).is_empty():
		out.append("hire_item '%s' – brak pozycji w counter_items.json" % hire_item)
	return out
