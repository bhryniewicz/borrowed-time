# Sonda automatu 3×3 (Analityk): N zwyklych spinow na prawdziwej logice ReelSystem / ReelWild bez zycia i UI.
# Siatka losowana jak w ReelSystem.spin_normal (Rng.pick_weighted, strumien &"reels", wagi z DB.balance), wygrane
# ReelSystem.wins_for / total_of / tier_of / bonus_triggered_by, bonus ReelSystem.bonus_prizes_for (strumien
# &"reels_bonus"). Bez mocy klasy (efekt postaci), bez wyplat do Run (zycia nie ma) – tylko liczenie.
# godot --headless --path . -s tools/sim/reel_wild_probe.gd -- --seed=1 --spins=100000 \
#   --override=reels.symbols.wild.weight=0.8 [--override=...]
# Wynik: ostatnia linia stdout = JSON z agregatami (Analityk liczy reszte w Pythonie). Niczego nie zapisuje.
extends SceneTree

const WORKER := "res://tools/sim/reel_wild_probe_run.gd"


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	await process_frame
	var worker: RefCounted = (load(WORKER) as GDScript).new()
	quit(int(worker.call(&"run", OS.get_cmdline_user_args())))
