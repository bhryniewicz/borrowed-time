# Runner dla trasy_session.gd – argumenty jak scripts/sim/headless_runner.gd.
extends SceneTree

const SESSION_PATH := "res://tools/sim/trasy_session.gd"


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	await process_frame
	var script := load(SESSION_PATH) as GDScript
	if script == null or not script.can_instantiate():
		printerr("trasy_runner: nie moge wczytac %s" % SESSION_PATH)
		quit(1)
		return
	quit((script.new() as RefCounted).call(&"run", OS.get_cmdline_user_args()))
