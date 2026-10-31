# Bazowy efekt Karty Losu (M4). Podklasy w tym folderze; katalog: docs/mechaniki/EFEKTY.md.
# Efekty nie trzymaja stanu (zasob .tres jest wspoldzielony) – zmieniaja stan gry przez autoloady.
class_name CardEffect
extends Resource

## Powod blokady, gdy can_apply() = false i podklasa nie poda wlasnego.
const BLOCK_CANNOT_APPLY := &"cannot_apply"


## Wykonuje efekt. run = autoload Run (zgodnosc z PLAN §1), source = zrodlo (&"card:<id>").
## true = efekt zadzialal (karta z reki zostaje zuzyta); false = nic sie nie stalo.
func apply(_run: Node, _source: StringName) -> bool:
	push_error("CardEffect.apply: brak implementacji w %s" % resource_path)
	return false


## Czy efekt da sie teraz wykonac (np. kolejka niepelna). Domyslnie: zycie trwa.
func can_apply() -> bool:
	return not Hourglass.is_life_over()


## Powod blokady do tr("CARD_BLOCK_" + reason.to_upper()); &"" = mozna.
func block_reason() -> StringName:
	return &"" if can_apply() else BLOCK_CANNOT_APPLY


## Czy efekt nic by nie dal (schemat / klucz juz posiadany) – taka karta wypada z puli Koperty.
func is_redundant() -> bool:
	return false


## Zmiana piasku w s, jaka da efekt (EnvelopeSystem.expected_sand – wartosc oczekiwana Czarnej Koperty). Domyslnie 0.
func sand_value() -> float:
	return 0.0


func _validate() -> PackedStringArray:
	return PackedStringArray()
