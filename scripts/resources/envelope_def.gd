# Koperta (data/envelopes/<id>.tres): cena, wzrost ceny, liczba kart, sposob otwierania, wagi rzadkosci (ukryte – E2,
# D106: UI pokazuje tylko cene, kolor i nazwe). Liczby ROBOCZE (E1, mechaniki/10 §2.3). Losowanie: EnvelopeSystem
# (strumien Rng envelopes). Wagi jako slownik {"1": 60, "2": 30, …} (klucz = rzadkosc 1–7, wagi wzgledne).
# Specyfikacja: docs/mechaniki/10_koperty_i_karty.md §2.3–2.5, §5; kamien M8 §5–7.
class_name EnvelopeDef
extends Resource

const SOURCES: Array[StringName] = [&"shop", &"demon_offer"]
const CURRENCIES: Array[StringName] = [&"blood", &"souls", &"sand", &"none"]
## all – wszystkie karty; one_of – gracz bierze 1 (Popielata); blind – w ciemno (Czarna); all_or_nothing – SIGN/REFUSE
## (Drobny Druk: dobra odkryta + zla zakryta z pieczeciami).
const PICKS: Array[StringName] = [&"all", &"one_of", &"blind", &"all_or_nothing"]

@export var id: StringName = &""
@export var name_key: String = ""
@export var desc_key: String = ""
## Kwestia demona na stole (ENV_SAY_<ID>).
@export var say_key: String = ""
@export var source: StringName = &"shop"
## Kolejnosc w zakladce ENVELOPES.
@export var order: int = 0
## Waluta ceny: blood / souls / sand (Czarna – sam piasek, price_base w sekundach) / none (Drobny Druk).
@export var price_currency: StringName = &"blood"
@export var price_base: float = 0.0
## Kolejna cena = poprzednia × price_growth_mult (zaokr. do price_round, polowki do parzystej) + price_growth_add.
@export var price_growth_mult: float = 1.0
@export var price_growth_add: float = 0.0
@export var price_round: int = 5
## Staly czas w cenie (Szara 0:05, Czerwona/Popielata 0:10) – nie rosnie, bez modyfikatorow.
@export var price_time_s: float = 0.0
@export var card_count: int = 3
@export var pick: StringName = &"all"
## Wagi rzadkosci kart dobrych (i zlych, gdy bad_rarity_weights puste).
@export var rarity_weights: Dictionary = {}
## Szansa zlej karty na karte i limit zlych w Kopercie.
@export var bad_chance: float = 0.0
@export var max_bad: int = 0
@export var bad_rarity_weights: Dictionary = {}
## Czarna: tabela wynikow zamiast bad_chance – [{"bad": bool, "weight": 45, "rarities": {"5": 50, "6": 50}}, …].
@export var outcomes: Array[Dictionary] = []
## Popielata: szansa klauzuli na karte z clause_ok i id kart-kar (klauzula = kara od razu po wyborze).
@export var clause_chance: float = 0.0
@export var clause_cards: Array[StringName] = []
## Drobny Druk: pieczecie zlej karty -> rzadkosci {"1": [2, 3], "2": [4], "3": [5]}.
@export var seal_rarities: Dictionary = {}
## Grafika (data/assets.json – Grafik).
@export var art_id: StringName = &""
@export var icon_id: StringName = &""
@export_multiline var note: String = ""


## Wagi jako {int rzadkosc: float} (klucze tekstowe albo liczbowe w .tres).
static func weights_of(d: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in d:
		out[int(str(k))] = float(d[k])
	return out


func good_weights() -> Dictionary:
	return weights_of(rarity_weights)


func bad_weights() -> Dictionary:
	return weights_of(bad_rarity_weights) if not bad_rarity_weights.is_empty() else good_weights()


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id == &"":
		out.append("brak id")
	if name_key == "":
		out.append("brak name_key")
	if not SOURCES.has(source):
		out.append("source '%s' spoza %s" % [source, SOURCES])
	if not CURRENCIES.has(price_currency):
		out.append("price_currency '%s' spoza %s" % [price_currency, CURRENCIES])
	if not PICKS.has(pick):
		out.append("pick '%s' spoza %s" % [pick, PICKS])
	if card_count < 1:
		out.append("card_count < 1")
	if price_round < 1:
		out.append("price_round < 1")
	if bad_chance < 0.0 or bad_chance > 1.0 or clause_chance < 0.0 or clause_chance > 1.0:
		out.append("bad_chance/clause_chance poza 0–1")
	for w: Dictionary in [rarity_weights, bad_rarity_weights]:
		for k: Variant in w:
			var r := int(str(k))
			if r < FateCardDef.RARITY_MIN or r > FateCardDef.RARITY_MAX or float(w[k]) < 0.0:
				out.append("waga rzadkosci %s = %s poza 1–7 / < 0" % [k, w[k]])
	if outcomes.is_empty() and rarity_weights.is_empty():
		out.append("brak rarity_weights i outcomes")
	for o in outcomes:
		if not o.has("weight") or not (o.get("rarities", null) is Dictionary):
			out.append("outcome bez weight/rarities: %s" % o)
	if pick == &"all_or_nothing" and seal_rarities.is_empty():
		out.append("Drobny Druk bez seal_rarities")
	return out
