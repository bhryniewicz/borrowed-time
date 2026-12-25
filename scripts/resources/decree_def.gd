# Rozporzadzenie (data/decrees/<id>.tres) – kara z oferty kontrolera (ControllerVisit, YearsSystem; decyzja autora
# 25.12.2026). Jeden rodzaj (kind) moze miec kilka definicji z innymi parametrami; w jednej ofercie jest najwyzej
# jedna definicja danego rodzaju (waluty – jedna na walute). Wykonanie: DecreeOffer. Wszystkie liczby ROBOCZE.
class_name DecreeDef
extends Resource

const BLOCK_PERK: StringName = &"block_perk"
const TAKE_MACHINE: StringName = &"take_machine"
const TAKE_CRYSTALS: StringName = &"take_crystals"
const TAKE_CURRENCY: StringName = &"take_currency"
const END_FLOOR: StringName = &"end_floor"
const KINDS: Array[StringName] = [BLOCK_PERK, TAKE_MACHINE, TAKE_CRYSTALS, TAKE_CURRENCY, END_FLOOR]
const PICK_RANDOM: StringName = &"random"
const PICK_PRICIEST: StringName = &"priciest"
const PICKS: Array[StringName] = [PICK_RANDOM, PICK_PRICIEST]
const CURRENCIES: Array[StringName] = [&"blood", &"souls", &"scrap"]

@export var id: StringName = &""
@export var kind: StringName = &""
@export var name_key: String = ""
## Miejsca {n}, {perk}, {machine} – wypelnia DecreeOffer.to_json (desc_args).
@export var desc_key: String = ""
## Ikona druku (data/assets.json), gdy konkret nie daje wlasnej (perk, pulapka i krysztal daja).
@export var icon: StringName = &""
@export var weight: float = 1.0  # ROBOCZE
## Mnoznik wagi, gdy oferta ma jedna pozycje (komplet kontrolerow).
@export var solo_weight_mult: float = 1.0  # ROBOCZE
## take_machine: random | priciest; true = krysztaly z pulapki wracaja do zapasu, false = przepadaja.
@export var pick: StringName = PICK_RANDOM
@export var return_crystals: bool = true
## take_crystals: ile krysztalow i od ilu posiadanych oferta wychodzi.
@export var crystals: int = 0  # ROBOCZE
@export var crystals_min: int = 1  # ROBOCZE
## take_currency: blood | souls | scrap; pct (czesc stanu) albo amount (stala kwota); have_min = od ilu wychodzi.
@export var currency: StringName = &""
@export_range(0.0, 1.0) var pct: float = 0.0  # ROBOCZE
@export var amount: int = 0  # ROBOCZE
@export var have_min: int = 1  # ROBOCZE
@export_multiline var note: String = ""


## Grupa, z ktorej w jednej ofercie jest najwyzej jedna pozycja.
func group() -> StringName:
	return currency if kind == TAKE_CURRENCY else kind


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id == &"":
		out.append("brak id")
	if not KINDS.has(kind):
		out.append("kind '%s' spoza %s" % [kind, KINDS])
	if name_key == "" or desc_key == "":
		out.append("brak name_key/desc_key")
	if weight <= 0.0 or solo_weight_mult < 0.0:
		out.append("weight musi byc > 0, solo_weight_mult >= 0")
	if kind == TAKE_MACHINE and not PICKS.has(pick):
		out.append("pick '%s' spoza %s" % [pick, PICKS])
	if kind == TAKE_CRYSTALS and (crystals < 1 or crystals_min < 1):
		out.append("take_crystals: crystals i crystals_min >= 1")
	if kind == TAKE_CURRENCY:
		if not CURRENCIES.has(currency):
			out.append("currency '%s' spoza %s" % [currency, CURRENCIES])
		if (pct > 0.0) == (amount > 0):
			out.append("take_currency: dokladnie jedno z pct i amount > 0")
		if have_min < 1:
			out.append("have_min >= 1")
	return out
