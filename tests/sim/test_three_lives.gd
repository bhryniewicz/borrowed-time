extends GutTest
## M3 §12: trzy zycia headless z rozliczeniem Blizn, Kursem udzialow, --meta, determinizm.

const Calm := preload("res://tests/fixtures/calm.gd")
const TMP := preload("res://tests/tmp_paths.gd")

var log_a: String = TMP.path("test_three_lives_a.jsonl")
var log_b: String = TMP.path("test_three_lives_b.jsonl")
var meta_file: String = TMP.path("test_konto_srednie.json")


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	GameAPI.max_ticks = 0
	Meta.reset()


func after_each() -> void:
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	GameAPI.max_ticks = 0
	DB.reload()
	Meta.reset()


## Jak runner (sim_session): begin_life przez decide, advance 1 s + bot.step.
func _play(lives: int, base_seed: int, ticks: int = 24000) -> Array:
	var bot := BotRandom.new(base_seed)
	GameAPI.max_ticks = ticks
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
				bot.phase_step()
				bot.step()
		var s := GameAPI.last_summary.duplicate(true)
		bot.between_step()
		out.append(s)
	return out


func test_three_lives_grow_share_price() -> void:
	var lives := _play(3, 1)
	assert_eq(lives.size(), 3)
	assert_eq(Meta.lives_played, 3)
	var total := 0
	var unlocked: Array = []
	for s: Dictionary in lives:
		assert_has(["sand_out", "level_closed", "machines_destroyed", "max_ticks"], s["reason"])
		assert_gt(int(s["scars_total"]), 0, "niedokonczone zlecenie tez daje Udzialy")
		total += int(s["scars_total"])
		unlocked.append_array((s["share_unlocks"] as Array).map(func(u: Dictionary) -> String: return u["id"]))
	assert_eq(Meta.scars, total, "kurs = suma zarobionych")
	GameAPI.start_life({"seed": 9})
	assert_eq(Run.perks.size(), 0, "perki nie przechodza miedzy zleceniami")
	GameAPI.end_life(&"test")
	assert_eq(unlocked, ShareTrackSystem.unlocks_between(0, total).map(
		func(u: Dictionary) -> String: return u["id"]), "kazdy miniety prog raz")


func test_meta_input_no_power_carried() -> void:
	Meta.lives_played = 10
	Meta.scars = 500
	var f := FileAccess.open(meta_file, FileAccess.WRITE)
	f.store_string(JSON.stringify(Meta.to_dict()))
	f.close()
	Meta.reset()
	assert_true(Meta.load_from_file(meta_file))
	Calm.apply()
	GameAPI.decide({"id": "begin_life", "params": {"seed": 3, "character": "condemned"}})
	var snap := GameAPI.snapshot()
	assert_almost_eq(float(snap["run"]["sand_s"]), 600.0, 0.001, "duzy kurs nie daje piasku na start")
	assert_almost_eq(float(snap["run"]["rate"]), 1.0, 0.0001)
	assert_eq(snap["run"]["rescues_left"], 0)
	assert_eq(snap["run"]["life"], 11)
	assert_eq(snap["share_track"]["shares"], 500)
	DirAccess.remove_absolute(meta_file)


func test_determinism_three_lives() -> void:
	EventBus.enable_log(log_a)
	var a := _play(3, 21, 6000)
	EventBus.disable_log()
	var meta_a := JSON.stringify(Meta.to_dict())
	GameAPI.between_screen = &""
	Meta.reset()
	EventBus.enable_log(log_b)
	var b := _play(3, 21, 6000)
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
