extends SceneTree
func _initialize() -> void:
	_main.call_deferred()
func _main() -> void:
	await process_frame
	var script := load("res://probe/probe_session.gd") as GDScript
	var session: RefCounted = script.new()
	var code: int = session.call(&"run", OS.get_cmdline_user_args())
	quit(code)
