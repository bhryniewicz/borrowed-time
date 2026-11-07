# Karta Losu (data/fate_cards/<id>.tres; zawartosc – Projektant perkow, klasa – Mechanik). E3, D107, D109.
# Efekty w formacie katalogu: [{"type": "<id z data/effects_catalog.json>", …}] – liczba albo sciezka balance.json
# (cards.*) w polach liczbowych (EffectSystem.resolve_numbers). Kiedy dziala (timing): instant – przy TAKE;
# hand – na Reke, dziala przy zagraniu (tylko summon/pact – D8i); life – Laska do konca zycia (tylko blessing).
# Pula: karta trafia do Koperty, gdy pool_tags zawiera id Koperty; losowanie kubelkami (Koperta, rzadkosc, dobra/zla).
# Specyfikacja: docs/mechaniki/10_koperty_i_karty.md §2.8–2.10, §5.
class_name FateCardDef
extends Resource

const KINDS: Array[StringName] = [&"time", &"parts", &"crystal", &"currency", &"boon", &"blessing", &"summon",
	&"pact", &"key", &"years", &"curse"]
const TIMINGS: Array[StringName] = [&"instant", &"hand", &"life"]
const ENVELOPES: Array[StringName] = [&"grey", &"red", &"ash", &"black", &"fine_print"]
## Rodzaje kart na Reke (D8i) i Laski (life).
const HAND_KINDS: Array[StringName] = [&"summon", &"pact"]
const RARITY_MIN := 1
const RARITY_MAX := 7

@export var id: StringName = &""
@export var name_key: String = ""
@export var desc_key: String = ""
## Liczby w opisie (TextFmt): {nazwa: [zrodlo, format]}, np. {"s": ["@effects.0.value", "mmss"]}.
@export var desc_args: Dictionary = {}
@export var kind: StringName = &"time"
## 1–7 (widoczna dopiero po odslonieciu – E2).
@export_range(1, 7) var rarity: int = 1
@export var timing: StringName = &"instant"
## Zla karta (przeklenstwo): ramka alarm, liczy sie do bad_chance/max_bad, tarcza Lak (D109) ja zatrzymuje.
@export var is_bad: bool = false
## Koperty, w ktorych moze wypasc: grey / red / ash / black / fine_print.
@export var pool_tags: Array[StringName] = []
@export var effects: Array[Dictionary] = []
## Popielata: karta moze dostac klauzule (podwojny efekt + kara – envelopes.clause_mult).
@export var clause_ok: bool = false
## Limit w zyciu (0 = bez limitu; Laski – envelopes.blessing_max_per_life, gdy 0 i timing life – D8b).
@export var max_per_life: int = 0
## Stat z wlasnym limitem (Cichy Piasek: quiet_sand_pct) – karta nie wypada, gdy stat jest na max.
@export var cap_stat: StringName = &""
## Gdy zaden efekt nie zadzialal (brak celu): zamiast tego karta o tym id (Zgaszona Swieca → Sypki Piasek,
## Rozbiorka → Glod Demona). "" = nic.
@export var fallback_card: StringName = &""
## Zeton EffectChip (karty na czas/ladunki/Laski): ikona w data/assets.json (chip_<nazwa>); "" = chip_<id>.
@export var chip_icon: StringName = &""
## Ilustracja (klatka atlasu kart) – data/assets.json (Grafik).
@export var art_id: StringName = &""
@export_multiline var note: String = ""


func is_hand() -> bool:
	return timing == &"hand"


func is_life() -> bool:
	return timing == &"life"


## Limit sztuk w zyciu (0 = bez limitu).
func life_limit() -> int:
	if max_per_life > 0:
		return max_per_life
	return int(DB.balance.get_value("envelopes.blessing_max_per_life", 0)) if is_life() else 0


## Dla UI (Reka): cel zagrania – chute (Ofiary) / demon (Pakty).
func target() -> StringName:
	return &"chute" if kind == &"summon" else (&"demon" if kind == &"pact" else &"")


func to_json() -> Dictionary:
	return {"card": String(id), "name_key": name_key, "desc_key": desc_key, "desc_args": TextFmt.args(desc_args, self),
		"kind": String(kind), "rarity": rarity, "timing": String(timing), "is_bad": is_bad,
		"target": String(target()), "art_id": String(art_id)}


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id == &"":
		out.append("brak id")
	if name_key == "" or desc_key == "":
		out.append("brak name_key/desc_key")
	if not KINDS.has(kind):
		out.append("kind '%s' spoza %s" % [kind, KINDS])
	if not TIMINGS.has(timing):
		out.append("timing '%s' spoza %s" % [timing, TIMINGS])
	if rarity < RARITY_MIN or rarity > RARITY_MAX:
		out.append("rarity %d poza 1–7" % rarity)
	if timing == &"hand" and not HAND_KINDS.has(kind):
		out.append("na Reke tylko Ofiary i Pakty (D8i) – kind %s" % kind)
	if timing == &"life" and kind != &"blessing":
		out.append("timing life tylko dla Lask (kind blessing)")
	if kind == &"blessing" and timing != &"life":
		out.append("Laska (blessing) ma timing life")
	if is_bad != (kind == &"curse"):
		out.append("UWAGA: is_bad %s przy kind %s (zla karta = curse)" % [is_bad, kind])
	if pool_tags.is_empty():
		out.append("pusta pool_tags – karta nigdy nie wypadnie")
	for t in pool_tags:
		if not ENVELOPES.has(t):
			out.append("pool_tags '%s' spoza %s" % [t, ENVELOPES])
	if effects.is_empty():
		out.append("brak efektow")
	for e in effects:
		if not e.has("type"):
			out.append("efekt bez pola type: %s" % e)
	if clause_ok and not pool_tags.has(&"ash"):
		out.append("UWAGA: clause_ok bez Popielatej w pool_tags")
	if max_per_life < 0:
		out.append("max_per_life < 0")
	return out
