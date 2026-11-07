# M8: Koperty (5) i Karty Losu (48 z katalogu mechaniki/10 + Lak – D109) jako fixture testow – niezalezne od
# zawartosci data/ (Projektant). install() podmienia kategorie envelopes/fate_cards w DB; DB.reset_overrides()
# (after_each) wczytuje z powrotem data/.
extends RefCounted

const ENV_DIR := "res://tests/fixtures/envelopes"
const CARDS_DIR := "res://tests/fixtures/fate_cards"


static func install() -> void:
	DB.scan(ENV_DIR, &"envelopes")
	DB.scan(CARDS_DIR, &"fate_cards")


## Wpis karty jak w sesji (do HandSystem.add / testow).
static func entry(card: StringName, uid: int = 900) -> Dictionary:
	var d := DB.get_def(&"fate_cards", card) as FateCardDef
	return {"uid": uid, "card": card, "rarity": d.rarity, "bad": d.is_bad, "revealed": true, "chosen": false,
		"burnt": false, "clause": "", "seals": 0, "rolled": d.rarity}
