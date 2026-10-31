# Karta Losu (M4). Specyfikacja: docs/mechaniki/envelopes.md. Efekty: docs/mechaniki/EFEKTY.md.
class_name FateCardDef
extends Resource

enum Type { TIME, PARTS, SCHEMATIC, VICTIM, CURSE, PACT, KEY }
## INSTANT = dziala przy odkryciu; HAND = na reke (use_card); PERMANENT = zapis w Meta przy odkryciu.
enum Timing { INSTANT, HAND, PERMANENT }

const RARITY_MAX := 7
const ENVELOPES_DIR := "res://data/envelopes"

@export var id: StringName
@export var name_key: String                        # CARD_<ID> w strings.csv
@export var desc_key: String                        # CARD_<ID>_DESC w strings.csv
@export var type: Type = Type.TIME
@export_range(1, 7) var rarity: int = 1             # 1 pospolita … 7 demoniczna (holo), P-005, ROBOCZE
@export var timing: Timing = Timing.INSTANT
@export var effect: CardEffect
@export var icon: Texture2D
## Q-051: wylacznosc karty. Puste = kazda Koperta, ktorej allowed_types dopuszcza typ; niepuste = tylko
## wymienione Koperty (id z data/envelopes/), nadal z warunkiem allowed_types (EnvelopeDef.allows).
@export var envelopes: Array[StringName] = []


## Czy karta moze trafic do Koperty o danym id (tylko warunek wylacznosci; typ sprawdza EnvelopeDef.allows).
func fits_envelope(envelope_id: StringName) -> bool:
	return envelopes.is_empty() or envelopes.has(envelope_id)


## Domyslny timing typu (KONCEPT §8).
static func default_timing(card_type: Type) -> Timing:
	match card_type:
		Type.SCHEMATIC, Type.KEY:
			return Timing.PERMANENT
		Type.VICTIM, Type.PACT:
			return Timing.HAND
	return Timing.INSTANT


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id == &"":
		out.append("brak id")
	if rarity < 1 or rarity > RARITY_MAX:
		out.append("rarity %d poza 1..%d" % [rarity, RARITY_MAX])
	if effect == null:
		out.append("brak effect")
	else:
		for p in effect._validate():
			out.append(p)
	_check_envelopes(out)
	if timing != default_timing(type):
		out.append("UWAGA: timing %s nietypowy dla typu %s" % [Timing.keys()[timing], Type.keys()[type]])
	return out


# Q-051: ostrzega o id Koperty spoza data/envelopes/ i o dublach (karta nie trafi do nieistniejacej Koperty).
func _check_envelopes(out: PackedStringArray) -> void:
	if envelopes.is_empty():
		return
	var known: Array[StringName] = []
	var dir := DirAccess.open(ENVELOPES_DIR)
	if dir != null:
		for file in dir.get_files():
			var name := file.trim_suffix(".remap")
			if not name.ends_with(".tres"):
				continue
			var env := ResourceLoader.load(ENVELOPES_DIR.path_join(name))
			if env != null and "id" in env:
				known.append(StringName(env.get("id")))
	var seen: Array[StringName] = []
	for e in envelopes:
		if e == &"":
			out.append("envelopes: puste id Koperty")
			continue
		if seen.has(e):
			out.append("UWAGA: envelopes: zdublowane '%s'" % e)
		seen.append(e)
		if not known.has(e):
			out.append("UWAGA: envelopes: Koperta '%s' nie istnieje w data/envelopes/ – karta tam nie trafi" % e)
