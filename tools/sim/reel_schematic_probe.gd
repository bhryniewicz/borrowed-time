# Sonda schematow z automatu (Analityk): N zyc × 100 obrotow na prawdziwym Run.reels (spin_normal / spin_bonus,
# schematy przez SchematicSystem.grant z prereq), bez uplywu czasu i bez Maszyn; piasek dosypywany przed obrotem, Ocaleni
# z linii pomijani. Liczy schematy tier II / III po 20 / 40 / 100 platnych obrotach oraz zwrot (pkt) po 20 / 40 / 100.
# godot --headless --path . -s tools/sim/reel_schematic_probe.gd -- --seed=1 --lives=1000 [--override=sciezka=wartosc]
# Wynik: ostatnia linia stdout = JSON {rows: [[na 20], [na 40], [na 100]]}, wiersz = [tier2, tier3, bonusy, koszt_s, pkt, piasek_s].
extends SceneTree

const WORKER := "res://tools/sim/reel_schematic_probe_run.gd"


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	await process_frame
	var worker: RefCounted = (load(WORKER) as GDScript).new()
	quit(int(worker.call(&"run", OS.get_cmdline_user_args())))
