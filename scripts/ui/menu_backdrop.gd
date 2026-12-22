# MenuBackdrop – tło ekranu startowego (Z16, D211). Od 21.11.2026 (ROBOCZE, próba autora): pętla „cmentarz”
# (`menu_graveyard_loop`, 48 klatek z art/menu/cmentarz-petla.gif) w skali „cover” na cały ekran (aspect expand),
# filtr z manifestu. Poprzednia wersja (rozmyta Piwnica + klepsydry + shader `menu_backdrop`) – w historii git.
# `kick()` – wstrząs kadru przy nabiciu znaku (MenuTitle); w spoczynku kadr bez zmian.
# Od 22.12.2026 nieruchoma grafika autora `menu_office` (biuro firmy); pętla i shader `menu_green_dim` odłożone.
# „Ogranicz ruch”: UiAnim stoi na klatce 0.
# Nic nie liczy, nie czyta stanu gry.
class_name MenuBackdrop
extends Control

const LOOP := &"menu_graveyard_loop"
## Tło od autora (22.12.2026): nieruchome biuro firmy; pętla cmentarza zostaje w zasobach.
const STILL := &"menu_office"

var _art: TextureRect
var _off := Vector2.ZERO
var _zoom := 1.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	var base := ColorRect.new()
	base.color = Pal.VOID
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)
	_art = TextureRect.new()
	_art.name = "Graveyard"
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.texture = UiAssets.texture(STILL)
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	UiAssets.apply_filter(_art, STILL)
	add_child(_art)
	resized.connect(_layout)
	_layout()


## Kadr przy uderzeniu: przesunięcie (px) i przybliżenie (1 = spoczynek; w ruchu tyle, by brzeg nie wyjechał).
func kick(off: Vector2, zoom: float) -> void:
	_off = off
	_zoom = maxf(zoom, 1.0 + 2.0 * maxf(absf(off.x) / maxf(size.x, 1.0), absf(off.y) / maxf(size.y, 1.0)))
	_layout()


## „Cover”: jedna skala, kadr wyśrodkowany, nadmiar przycięty (clip_contents).
func _layout() -> void:
	if _art == null:
		return
	var fs := Vector2(_art.texture.get_size())
	var k := maxf(size.x / fs.x, size.y / fs.y) * _zoom
	_art.custom_minimum_size = Vector2.ZERO
	_art.size = (fs * k).round()
	_art.position = ((size - _art.size) * 0.5 + _off).round()
