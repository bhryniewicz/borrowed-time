# Nakladka debug (CanvasLayer/Debug): tick, seed, fps. Tylko build debug. Tylko czyta stan.
extends Label


func _ready() -> void:
	visible = OS.is_debug_build()
	set_process(visible)


func _process(_delta: float) -> void:
	text = "tick: %d · seed: %d · fps: %d" % [Run.tick_count, Run.run_seed, Engine.get_frames_per_second()]
