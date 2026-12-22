extends GutTest
# M10 §12 (headless): bot z upgrade_policy kupuje zebatki bez ekranu (buy_upgrade przez decide), drzewko resetuje sie
# na nowe zycie; ten sam seed -> identyczny dziennik (zakupy i DOUBLE na strumieniu upgrade).

const TMP := preload("res://tests/tmp_paths.gd")

const BotBloody := preload("res://scripts/sim/bots/bot_bloody.gd")


func before_each() -> void:
	DB.balance.override("levels.waves.1.1", 0)  # poziom bez konca: bez Kajdan od fal i bez wygranej
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()


func after_each() -> void:
	EventBus.disable_log()
	if Run.is_alive:
		GameAPI.end_life(&"test")
	GameAPI.max_ticks = 0
	DB.reset_overrides()
	Meta.reset()


func _life(bot: BotBase, seed: int, max_s: float = 600.0) -> Dictionary:
	GameAPI.decide({"id": "begin_life", "params": {"seed": seed}})
	GameAPI.max_ticks = DB.balance.s_to_ticks(max_s)
	while Run.is_alive:
		GameAPI.advance(DB.balance.s_to_ticks(1.0))
		if Run.is_alive:
			bot.years_step()
			bot.step()
			bot.economy_step()
			bot.upgrade_step()
	return GameAPI.last_summary


func test_bot_buys_upgrades_and_resets() -> void:
	var bot: BotBase = BotBloody.new(3)
	var s1 := _life(bot, 31)
	assert_gt(int(s1["upgrades_bought"]), 0, "bot kupuje zebatki w zyciu 1")
	# D255: drzewko za Krew/Dusze (piasek tylko doplata NOTABLE/KEYSTONE).
	assert_gt(int(s1["upgrade_blood_spent"]) + int(s1["upgrade_souls_spent"]), 0)
	assert_false(Hourglass.is_paused(), "zakup bez ekranu – bez pauzy")
	for id: Variant in s1["upgrades_installed"]:
		var d := UpgradeTreeSystem.def_of(StringName(str(id)))
		assert_true(d.branch in [&"spring", &"drive"], "krwawy: SPRING/DRIVE (%s)" % id)
	# Dluzsze zycie (D255) moze odblokowac postac – plansza odblokowania zamiast begin_life; reset sprawdza start_life.
	GameAPI.start_life({"seed": 32})
	assert_eq(Run.upgrades.installed.size(), 1, "zycie 2 startuje z samym napedem")
	GameAPI.end_life(&"test")


func test_pick_upgrade_policy() -> void:
	GameAPI.start_life({"seed": 33})
	var buys: Array[Dictionary] = []
	for a in GameAPI.available_actions():
		if a["id"] == &"buy_upgrade":
			buys.append(a)
	assert_eq(buys.filter(func(x: Dictionary) -> bool: return int(x["preview"]["ring"]) == 0).size(), 12,
		"12 torow k=0 przy starcie")
	assert_true(buys.any(func(x: Dictionary) -> bool: return x["why_disabled"] == UpgradeTreeSystem.WHY_PLANNED),
		"D269: planowany k=0 (floor_sc_0) widoczny jako niekupowalny")
	var a := BotBase.pick_upgrade(buys, {"branches": ["floor"]}, 100.0)
	assert_eq(String(a["params"]["node"]), "floor_ch_0", "najtanszy w galezi, remis – mniejsze id")
	a = BotBase.pick_upgrade(buys, {"nodes": ["hook_sz_0"], "branches": ["floor"]}, 100.0)
	assert_eq(String(a["params"]["node"]), "hook_sz_0", "lista nodes przed galeziami")
	assert_true(BotBase.pick_upgrade(buys, {"branches": ["drive"]}, 5.0).is_empty(), "budzet < cena")
	GameAPI.end_life(&"test")


func test_determinism_m10() -> void:
	var a := _logged(41, TMP.path("m10_a.jsonl"))
	var b := _logged(41, TMP.path("m10_b.jsonl"))
	assert_gt(a.length(), 0)
	assert_true(a.contains("upgrade_installed"), "zakupy w dzienniku")
	assert_eq(a.hash(), b.hash(), "ten sam seed -> ten sam JSONL")


func _logged(seed: int, path: String) -> String:
	Meta.reset()
	# Bez dymkow przeniesionych z poprzedniego zycia (carry tylko po sand_out).
	GameAPI.start_life({"seed": seed})
	GameAPI.end_life(&"test")
	preload("res://tests/fixtures/flow.gd").skip_unlocks()
	EventBus.enable_log(path)
	_life(BotBloody.new(seed), seed, 300.0)
	EventBus.disable_log()
	var t := FileAccess.get_file_as_string(path)
	var i := t.find("\"e\":\"life_started\"")
	return t.substr(t.rfind("\n", i) + 1) if i >= 0 else t
