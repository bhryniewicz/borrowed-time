# Maszyny v5 (pixel art, decyzja autora 19.11.2026; przełącznik tools/art/machines_v5.py): wpis manifestu z
# `"style": "v5"` nie ma taśm pracy w nowym stylu, więc praca to efekt z kodu – wstrząs ±2 px i błysk modulate
# 0 → 35% → 0 w kolorze rodziny. Jedyne miejsce stałych wizualnych tego efektu (UI, nie balans).
# Kolor: `alarm` – Wyrok (krew); `grace` – Pokuta (Dusze); Próba (los 50/50) – `alarm` (wynik może być śmiercią,
# zagrożenie; zieleń zostaje tylko dla łaski). „Ogranicz ruch” – bez wstrząsu, sam błysk.
class_name MachineFx
extends RefCounted

const SHAKE_S := 0.15  # czas wstrząsu
const SHAKE_PX := 2  # amplituda ±px (całe piksele)
const SHAKE_STEP_S := 0.03  # podmiana pozycji co tyle (ruch skokowy, bez interpolacji)
const FLASH_S := 0.3  # błysk: 0 → szczyt → 0
const FLASH_PEAK := 0.35  # szczyt mieszania koloru z grafiką
const IDLE_BLINK_S := 0.5  # puls bezczynności v5: obrys miga co tyle (zamiast taśmy idle_pulse v3)


static func is_v5(art_id: StringName) -> bool:
	return UiAssets.is_v5(art_id)


static func flash_color(family: String) -> Color:
	return Pal.GRACE if family == "penance" else Pal.ALARM


## Przesunięcie wstrząsu dla czasu `t` od startu (0 po końcu albo przy „Ogranicz ruch”).
static func shake_offset(t: float) -> Vector2:
	if Settings.reduce_motion or t >= SHAKE_S or t < 0.0:
		return Vector2.ZERO
	var step := int(t / SHAKE_STEP_S)
	return Vector2(SHAKE_PX if step % 2 == 0 else -SHAKE_PX, 0)


## Siła błysku (0..FLASH_PEAK) dla czasu `t` od startu – trójkąt.
static func flash_amount(t: float) -> float:
	if t < 0.0 or t >= FLASH_S:
		return 0.0
	var h := FLASH_S * 0.5
	return FLASH_PEAK * (t / h if t < h else (FLASH_S - t) / h)
