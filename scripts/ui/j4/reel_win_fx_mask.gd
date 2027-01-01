# ReelWinFxMask – jedna część-maska „wygranych v2” odsłaniana kanałem R (pęknięcia `fx_crack_*`, rozbryzg tuszu
# stempla bonusu;
# kontrakt art/anim_v3/reels_bonus_src/wygrane_v2/README.md): tekstura po id z data/assets.json, barwa = token Pal
# (`tint`), `progress` 0..1 (R ≤ progress widoczne), mieszanie mix albo add (żar w szczelinie).
class_name ReelWinFxMask
extends Node2D

const SHADER := "res://shaders/reel_winfx_mask.gdshader"
const SHADER_ADD := "res://shaders/reel_winfx_mask_add.gdshader"

var tint := Pal.INK
var alpha := 1.0
var _tex: Texture2D
var _anchor := Vector2.ZERO
var _mat: ShaderMaterial


## Część `id` (null – brak pliku: właściciel rysuje zapas).
static func make(id: StringName, add := false) -> ReelWinFxMask:
	if not UiAssets.has_file(id):
		return null
	var m := ReelWinFxMask.new()
	m._tex = UiAssets.texture(id)
	var a: Array = UiAssets.entry(id).get("anchor", [])
	m._anchor = Vector2(float(a[0]), float(a[1])) if a.size() == 2 else m._tex.get_size() * 0.5
	m._mat = ReelWinFxKit.material(SHADER_ADD if add else SHADER, {})
	m._mat.set_shader_parameter(&"use_r", 1.0)
	m.material = m._mat
	m.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return m


func set_progress(p: float) -> void:
	_mat.set_shader_parameter(&"progress", p)


func _process(_delta: float) -> void:
	modulate = Color(tint, alpha)
	visible = alpha > 0.001


func _draw() -> void:
	draw_texture(_tex, -_anchor)
