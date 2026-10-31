# Staly krok czasu w grze z ekranem (wym. 2): akumuluje delta, wola Run.tick() co TICK, max MAX_TICKS_PER_FRAME
# na klatke (ochrona przed spirala smierci). Headless nie uzywa tego wezla – GameAPI.advance(n).
class_name GameLoop
extends Node

## Limit krokow na klatke (stala techniczna).
const MAX_TICKS_PER_FRAME := 10

var acc: float = 0.0


func _process(delta: float) -> void:
	if not Run.is_alive:
		acc = 0.0
		return
	var tick := DB.balance.tick_seconds
	if tick <= 0.0:
		return
	acc += delta
	var steps := 0
	while acc >= tick and Run.is_alive:
		Run.tick()
		acc -= tick
		steps += 1
		if steps >= MAX_TICKS_PER_FRAME:
			acc = 0.0
			break
