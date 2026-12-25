# Runner headless z botami petli pietra – argumenty jak scripts/sim/headless_runner.gd:
# godot --headless --path . -s tools/sim/bots_runner.gd -- --sim --seed=1 --bot=budowniczy \
#   --override=phase.enabled=true --max-ticks=80000 --log-events=out.jsonl
extends SceneTree

const SESSION_PATH := "res://tools/sim/bots_session.gd"


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	await process_frame
	var script := load(SESSION_PATH) as GDScript
	if script == null or not script.can_instantiate():
		printerr("bots_runner: nie moge wczytac %s" % SESSION_PATH)
		quit(1)
		return
	quit((script.new() as RefCounted).call(&"run", OS.get_cmdline_user_args()))
