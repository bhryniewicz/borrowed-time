# ScarPop – „+n” Udziałów (waluta Akt) przy źródle w trakcie życia (M3 §2, B4: bez licznika w HUD): ikona
# `icon_shares` i liczba `bone` podskakują skokami co całe piksele, znikają po max(1 s, `ui.loot_pop_s`).
# „Ogranicz ruch” – bez podskoku. Tworzy go Piwnica na `scar_found`.
class_name ScarPop
extends Control

const ICON := Vector2(33, 33)
const JUMP: Array[int] = [0, -6, -12, -9, -6]  # px w kolejnych krokach
const STEP_S := 0.07

var amount := 1
var _t := 0.0
var _left := 0.0
var _row: HBoxContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row = UiBits.hbox(6)
	_row.add_child(UiAssets.boxed(&"icon_shares", ICON))
	_row.add_child(UiBits.label("+%d" % amount, &"LabelTitle", Pal.BONE))
	add_child(_row)
	_left = maxf(float(DB.balance.get_value("ui.loot_pop_s", 1.0)), 1.0)


func _process(delta: float) -> void:
	_t += delta
	if _t >= _left:
		queue_free()
	elif not Settings.reduce_motion:
		_row.position.y = JUMP[mini(int(_t / STEP_S), JUMP.size() - 1)]
