# ScarPop – „+n” Blizny przy źródle w trakcie życia (M3 §2, B4: bez licznika w HUD). Ikona taśmy Animatora
# `scar_tree_scar_pop` ×3 (skok 3 px, zanik podmianą na mniejszą ikonę) + liczba `bone`; znika po
# max(długość taśmy, `ui.loot_pop_s`). „Ogranicz ruch” – klatka 0 (UiAnim). Tworzy go Piwnica na `scar_found`.
class_name ScarPop
extends Control

const SCALE := 3
const POP_BOX := Vector2(44, 40)

var amount := 1
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := UiBits.hbox(6)
	var ic := UiAssets.sprite(&"icon_scar", SCALE)
	var a := UiAnim.new(ic)
	if a.play(&"scar_tree_scar_pop"):
		var ts := ic.texture.get_size()
		if UiAssets.is_art(&"scar_tree_scar_pop"):  # v3 (A2): klatka 99×89 → rozmiar ekranowy, filtr liniowy
			ic.size = (ts * minf(POP_BOX.x / ts.x, POP_BOX.y / ts.y)).round()
			ic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		else:
			ic.size = ts * SCALE
		ic.custom_minimum_size = ic.size
	row.add_child(ic)
	row.add_child(a)
	row.add_child(UiBits.label("+%d" % amount, &"LabelTitle", Pal.BONE))
	add_child(row)
	_t = maxf(float(DB.balance.get_value("ui.loot_pop_s", 1.0)), 1.0)


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		queue_free()
