# Statystyka samego generatora tras (bez grania): godot --headless --path . -s tools/sim/trasy_gen.gd -- 5000 out.json
extends SceneTree


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var rng: Node = root.get_node("Rng")
	var gen: GDScript = load("res://scripts/systems/floor_gen.gd")
	var out: Array = []
	for seed_i in int(args[0]):
		rng.call(&"set_seed", seed_i)
		var run: Array = gen.make_run(3)
		out.append(run.map(func(plan: Array) -> Array:
			return plan.map(func(e: Dictionary) -> Dictionary:
				return {"k": e["kind"], "c": int(e["count"]), "t": e["template"], "s": e["stops"],
					"a": float(e.get("attack", 0.0))})))
	var f := FileAccess.open(args[1], FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	quit(0)
