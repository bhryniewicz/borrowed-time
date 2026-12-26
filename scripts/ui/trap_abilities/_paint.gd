# Rysunek kodem na czas `life`: co klatkę woła `fn.call(ci: Control, u: float)`, u = 0…1. Tworzy go ctx.paint().
# „Ogranicz ruch”: stoi na `still_u`.
extends Control

const STILL_S := 0.5

var fn: Callable
var life := 0.5
var delay := 0.0
var still := false
var still_u := 0.5

var _t := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	if _t >= delay + (STILL_S if still else life):
		queue_free()
	queue_redraw()


func _draw() -> void:
	if fn.is_valid() and _t >= delay:
		fn.call(self, still_u if still else clampf((_t - delay) / maxf(life, 0.01), 0.0, 1.0))
