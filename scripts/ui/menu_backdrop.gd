# MenuBackdrop – tło ekranu startowego (21.12.2026, ROBOCZE): siedziba Undevil Inc. nad lejem piekła w konwencji
# ilustracji postaci (`menu_hq`, gen_menu_bg.py), skala „cover” na cały ekran (aspect expand). Ruch: migotanie okien
# i ogników (`menu_hq_fire`, blend ADD) oraz dwie warstwy mgły (`menu_fog`, kafel przewijany w poziomie).
# `kick()` – przesunięcie i przybliżenie kadru przy uderzeniu logo (zapas OVERSCAN, brzeg nie wyjeżdża).
# Poprzednia pętla „cmentarz” (`menu_graveyard_loop`) – w historii git. „Ogranicz ruch”: wszystko stoi.
# Nic nie liczy, nie czyta stanu gry.
class_name MenuBackdrop
extends Control

const ART := &"menu_hq"
const FIRE := &"menu_hq_fire"
const FOG := &"menu_fog"
const OVERSCAN := 1.024
const FIRE_BASE := 0.86
## Warstwy mgły: [y (część wysokości), wysokość (część), prędkość px/s, krycie].
const FOGS: Array = [[0.62, 0.46, 16.0, 0.20], [0.30, 0.44, -9.0, 0.12]]

var _stage: Control
var _art: TextureRect
var _fire: TextureRect
var _fogs: Array[TextureRect] = []
var _t := 0.0
var _off := Vector2.ZERO
var _zoom := 1.0
var _flare := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	var base := ColorRect.new()
	base.color = Pal.VOID_DEEP
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	_art = _layer(ART)
	for f: Array in FOGS:
		var r := _layer(FOG)
		r.stretch_mode = TextureRect.STRETCH_TILE
		r.modulate = Color(Pal.FLESH.lerp(Pal.ASH_LIGHT, 0.6), float(f[3]))
		_fogs.append(r)
	_fire = _layer(FIRE)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_fire.material = add
	resized.connect(_layout)
	_layout()


func _layer(id: StringName) -> TextureRect:
	var r := TextureRect.new()
	r.name = String(id).to_pascal_case()
	r.texture = UiAssets.texture(id)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiAssets.apply_filter(r, id)
	_stage.add_child(r)
	return r


## Kadr przy uderzeniu: przesunięcie (px), przybliżenie (1 = spoczynek), rozbłysk ogników 0..1.
func kick(off: Vector2, zoom: float, flare: float) -> void:
	_off = off
	_zoom = zoom
	_flare = flare
	_place()


func _process(delta: float) -> void:
	if not Settings.reduce_motion:
		_t += delta
		_place()


## „Cover”: jedna skala, kadr wyśrodkowany, nadmiar przycięty (clip_contents).
func _layout() -> void:
	if _art == null:
		return
	var fs := Vector2(UiAssets.frame_size(ART))
	var k := maxf(size.x / fs.x, size.y / fs.y) * OVERSCAN
	_stage.size = fs * k
	_stage.pivot_offset = _stage.size * 0.5
	_art.size = _stage.size
	_fire.size = _stage.size
	_place()


func _place() -> void:
	if _stage == null:
		return
	_stage.position = (size - _stage.size) * 0.5 + _off
	_stage.scale = Vector2.ONE * _zoom
	var fl := sin(_t * 2.3) * 0.05 + sin(_t * 7.1 + 1.0) * 0.035 + sin(_t * 13.7) * 0.02
	_fire.modulate = Color(1, 1, 1, minf(1.0, FIRE_BASE + fl + _flare * 0.3))
	var tile := float(UiAssets.frame_size(FOG).x)
	for i in _fogs.size():
		var f: Array = FOGS[i]
		var r := _fogs[i]
		r.size = Vector2(_stage.size.x + tile * 2.0, float(UiAssets.frame_size(FOG).y))
		r.position = Vector2(fposmod(_t * float(f[2]), tile) - tile, _stage.size.y * float(f[0]))
