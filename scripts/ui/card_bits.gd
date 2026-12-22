# Klocki UI: ikona w stałym rozmiarze ekranu i tłumaczenie z rezerwą (dawniej także karty i Koperty – usunięte
# 22.12.2026).
class_name CardBits
extends RefCounted

const CHIP := Vector2(32, 32)  # żeton EffectChip – stary 16×16 ×2 / v3 64×64 (z 128, Lanczos)


static func sprite(id: StringName, screen: Vector2) -> TextureRect:
	return UiAssets.boxed(id, screen, false)


## Tłumaczenie z rezerwą: brak klucza → `fallback` (nie pokazujemy surowego klucza).
static func tr_or(key: String, fallback: String, args: Dictionary = {}) -> String:
	if key == "":
		return fallback
	var t := TranslationServer.translate(key)
	if t == key:
		return fallback
	return t.format(args) if not args.is_empty() else t
