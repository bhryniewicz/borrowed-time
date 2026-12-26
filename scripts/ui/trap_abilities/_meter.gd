# Wskaźnik gotowości umiejętności przy pułapce (25.12.2026; dziecko MachineView, dane `ability` ze snapshotu): wąski
# pasek tuż pod paskiem życia. Tylko w walce i tylko, gdy pułapka ma umiejętność i działa.
# Wypełnienie w barwie rodziny: ładowanie (ciemna), gotowa i szukająca celu (jasna), trwająca – ile zostało (jasna,
# schodzi). Umiejętność liczona w sztukach (uderzenia, zabójstwa, przybycia) ma podziałkę, o ile kratki się mieszczą.
# Czekająca na zdarzenie (tłum, mało życia): pełny pasek bez blasku, po użyciu wypełnia się przez czas przerwy.
extends Control

const HUB := preload("res://scripts/ui/trap_abilities/_hub.gd")
const BAR := Vector2(102, 12)
const U := 3.0
const MAX_NOTCH := 10

var _a: Dictionary = {}
var _tint: Array = [Pal.STEEL, Pal.STEEL_DARK]
var _part := 0.0
var _lit := false
var _t := 0.0


func _init() -> void:
	name = "AbilityMeter"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = BAR
	visible = false


## `under` – pasek życia w układzie MachineView.
func sync(m: Dictionary, under: Rect2) -> void:
	_a = m.get("ability", {})
	visible = not _a.is_empty() and not bool(m.get("broken", false)) and Run.phase != null and Run.phase.is_fighting()
	if not visible:
		return
	_tint = HUB.FAMILY_COLOR.get(StringName(str(m.get("family", ""))), _tint)
	position = Vector2(under.position.x, under.end.y - U)
	_lit = bool(_a["ready"]) or bool(_a["active"])
	if bool(_a["active"]):
		_part = float(_a["active_left_s"]) / maxf(float(_a["duration_s"]), 0.01)
	elif _lit or float(_a["ready_in_s"]) == -1.0 and int(_a["need"]) < 0:
		_part = 1.0
	elif str(_a["trigger"]) == "timer" or float(_a["ready_in_s"]) < 0.0:
		_part = float(_a["charge"])
	else:  # przerwa po użyciu
		var wait := float((DB.trap_ability(StringName(str(m["def"]))).get("trigger", {}) as Dictionary)
			.get("cooldown_s", 0.0))
		_part = 1.0 - float(_a["ready_in_s"]) / wait if wait > 0.0 else 0.0
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, BAR), Pal.VOID)
	var box := Rect2(Vector2.ZERO, BAR).grow(-U)
	draw_rect(box, Pal.VOID_2)
	var w := snappedf(box.size.x * clampf(_part, 0.0, 1.0), U)
	var blink := _lit and not bool(_a["active"]) and not Settings.reduce_motion and int(_t * 6.0) % 2 == 0
	draw_rect(Rect2(box.position, Vector2(w, box.size.y)), Pal.BONE if blink else _tint[0 if _lit else 1])
	var need := int(_a.get("need", -1))
	if need > 1 and need <= MAX_NOTCH and not bool(_a["active"]):
		for i in range(1, need):
			draw_rect(Rect2(box.position + Vector2(snappedf(box.size.x * i / need, U), 0), Vector2(U, box.size.y)), Pal.VOID)
