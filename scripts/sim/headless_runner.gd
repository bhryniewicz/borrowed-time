# Headless zycie dla symulacji (F12). Nie laduje main.tscn; autoloady sa gotowe po pierwszej klatce.
# godot --headless --path . -s scripts/sim/headless_runner.gd -- --sim --seed=42 --lives=3 --bot=random \
#   --log-events=out.jsonl --override=time.tick_seconds=0.1 --overrides=f.json --meta=profile.json \
#   --override-def=machines/<id>.<pole>=v --character=condemned --circle=1 \
#   --difficulty=overtime (zamkniety poziom: + --allow-locked) [--bot-seed=N] [--max-ticks=96000]
#   [--verbose] [--allow-debug] [--allow-locked]
# Wynik: ostatnia linia stdout = JSON (ok, seed, bot, lives[summary], meta, overrides).
# Kody: 0 OK, 1 blad skryptu, 2 zle argumenty, 3 blad pliku. Opis: docs/mechaniki/symulacja.md.
extends SceneTree

const SESSION_PATH := "res://scripts/sim/sim_session.gd"
const EXIT_SCRIPT := 1


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	await process_frame
	var script := load(SESSION_PATH) as GDScript
	if script == null or not script.can_instantiate():
		printerr("headless_runner: nie moge wczytac %s" % SESSION_PATH)
		quit(EXIT_SCRIPT)
		return
	var session: RefCounted = script.new()
	var code: int = session.call(&"run", OS.get_cmdline_user_args())
	quit(code)
