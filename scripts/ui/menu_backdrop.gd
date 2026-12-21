# MenuBackdrop – tło ekranu startowego (Z16, D211). Od 21.11.2026 (ROBOCZE, próba autora): pętla „cmentarz”
# (`menu_graveyard_loop`, 48 klatek z art/menu/cmentarz-petla.gif) w skali „cover” na cały ekran (aspect expand),
# filtr z manifestu. Poprzednia wersja (rozmyta Piwnica + klepsydry + shader `menu_backdrop`) – w historii git.
# `kick()` – wstrząs kadru przy nabiciu znaku (MenuTitle); w spoczynku kadr bez zmian.
# „Ogranicz ruch”: UiAnim stoi na klatce 0.
# Nic nie liczy, nie czyta stanu gry.
class_name MenuBackdrop
extends Control

const LOOP := &"menu_graveyard_loop"

var _art: TextureRect
var _anim: UiAnim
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
	add_child(_art)
	_anim = UiAnim.new(_art)
	add_child(_anim)
	UiAssets.show_in(_art, _anim, LOOP, Vector2(UiAssets.frame_size(LOOP)))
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
	var fs := Vector2(UiAssets.frame_size(LOOP))
	var k := maxf(size.x / fs.x, size.y / fs.y) * _zoom
	_art.custom_minimum_size = Vector2.ZERO
	_art.size = (fs * k).round()
	_art.position = ((size - _art.size) * 0.5 + _off).round()
