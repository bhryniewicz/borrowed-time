extends GutTest
## M3 §12: trzy zycia headless z rozliczeniem Blizn, zakupami bota miedzy zyciami, --meta z perkami, determinizm.

const TMP := preload("res://tests/tmp_paths.gd")

const PerkTree := preload("res://tests/fixtures/perk_tree.gd")
var log_a: String = TMP.path("test_three_lives_a.jsonl")
var log_b: String = TMP.path("test_three_lives_b.jsonl")
var meta_file: String = TMP.path("test_konto_srednie.json")
## Kolejnosc zakupow miedzy zyciami (Klepsydra → Maszyny → Ofiary).
const PRIORITY := ["sand_reserve", "fifth_slot", "longer_queue", "slow_grains", "borrowed_minute", "deep_reserve"]

var tree: PerkTree


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	GameAPI.max_ticks = 0
	Meta.reset()
	tree = PerkTree.new()
	tree.install()


func after_each() -> void:
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	GameAPI.max_ticks = 0
	tree.restore()
	DB.reload()
	Meta.reset()


## Jak runner (sim_session): begin_life przez decide, advance 1 s + bot.step, potem zakupy perkow wg PRIORITY.
func _play(lives: int, base_seed: int) -> Array:
	var bot := BotRandom.new(base_seed)
	GameAPI.max_ticks = 24000
	var out: Array = []
	for i in lives:
		bot.between_step()
		var r := GameAPI.decide({"id": "begin_life", "params": {"seed": base_seed + i}})
		assert_true(r["ok"], "begin_life miedzy zyciami")
		var step := DB.balance.s_to_ticks(1.0)
		while Run.is_alive:
			GameAPI.advance(step)
			if Run.is_alive:
				bot.years_step()
				bot.step()
		var s := GameAPI.last_summary.duplicate(true)
		bot.between_step()
		s["perks_bought"] = _buy_perks()
		out.append(s)
	return out


## Zakupy przez GameAPI, dopoki stac na ktorys perk z listy; zwraca kupione id.
func _buy_perks() -> Array:
	var out: Array = []
	for id: String in PRIORITY:
		if bool(GameAPI.decide({"id": "buy_perk", "params": {"perk": id}})["ok"]):
			out.append(id)
	return out


func test_three_lives_buy_perks() -> void:
	var lives := _play(3, 1)
	assert_eq(lives.size(), 3)
	assert_eq(Meta.lives_played, 3)
	assert_gt(Meta.perks_owned.size(), 0, "po 3 zyciach co najmniej 1 perk")
	var total := 0
	for s: Dictionary in lives:
		assert_eq(s["reason"], "sand_out")
		assert_gt(int(s["scars_total"]), 0)
		total += int(s["scars_total"])
	var paid := 0
	for k: Variant in Meta.perks_paid:
		paid += int(Meta.perks_paid[k])
	assert_eq(Meta.scars + paid, total, "Blizny: zarobione = saldo + wydane")
	assert_gte(float(lives[2]["time_s"]), float(lives[0]["time_s"]), "zycie 3 >= zycie 1 (perki dzialaja)")
	assert_eq(lives[1]["perks"], lives[0]["perks_bought"], "zycie 2 startuje z perkami kupionymi po 1.")


func test_meta_input_with_perks() -> void:
	Meta.perks_owned = [&"sand_reserve", &"slow_grains", &"borrowed_minute", &"deep_reserve"]
	Meta.perks_paid = {"sand_reserve": 4, "slow_grains": 9, "borrowed_minute": 18, "deep_reserve": 27}
	Meta.lives_played = 10
	Meta.scars = 12
	var f := FileAccess.open(meta_file, FileAccess.WRITE)
	f.store_string(JSON.stringify(Meta.to_dict()))
	f.close()
	Meta.reset()
	assert_true(Meta.load_from_file(meta_file))
	GameAPI.decide({"id": "begin_life", "params": {"seed": 3}})
	var snap := GameAPI.snapshot()
	assert_almost_eq(float(snap["run"]["sand_s"]), 690.0, 0.001, "600 (D238) + 30 + 60 (--meta konto-srednie)")
	assert_almost_eq(float(snap["run"]["rate"]), 0.95, 0.0001)
	assert_eq(snap["run"]["rescues_left"], 1)
	assert_eq(snap["run"]["life"], 11)
	DirAccess.remove_absolute(meta_file)


func test_determinism_three_lives() -> void:
	EventBus.enable_log(log_a)
	var a := _play(3, 21)
	EventBus.disable_log()
	var meta_a := JSON.stringify(Meta.to_dict())
	GameAPI.between_screen = &""
	Meta.reset()
	EventBus.enable_log(log_b)
	var b := _play(3, 21)
	EventBus.disable_log()
	assert_eq(JSON.stringify(a), JSON.stringify(b))
	assert_eq(JSON.stringify(Meta.to_dict()), meta_a)
	# Trzy pierwsze linie (begin_life, character_selected, level_selected) maja naglowek t/sand/life poprzedniego zycia
	# (innego w a i b) – poza porownaniem.
	var la := FileAccess.get_file_as_string(log_a).split("\n", true, 3)
	var lb := FileAccess.get_file_as_string(log_b).split("\n", true, 3)
	assert_gt(la[3].length(), 0)
	assert_eq(la[3], lb[3], "ten sam seed + ten sam bot = identyczny JSONL 3 zyc")
	var lines := EventLog.read(log_a)
	assert_eq(EventLog.count(lines, "life_settled"), 3)
	assert_eq(EventLog.count(lines, "perk_carved"), Meta.perks_owned.size())
