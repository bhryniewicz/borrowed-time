extends GutTest
# M12 §12 (D29): zapis zycia w toku – round-trip stanu (hash pol wszystkich systemow), kontynuacja = ciagly przebieg
# (ten sam dziennik zdarzen dla seedu z save/load w srodku), czyszczenie po smierci, brak zapisu w pauzie decyzji,
# migracja (wersja/nieaktualny zapis), menu glowne → CONTINUE, LIFE n po wczytaniu (Q-036).

const LegacyBalance := preload("res://tests/fixtures/legacy_balance.gd")

const TMP := preload("res://tests/tmp_paths.gd")

const BotBalanced := preload("res://scripts/sim/bots/bot_balanced.gd")
var _run_path: String = TMP.path("test_run_roundtrip.json")
var meta_path: String = TMP.path("test_save_roundtrip.json")
var dir: String = TMP.path("test_save_roundtrip")

var _old: Dictionary = {}


func before_each() -> void:
	LegacyBalance.apply()  # Z24/Z25/D227 neutralnie – test starej mechaniki
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	Settings.reset()
	_old = {"enabled": Save.enabled, "path": Save.path, "run_path": Save.run_path}
	Save.enabled = false
	Save.path = meta_path
	Save.run_path = _run_path
	DB.balance.override("save.resume_greeting", false)
	DirAccess.make_dir_recursive_absolute(dir)


func after_each() -> void:
	EventBus.disable_log()
	GameAPI.menu_open = false
	GameAPI.main_menu_open = false
	if Run.is_alive:
		GameAPI.end_life(&"test")
	Save.enabled = true
	Save.clear_run(&"test")
	Save.delete_save()
	Save.enabled = bool(_old["enabled"])
	Save.path = str(_old["path"])
	Save.run_path = str(_old["run_path"])
	GameAPI.max_ticks = 0
	DB.reset_overrides()
	Meta.reset()
	Settings.reset()


## Krok bota jak sim_session (1 s gry + polityki) – zycie z Maszynami, Ocalonymi, Kopertami, pomocnikami.
func _play(bot: BotBase, seconds: float) -> void:
	var steps := int(seconds)
	for i in steps:
		if not Run.is_alive:
			return
		GameAPI.advance(DB.balance.s_to_ticks(1.0))
		for m: StringName in [&"years_step", &"step", &"envelope_step", &"economy_step", &"schematic_step",
				&"helper_step", &"trophy_step", &"upgrade_step"]:
			if Run.is_alive:
				bot.call(m)


static func _state_text(d: Dictionary) -> String:
	return JSON.stringify(d["state"]) + JSON.stringify(d["rng"])


static func _json_roundtrip(d: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(d))


func test_all_systems_to_from_dict_identity() -> void:
	GameAPI.start_life({"seed": 3})
	var bot: BotBase = BotBalanced.new(3)
	_play(bot, 120.0)
	assert_true(Run.is_alive, "zycie trwa po 2 min")
	assert_gt(Run.machines.instances.size(), 0)
	var snap_before := JSON.stringify(Run.snapshot())
	var d1 := Save.run_to_dict()
	var text1 := _state_text(d1)
	var r := GameAPI.resume_from_save(_json_roundtrip(d1))
	assert_true(bool(r["ok"]), str(r))
	var d2 := Save.run_to_dict()
	assert_eq(hash(_state_text(d2)), hash(text1), "hash pol systemow po round-tripie")
	assert_eq(JSON.stringify(Run.snapshot()), snap_before, "snapshot identyczny")
	var roots := Save.run_roots()
	assert_true(roots.has("effects") and roots.has("machines") and roots.has("tutorial"), "korzenie = systemy Run")
	for name: String in roots:
		assert_true((d1["state"] as Dictionary).size() > 0, name)


func test_continue_deterministic() -> void:
	var a_path := dir + "/a.jsonl"
	var b_path := dir + "/b.jsonl"
	# A: 140 s ciagle (zycie jeszcze trwa).
	_fresh()
	EventBus.enable_log(a_path)
	GameAPI.start_life({"seed": 5})
	var bot_a: BotBase = BotBalanced.new(5)
	_play(bot_a, 140.0)
	var a_alive := Run.is_alive
	var a_snap := JSON.stringify(Run.snapshot())
	EventBus.disable_log()
	if Run.is_alive:
		GameAPI.end_life(&"test")
	# B: 70 s → zapis (JSON) → wczytanie → 70 s, ten sam bot (kontynuuje).
	_fresh()
	EventBus.enable_log(b_path)
	GameAPI.start_life({"seed": 5})
	var bot_b: BotBase = BotBalanced.new(5)
	_play(bot_b, 70.0)
	var d := _json_roundtrip(Save.run_to_dict())
	assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
	_play(bot_b, 70.0)
	var b_alive := Run.is_alive
	var b_snap := JSON.stringify(Run.snapshot())
	EventBus.disable_log()
	assert_eq(b_alive, a_alive)
	assert_true(a_alive, "zycie A trwa – porownanie stanu w srodku zycia")
	assert_eq(b_snap, a_snap, "stan po 140 s identyczny")
	var la := _lines(a_path)
	var lb := _lines(b_path)
	assert_gt(la.size(), 100, "dziennik ma tresc")
	assert_eq(lb.size(), la.size(), "tyle samo zdarzen")
	var first_diff := -1
	for i in mini(la.size(), lb.size()):
		if la[i] != lb[i]:
			first_diff = i
			break
	assert_eq(first_diff, -1, "pierwsza roznica: %s" % (lb[first_diff] if first_diff >= 0 else ""))


## Bez dymkow przeniesionych z poprzedniego zycia testu i ze swieza Meta.
func _fresh() -> void:
	if Run.is_alive:
		GameAPI.end_life(&"test")
	if Run.demon != null:
		Run.demon.clear()
	Meta.reset()


## Linie dziennika bez zdarzen samego zapisu (run_suspended/run_loaded – tylko przebieg B).
func _lines(path: String) -> Array[String]:
	var out: Array[String] = []
	for line in FileAccess.get_file_as_string(path).split("\n", false):
		var e: Dictionary = JSON.parse_string(line)
		if str(e["e"]) in ["run_suspended", "run_loaded", "run_saved"]:
			continue
		out.append(line)
	return out


## Test determinizmu z ScreenFX wlaczonymi (M12 AC): wezel FX w drzewie, wstrzasy on – dziennik bez zmian,
## Engine.time_scale = 1.
func test_fx_do_not_change_logic() -> void:
	var p1 := dir + "/fx_off.jsonl"
	var p2 := dir + "/fx_on.jsonl"
	Settings.screen_shake = false
	_fresh()
	EventBus.enable_log(p1)
	GameAPI.start_life({"seed": 9})
	_play(BotBalanced.new(9), 90.0)
	EventBus.disable_log()
	_fresh()
	Settings.screen_shake = true
	var fx := ScreenFX.new()
	add_child_autofree(fx)
	EventBus.enable_log(p2)
	GameAPI.start_life({"seed": 9})
	_play(BotBalanced.new(9), 90.0)
	EventBus.disable_log()
	assert_gt(fx.shakes, 0, "wstrzasy wyzwolone")
	assert_eq(Engine.time_scale, 1.0, "Engine.time_scale nietkniety")
	assert_eq(_lines(p2), _lines(p1))


func test_clear_on_death() -> void:
	Save.enabled = true
	GameAPI.start_life({"seed": 1})
	GameAPI.advance(40)
	assert_true(Save.save_run())
	assert_true(Save.has_run())
	GameAPI.end_life(&"sand_out")
	assert_false(Save.has_run(), "smierc kasuje zapis zycia")
	assert_false(FileAccess.file_exists(_run_path))


func test_no_save_in_decision_pause() -> void:
	Save.enabled = true
	GameAPI.start_life({"seed": 1})
	GameAPI.advance(20)
	assert_true(bool(GameAPI.decide({"id": "open_build"})["ok"]))
	assert_eq(GameAPI.run_save_block(), GameAPI.WHY_DECISION_OPEN)
	assert_false(Save.save_run(), "ekran Budowy (pauza build) – bez zapisu")
	GameAPI.decide({"id": "close_screen"})
	assert_eq(GameAPI.run_save_block(), &"")
	assert_true(bool(GameAPI.decide({"id": "open_menu"})["ok"]))
	assert_eq(GameAPI.state, GameAPI.STATE_MENU)
	assert_true(Hourglass.is_paused_by(&"menu"))
	assert_true(Save.save_run(), "pauza menu – zapis dozwolony")
	var d := Save.read_run()
	var hg: Dictionary = (JSON.to_native(d["state"]) as Dictionary)["hourglass"]
	assert_false((hg["_pauses"] as Dictionary).has(&"menu"), "pauza menu nie trafia do zapisu")
	GameAPI.decide({"id": "resume"})
	assert_false(Hourglass.is_paused())


func test_migration_stub() -> void:
	GameAPI.start_life({"seed": 1})
	var d := Save.run_to_dict()
	assert_eq(Save.run_dict_problem(d), "")
	var newer := d.duplicate()
	newer["version"] = Save.RUN_FORMAT_VERSION + 1
	assert_eq(Save.run_dict_problem(newer), "version", "zapis z nowszej wersji – nie wczytujemy")
	var stale := d.duplicate()
	stale["life"] = int(d["life"]) + 1
	assert_eq(Save.run_dict_problem(stale), "stale", "zapis innego zycia niz Meta – nieaktualny")
	assert_false(bool(GameAPI.resume_from_save(stale)["ok"]))


func test_main_menu_saves_and_continue_restores() -> void:
	Save.enabled = true
	GameAPI.start_life({"seed": 4})
	var bot: BotBase = BotBalanced.new(4)
	_play(bot, 30.0)
	var tick := Run.tick_count
	var sand := Run.sand_ticks
	var machines := Run.machines.instances.size()
	GameAPI.decide({"id": "open_menu"})
	var mm := GameAPI.decide({"id": "main_menu"})
	assert_true(bool(mm["ok"]) and bool(mm["result"]["saved"]), str(mm))
	assert_false(Run.is_alive, "zycie zawieszone bez rozliczenia")
	assert_eq(GameAPI.state, GameAPI.STATE_MENU)
	assert_eq(Meta.lives_played, 0, "bez rozliczenia")
	var ids: Array = GameAPI.available_actions().map(func(a: Dictionary) -> String: return String(a["id"]))
	assert_has(ids, "continue_run")
	var buy: Array = GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["id"] == &"buy_perk")
	assert_eq(buy.size(), 0, "w menu glownym bez zakupow perkow")
	var c := GameAPI.decide({"id": "continue_run"})
	assert_true(bool(c["ok"]), str(c))
	assert_true(Run.is_alive)
	assert_eq(Run.tick_count, tick)
	assert_eq(Run.sand_ticks, sand)
	assert_eq(Run.machines.instances.size(), machines)
	assert_false(Hourglass.is_paused(), "po CONTINUE gra idzie")
	GameAPI.advance(20)
	assert_eq(Run.tick_count, tick + 20)


## Q-036: LIFE n po wczytaniu zapisu (Meta.lives_played → Run.life_index) i po CONTINUE.
func test_life_n_after_load() -> void:
	Save.enabled = true
	Meta.lives_played = 2
	assert_true(Save.save_meta())
	Meta.reset()
	assert_true(Save.load_meta())
	GameAPI.start_life({"seed": 2})
	assert_eq(Run.life_index, 3, "LIFE 3 po restarcie gry")
	assert_eq(int(GameAPI.snapshot()["run"]["life"]), 3)
	assert_true(Save.save_run())
	GameAPI.suspend()
	assert_true(Save.load_run())
	assert_eq(Run.life_index, 3, "LIFE 3 po CONTINUE")


func test_abandon_on_new_life() -> void:
	Save.enabled = true
	GameAPI.start_life({"seed": 2})
	assert_true(Save.save_run())
	GameAPI.suspend()
	assert_true(Save.has_run())
	GameAPI.start_life({"seed": 3})
	assert_false(Save.has_run(), "nowe zycie porzuca zapis (ROBOCZE)")


func test_autosave_after_interval() -> void:
	Save.enabled = true
	DB.balance.override("save.autosave_every_s", 1)
	GameAPI.start_life({"seed": 6})
	GameAPI.advance(DB.balance.s_to_ticks(1.0) + 2)
	await get_tree().process_frame
	assert_true(Save.has_run(), "autosave po 1 s gry")
	assert_eq(int(Save.read_run()["life"]), Run.life_index)


## Q-273 (Z16): naglowek zapisu ma Lata – run_info().years (druga linia CONTINUE); stary zapis bez pola – brak klucza.
func test_run_info_years() -> void:
	Save.enabled = true
	GameAPI.start_life({"seed": 5})
	Run.years = 7.5
	var d := Save.run_to_dict()
	assert_almost_eq(float(d["years"]), 7.5, 0.0001)
	assert_true(Save.save_run(&"test"))
	assert_almost_eq(float(Save.run_info()["years"]), 7.5, 0.0001, "run_info().years")
	Save.clear_run(&"test")
	Save.enabled = false


## Recenzja 13.11 (uwaga 12): Danina w toku – bez LegacyBalance (wszystkie dzwignie Z24/Z25/D227 aktywne).
## Do stanu demanded (okno decyzji) gracz bez decyzji; Krew na zaplate z gory.
func _to_tribute_demand() -> void:
	GameAPI.start_life({"seed": 6})
	Run.tutorial.skip_all()
	Run.earn(&"blood", 500, &"test")
	var guard := 0
	while Run.is_alive and Run.tribute.state != TributeSystem.DEMANDED and guard < DB.balance.s_to_ticks(200.0):
		GameAPI.advance(1)
		guard += 1
	GameAPI.advance(DB.balance.s_to_ticks(3.0))


func test_tribute_demanded_roundtrip_identity() -> void:
	DB.reset_overrides()
	DB.balance.override("save.resume_greeting", false)
	DB.balance.override("tribute.enabled", true)  # 19.12.2026: Danina wylaczona w danych – test systemu wlacza ja
	_to_tribute_demand()
	assert_eq(Run.tribute.state, TributeSystem.DEMANDED)
	var snap_before := JSON.stringify(Run.snapshot())
	var d1 := Save.run_to_dict()
	var r := GameAPI.resume_from_save(_json_roundtrip(d1))
	assert_true(bool(r["ok"]), str(r))
	assert_eq(hash(_state_text(Save.run_to_dict())), hash(_state_text(d1)), "stan Daniny po round-tripie")
	assert_eq(JSON.stringify(Run.snapshot()), snap_before, "snapshot (run.tribute) identyczny")
	assert_eq(Run.tribute.state, TributeSystem.DEMANDED)
	assert_true(bool(GameAPI.decide({"id": "pay_tribute", "params": {"currency": "blood"}})["ok"]),
		"zaplata po wczytaniu")


func test_tribute_continue_deterministic() -> void:
	DB.reset_overrides()
	DB.balance.override("save.resume_greeting", false)
	DB.balance.override("tribute.enabled", true)
	var a_path := dir + "/ta.jsonl"
	var b_path := dir + "/tb.jsonl"
	var tail := DB.balance.s_to_ticks(40.0)
	# A: do okna Daniny, zaplata, 40 s dalej (kolejna Danina juz bez zaplaty) – bez przerwy.
	_fresh()
	EventBus.enable_log(a_path)
	_to_tribute_demand()
	GameAPI.decide({"id": "pay_tribute", "params": {"currency": "blood"}})
	GameAPI.advance(tail)
	var a_snap := JSON.stringify(Run.snapshot())
	EventBus.disable_log()
	if Run.is_alive:
		GameAPI.end_life(&"test")
	# B: to samo, ale zapis -> wczytanie w stanie demanded.
	_fresh()
	EventBus.enable_log(b_path)
	_to_tribute_demand()
	assert_eq(Run.tribute.state, TributeSystem.DEMANDED)
	assert_true(bool(GameAPI.resume_from_save(_json_roundtrip(Save.run_to_dict()))["ok"]))
	GameAPI.decide({"id": "pay_tribute", "params": {"currency": "blood"}})
	GameAPI.advance(tail)
	var b_snap := JSON.stringify(Run.snapshot())
	EventBus.disable_log()
	assert_eq(b_snap, a_snap, "stan po Daninie identyczny")
	var la := _lines(a_path)
	var lb := _lines(b_path)
	assert_eq(lb, la, "dziennik identyczny (bez zdarzen zapisu)")
	var paid := la.filter(func(l: String) -> bool: return l.contains("\"e\":\"tribute_paid\""))
	assert_eq(paid.size(), 1)
