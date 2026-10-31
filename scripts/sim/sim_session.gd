# Sesja symulacji: parsuje argumenty, gra N zyc botem, drukuje JSON. Wolana przez headless_runner.gd
# (ladowana po starcie autoloadow – skrypt -s nie widzi nazw autoloadow przy kompilacji).
# Argumenty i format wyniku: docs/mechaniki/symulacja.md.
extends RefCounted

## Domyslny limit zycia w tickach (20 min gry przy 0.05 s). ROBOCZE (M0 §5).
const DEFAULT_MAX_TICKS := 24000  # ROBOCZE
## Co ile sekund gry bot podejmuje decyzje (przy 0.05 s = advance(20)).
const STEP_S := 1.0
const EXIT_OK := 0
const EXIT_BAD_ARGS := 2
const EXIT_FILE := 3

var _opts: Dictionary = {
	"sim": false, "seed": 1, "lives": 1, "bot": "random", "bot_seed": null, "log_events": "",
	"overrides": [], "overrides_file": "", "meta": "", "character": "condemned", "circle": 1,
	"max_ticks": DEFAULT_MAX_TICKS, "verbose": false,
}


func run(args: PackedStringArray) -> int:
	var err := _parse_args(args)
	if err != "":
		printerr("headless_runner: " + err)
		return EXIT_BAD_ARGS
	Save.enabled = false
	GameAPI.sim_mode = true
	GameAPI.max_ticks = int(_opts["max_ticks"])
	# Nadpisania tylko w pamieci (wym. 7): najpierw plik, potem pojedyncze --override.
	if _opts["overrides_file"] != "":
		var parsed: Variant = JSON.parse_string(_read_text(_opts["overrides_file"]))
		if not parsed is Dictionary:
			printerr("headless_runner: --overrides=%s nie jest obiektem JSON" % _opts["overrides_file"])
			return EXIT_FILE
		for path: Variant in parsed:
			DB.balance.override(str(path), parsed[path])
	for pair: Array in _opts["overrides"]:
		DB.balance.override(pair[0], pair[1])
	if _opts["meta"] != "":
		if not Meta.load_from_file(_abs_path(_opts["meta"])):
			return EXIT_FILE
	if _opts["log_events"] != "":
		if not EventBus.enable_log(_abs_path(_opts["log_events"])):
			return EXIT_FILE
		EventBus.verbose = bool(_opts["verbose"])
	var base_seed := int(_opts["seed"])
	var bot_seed := int(_opts["bot_seed"]) if _opts["bot_seed"] != null else base_seed
	var bot := _make_bot(String(_opts["bot"]), bot_seed)
	if bot == null:
		printerr("headless_runner: nieznany bot '%s'" % _opts["bot"])
		EventBus.disable_log()
		return EXIT_BAD_ARGS
	var lives: Array = []
	var ticks_total := 0
	for i in int(_opts["lives"]):
		GameAPI.start_life({"seed": base_seed + i, "character": _opts["character"], "circle": _opts["circle"]})
		var step := DB.balance.s_to_ticks(STEP_S)
		while Run.is_alive:
			GameAPI.advance(maxi(1, step))
			if Run.is_alive:
				bot.step()
		lives.append(GameAPI.last_summary.duplicate())
		ticks_total += int(GameAPI.last_summary.get("ticks", 0))
	EventBus.disable_log()
	var out := {
		"ok": true,
		"seed": base_seed,
		"bot": String(_opts["bot"]),
		"bot_seed": bot_seed,
		"tick_seconds": DB.balance.tick_seconds,
		"overrides": DB.balance.overrides.duplicate(true),
		"max_ticks": int(_opts["max_ticks"]),
		"ticks_total": ticks_total,
		"lives": lives,
		"meta": Meta.to_dict(),
	}
	print(JSON.stringify(out))
	return EXIT_OK


func _parse_args(args: PackedStringArray) -> String:
	for arg in args:
		var key := arg
		var value := ""
		var eq := arg.find("=")
		if eq >= 0:
			key = arg.substr(0, eq)
			value = arg.substr(eq + 1)
		match key:
			"--sim":
				_opts["sim"] = true
			"--verbose":
				_opts["verbose"] = true
			"--seed", "--lives", "--bot-seed", "--circle", "--max-ticks":
				if not value.is_valid_int():
					return "%s wymaga liczby calkowitej (jest '%s')" % [key, value]
				_opts[key.trim_prefix("--").replace("-", "_")] = value.to_int()
			"--bot", "--character", "--meta", "--log-events":
				if value == "":
					return "%s wymaga wartosci" % key
				_opts[key.trim_prefix("--").replace("-", "_")] = value
			"--overrides":
				if value == "":
					return "--overrides wymaga sciezki pliku JSON"
				_opts["overrides_file"] = value
			"--override":
				var inner := value.find("=")
				if inner <= 0:
					return "--override ma postac sciezka=wartosc (jest '%s')" % value
				(_opts["overrides"] as Array).append(
					[value.substr(0, inner), Balance.parse_cli_value(value.substr(inner + 1))]
				)
			_:
				return "nieznany argument '%s'" % arg
	if int(_opts["lives"]) < 1:
		return "--lives musi byc >= 1"
	return ""


func _make_bot(bot_name: String, bot_seed: int) -> BotBase:
	match bot_name:
		"random":
			return BotRandom.new(bot_seed)
		"idle", "none":
			return BotBase.new(bot_seed)
	for candidate in ["res://scripts/sim/bots/bot_%s.gd" % bot_name, "res://scripts/sim/bot_%s.gd" % bot_name]:
		if ResourceLoader.exists(candidate):
			var script := load(candidate) as GDScript
			if script != null:
				return script.new(bot_seed) as BotBase
	return null


func _read_text(path: String) -> String:
	var p := _abs_path(path)
	if not FileAccess.file_exists(p):
		return ""
	return FileAccess.get_file_as_string(p)


## Sciezki wzgledne liczone od katalogu roboczego procesu (nie od res://).
func _abs_path(path: String) -> String:
	if path.begins_with("res://") or path.begins_with("user://") or path.is_absolute_path():
		return path
	return OS.get_environment("PWD").path_join(path) if OS.get_environment("PWD") != "" else path
