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
## D250 (--tutorial): skip (domyslnie – wszystkie flagi ustawione, samouczek nie pada), modal (okna samouczka; bot
## klika tutorial_next – BotBase.tutorial_step), legacy (kwestie jak przed D250 – dymki demona bez okna).
const TUTORIAL_MODES: Array[String] = ["skip", "modal", "legacy"]

var _opts: Dictionary = {
	"sim": false, "seed": 1, "lives": 1, "bot": "random", "bot_seed": null, "log_events": "",
	"overrides": [], "overrides_file": "", "meta": "", "character": "condemned", "circle": 0, "level": 0,
	"max_ticks": DEFAULT_MAX_TICKS, "verbose": false, "allow_debug": false, "override_defs": [],
	"allow_locked": false, "tutorial": "skip",
}


func run(args: PackedStringArray) -> int:
	var err := _parse_args(args)
	if err != "":
		printerr("headless_runner: " + err)
		return EXIT_BAD_ARGS
	Save.enabled = false  # Q-228: read_run() = {} – zapisane zycie gracza (user://run.json) nie wplywa na symulacje
	Settings.persist = false  # Q-228: symulacja nie zapisuje user://settings.cfg (i go nie wczytuje – boot.gd)
	GameAPI.sim_mode = true
	GameAPI.max_ticks = int(_opts["max_ticks"])
	# M11: --allow-locked – begin_life przyjmuje tez zablokowane postacie (macierz postac × bot).
	GameAPI.allow_locked = bool(_opts["allow_locked"])
	GameAPI.forced_circle = maxi(0, int(_opts["circle"]))
	GameAPI.forced_level = maxi(0, int(_opts["level"]))
	# Nadpisania tylko w pamieci (wym. 7): najpierw plik, potem --override, potem --override-def.
	# Klucz z "/" ("machines/sand_cage.work_time_s") = definicja .tres (DB.override_def), inaczej balance (Q-019a).
	if _opts["overrides_file"] != "":
		var parsed: Variant = JSON.parse_string(_read_text(_opts["overrides_file"]))
		if not parsed is Dictionary:
			printerr("headless_runner: --overrides=%s nie jest obiektem JSON" % _opts["overrides_file"])
			return EXIT_FILE
		for path: Variant in parsed:
			var e1 := apply_override(str(path), parsed[path])
			if e1 != "":
				printerr("headless_runner: --overrides: " + e1)
				return EXIT_BAD_ARGS
	for pair: Array in _opts["overrides"]:
		var e2 := apply_override(pair[0], pair[1])
		if e2 != "":
			printerr("headless_runner: --override: " + e2)
			return EXIT_BAD_ARGS
	for pair: Array in _opts["override_defs"]:
		if not String(pair[0]).contains("/"):
			printerr("headless_runner: --override-def ma postac kategoria/id.pole=wartosc (jest '%s')" % pair[0])
			return EXIT_BAD_ARGS
		var e3 := apply_override(pair[0], pair[1])
		if e3 != "":
			printerr("headless_runner: --override-def: " + e3)
			return EXIT_BAD_ARGS
	var clamped := clamped_overrides()
	for path: String in clamped:
		printerr("headless_runner: UWAGA nadpisanie %s = %s poza zakresem statu – gra uzyje %s (stats.json min/max)"
			% [path, clamped[path][0], clamped[path][1]])
	if _opts["meta"] != "":
		if not Meta.load_from_file(_abs_path(_opts["meta"])):
			return EXIT_FILE
	if _opts["log_events"] != "":
		if not EventBus.enable_log(_abs_path(_opts["log_events"])):
			return EXIT_FILE
		EventBus.verbose = bool(_opts["verbose"])
	var modal_was := TutorialSystem.modal_enabled
	match String(_opts["tutorial"]):
		"skip":
			TutorialSystem.mark_all_seen()
		"modal":
			TutorialSystem.modal_enabled = true
		"legacy":
			TutorialSystem.modal_enabled = false
	var base_seed := int(_opts["seed"])
	var bot_seed := int(_opts["bot_seed"]) if _opts["bot_seed"] != null else base_seed
	var bot := _make_bot(String(_opts["bot"]), bot_seed)
	if bot == null:
		printerr("headless_runner: nieznany bot '%s'" % _opts["bot"])
	var played := _play_lives(bot, base_seed) if bot != null else {"ok": false}
	if not bool(played["ok"]):
		TutorialSystem.modal_enabled = modal_was
		EventBus.disable_log()
		return EXIT_BAD_ARGS
	TutorialSystem.modal_enabled = modal_was
	var lives: Array = played["lives"]
	var ticks_total: int = played["ticks_total"]
	EventBus.disable_log()
	var out := {
		"ok": true,
		"seed": base_seed,
		"bot": String(_opts["bot"]),
		"bot_seed": bot_seed,
		"tick_seconds": DB.balance.tick_seconds,
		"overrides": DB.balance.overrides.duplicate(true),
		"clamped": clamped,
		"def_overrides": DB.def_overrides(),
		"allow_debug": bool(_opts["allow_debug"]),
		"allow_locked": bool(_opts["allow_locked"]),
		"tutorial": String(_opts["tutorial"]),
		"character": String(_opts["character"]),
		"max_ticks": int(_opts["max_ticks"]),
		"ticks_total": ticks_total,
		"lives": lives,
		"meta": Meta.to_dict(),
	}
	print(JSON.stringify(out))
	return EXIT_OK


## Petla zyc: begin_life (stan between_lives; seed zycia = seed + numer w sesji) → advance 1 s + bot.years_step()
## (M9: nakladka Lat – Kajdany, Scena, koniec gry; Klucz na rok) + bot.step()
## + bot.envelope_step() (M8: stol Koperty, Drobny Druk, Reka, zakup)
## + bot.economy_step() (M4: Lada/Zaplecze wg polityki bota) + bot.schematic_step() (M5: Stol, oferta, tier II/III)
## + bot.helper_step() (M6: Ocaleni, Alembik, pomocnicy) + bot.trophy_step() (M7: Trofea, Haki, Tlum)
## + bot.upgrade_step() (M10: drzewko Maszyny – buy_upgrade wg upgrade_policy)
## + bot.trough_step() (P-100 A: Koryto – trough_pick / trough_deepen; przy wylaczonym Korycie nic) →
## life_settled → bot.on_life_settled (zakupy na Drzewie Blizn, M3 – takze po ostatnim zyciu).
## {ok, lives: [summary + perks_bought, scars_left], ticks_total}.
func _play_lives(bot: BotBase, base_seed: int) -> Dictionary:
	bot.allow_debug = bool(_opts["allow_debug"])
	var lives: Array = []
	var ticks_total := 0
	for i in int(_opts["lives"]):
		# Bez --circle / --level: najwyzszy otwarty poziom (LevelSystem; po wygranej – nastepny).
		var params := {"seed": base_seed + i, "character": _opts["character"]}
		params.merge(_level_params())
		# M11: wybor Paktu na Kregu V+ (pact_choose wg polityki bota) przed begin_life.
		bot.between_step()
		var started := GameAPI.decide({"id": "begin_life", "params": params})
		if bool(started.get("ok", false)) and not Run.is_alive:
			bot.between_step()  # ekran pact_choice po begin_life – wybor rusza zycie
			started["ok"] = Run.is_alive
		if not bool(started.get("ok", false)):
			printerr("headless_runner: begin_life odrzucone: %s" % started)
			return {"ok": false}
		var step := DB.balance.s_to_ticks(STEP_S)
		while Run.is_alive:
			GameAPI.advance(maxi(1, step))
			# D250: okno samouczka (--tutorial=modal) – bot je zamyka przed innymi krokami.
			bot.tutorial_step()
			# M9: nakladka Lat (Kajdany, Scena, koniec gry) pauzuje gre – bot domyka ja przed innymi krokami.
			if Run.is_alive:
				bot.years_step()
			if Run.is_alive:
				bot.step()
			if Run.is_alive:
				bot.envelope_step()
			if Run.is_alive:
				bot.economy_step()
			if Run.is_alive:
				bot.schematic_step()
			if Run.is_alive:
				bot.helper_step()
			if Run.is_alive:
				bot.trophy_step()
			if Run.is_alive:
				bot.upgrade_step()
			if Run.is_alive:
				bot.trough_step()
		var summary := GameAPI.last_summary.duplicate(true)
		# M11: plansze odblokowania postaci (continue_unlock) przed zakupami na Drzewie Blizn.
		bot.between_step()
		summary["perks_bought"] = bot.on_life_settled(GameAPI.last_summary.duplicate(true))
		summary["scars_left"] = Meta.scars
		lives.append(summary)
		ticks_total += int(summary.get("ticks", 0))
	return {"ok": true, "lives": lives, "ticks_total": ticks_total}


## Krag i poziom zycia: --circle / --level (bez blokady przy podanym Kregu), brakujace = najwyzszy otwarty.
func _level_params() -> Dictionary:
	var top := LevelSystem.highest_open()
	var c := int(_opts["circle"]) if int(_opts["circle"]) > 0 else int(top["circle"])
	return {"circle": c, "level": int(_opts["level"]) if int(_opts["level"]) > 0 else LevelSystem.highest_in(c)}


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
			"--allow-debug":
				_opts["allow_debug"] = true
			"--allow-locked":
				_opts["allow_locked"] = true
			"--seed", "--lives", "--bot-seed", "--circle", "--level", "--max-ticks":
				if not value.is_valid_int():
					return "%s wymaga liczby calkowitej (jest '%s')" % [key, value]
				_opts[key.trim_prefix("--").replace("-", "_")] = value.to_int()
			"--tutorial":
				if not TUTORIAL_MODES.has(value):
					return "--tutorial ma wartosc %s (jest '%s')" % [TUTORIAL_MODES, value]
				_opts["tutorial"] = value
			"--bot", "--character", "--meta", "--log-events":
				if value == "":
					return "%s wymaga wartosci" % key
				_opts[key.trim_prefix("--").replace("-", "_")] = value
			"--overrides":
				if value == "":
					return "--overrides wymaga sciezki pliku JSON"
				_opts["overrides_file"] = value
			"--override", "--override-def":
				var inner := value.find("=")
				if inner <= 0:
					return "%s ma postac sciezka=wartosc (jest '%s')" % [key, value]
				(_opts["overrides" if key == "--override" else "override_defs"] as Array).append(
					[value.substr(0, inner), Balance.parse_cli_value(value.substr(inner + 1))]
				)
			_:
				return "nieznany argument '%s'" % arg
	if int(_opts["lives"]) < 1:
		return "--lives musi byc >= 1"
	return ""


## Jedno nadpisanie: "kategoria/id.pole" -> DB.try_override_def (scisle), inaczej DB.balance.override.
## Zwraca "" albo komunikat bledu.
func apply_override(key: String, value: Variant) -> String:
	if not key.contains("/"):
		DB.balance.override(key, value)
		return ""
	var slash := key.find("/")
	var dot := key.find(".", slash)
	if dot < 0:
		return "'%s': brak pola – postac kategoria/id.pole" % key
	return DB.try_override_def(key.substr(0, dot), key.substr(dot + 1), value)


## Q-034a: nadpisania balance.json, ktore trafiaja w baze statu (pole `balance` w stats.json) poza min/max –
## {sciezka: [zadane, uzyte]}. Gra przycina wartosc (StatLayer), runner tylko ostrzega (kod wyjscia bez zmian).
func clamped_overrides() -> Dictionary:
	var out := {}
	for e: Variant in DB.stats:
		if not e is Dictionary:
			continue
		var path: Variant = (e as Dictionary).get("balance", null)
		if not path is String or not DB.balance.overrides.has(path):
			continue
		var v: Variant = DB.balance.overrides[path]
		if not (v is float or v is int):
			continue
		var used := float(v)
		if e.get("min", null) != null:
			used = maxf(used, float(e["min"]))
		if e.get("max", null) != null:
			used = minf(used, float(e["max"]))
		if not is_equal_approx(used, float(v)):
			out[path] = [v, used]
	return out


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
