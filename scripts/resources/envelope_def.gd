# Koperta (M4). Specyfikacja: docs/mechaniki/envelopes.md. Losowanie: EnvelopeSystem (Rng).
class_name EnvelopeDef
extends Resource

## BLOOD = Run.blood, SAND = s piasku (Hourglass), EVENT = tylko ze zdarzen (EnvelopeSystem.open, bez zakupu).
enum PriceType { BLOOD, SAND, EVENT }

const CARDS_DIR := "res://data/cards"

@export var id: StringName
@export var name_key: String                                    # ENV_<ID> w strings.csv
@export var desc_key: String                                    # ENV_<ID>_DESC w strings.csv
@export var price_type: PriceType = PriceType.BLOOD
@export_range(0.0, 3600.0) var price: float = 8.0               # Krew albo s piasku (x envelope_cost_mult), ROBOCZE
@export_range(1, 9) var card_count: int = 3                     # ROBOCZE
@export var rarity_weights: Array[float] = [60.0, 25.0, 8.0, 4.0, 2.0, 0.8, 0.2]  # wagi rzadkosci 1..7, ROBOCZE
@export var allowed_types: Array[FateCardDef.Type] = []         # puste = wszystkie typy
@export var sprite: Texture2D
# --- M7 (docs/mechaniki/gamble.md) ---
## SAND: > 0 = cena to price_ratio x Run.stat(start_sand) (skala dlugosci zycia, D-068); 0 = stala price.
@export_range(0.0, 10.0) var price_ratio: float = 0.0          # ROBOCZE
## Koperta-hazard (Czarna): pauza &"gamble", karta czeka na PRZYJMIJ / PRZELOSUJ (Balance.black_redraws).
@export var gamble: bool = false
## > 0: ostatnia karta losowana tylko z rzadkosci >= tej (Lakowa: 7, Legendarna). 0 = brak gwarancji.
@export_range(0, 7) var guaranteed_rarity: int = 0              # ROBOCZE


## Czy karta moze trafic do tej Koperty: typ dozwolony i (Q-051) karta nie jest wylaczna dla innych Kopert.
func allows(card: FateCardDef) -> bool:
	return card != null and (allowed_types.is_empty() or allowed_types.has(card.type)) and card.fits_envelope(id)


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id == &"":
		out.append("brak id")
	if rarity_weights.size() != FateCardDef.RARITY_MAX:
		out.append("rarity_weights: %d wartosci, wymagane %d" % [rarity_weights.size(), FateCardDef.RARITY_MAX])
	var total := 0.0
	for w in rarity_weights:
		if w < 0.0:
			out.append("rarity_weights: waga < 0")
		total += w
	if total <= 0.0:
		out.append("rarity_weights: suma <= 0")
	if price_type == PriceType.EVENT:
		if price > 0.0:
			out.append("UWAGA: Koperta EVENT z cena > 0 – cena jest ignorowana")
	elif price <= 0.0 and price_ratio <= 0.0:
		out.append("price <= 0 dla Koperty na sprzedaz")
	if price_ratio > 0.0 and price_type != PriceType.SAND:
		out.append("UWAGA: price_ratio dziala tylko dla Koperty za piasek (SAND)")
	if card_count < 1:
		out.append("card_count < 1")
	_check_cards(out)
	return out


# Ostrzega o rzadkosciach z waga > 0 bez zadnej dozwolonej karty w data/cards/ (szansa spada do 0).
func _check_cards(out: PackedStringArray) -> void:
	var has_rarity: Array[bool] = []
	has_rarity.resize(FateCardDef.RARITY_MAX)
	has_rarity.fill(false)
	var dir := DirAccess.open(CARDS_DIR)
	if dir != null:
		for file in dir.get_files():
			var name := file.trim_suffix(".remap")
			if not name.ends_with(".tres"):
				continue
			var card := ResourceLoader.load(CARDS_DIR.path_join(name)) as FateCardDef
			if allows(card) and card.rarity >= 1 and card.rarity <= FateCardDef.RARITY_MAX:
				has_rarity[card.rarity - 1] = true
	if guaranteed_rarity > 0:
		var any := false
		for r in range(guaranteed_rarity, FateCardDef.RARITY_MAX + 1):
			any = any or has_rarity[r - 1]
		if not any:
			out.append("UWAGA: guaranteed_rarity %d bez dozwolonej karty tej rzadkosci – losuje z najwyzszej dostepnej" % guaranteed_rarity)
	for i in mini(rarity_weights.size(), FateCardDef.RARITY_MAX):
		if rarity_weights[i] > 0.0 and not has_rarity[i]:
			out.append("UWAGA: rzadkosc %d ma wage %s, ale brak dozwolonej karty w data/cards/ – szansa 0" % [i + 1, rarity_weights[i]])
