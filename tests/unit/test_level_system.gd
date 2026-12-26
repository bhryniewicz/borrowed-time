extends GutTest
# Jedna trasa (decyzja autora 25.12.2026, LevelSystem): bez wyboru Kregu i poziomu, Krag z danych, wygrana nie zmienia
# trasy, stare zapisy z polami wyboru wczytuja sie; wylaczone Lata i martwa tresc.

const Calm := preload("res://tests/fixtures/calm.gd")
const Flow := preload("res://tests/fixtures/flow.gd")


func before_each() -> void:
	Calm.apply()
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	Flow.reset_between()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	GameAPI.forced_circle = 0
	Meta.reset()
	# Bez plansz postaci.
	Meta.characters_unlocked = [&"condemned", &"butcher", &"penitent", &"gambler", &"clockmaker"] as Array[StringName]


func after_each() -> void:
	GameAPI.end_life(&"test")
	GameAPI.forced_circle = 0
	DB.reset_overrides()
	Meta.reset()


func _begin() -> Dictionary:
	return GameAPI.decide({"id": "begin_life", "params": {"seed": 7}})


func test_route_is_constant_from_data() -> void:
	assert_eq(LevelSystem.validate(), [] as Array[String])
	assert_true(_begin()["ok"])
	assert_eq(Run.circle, 1)
	assert_eq(Hourglass.rate(), 1.0, "tempo piasku bez mnoznika poziomu")
	Run.phase.won = true
	GameAPI.advance(1)
	assert_false(Run.is_alive, "boss ostatniego pietra padl – koniec zycia")
	assert_true(bool(GameAPI.last_summary["won"]))
	assert_eq(Meta.wins, 1)
	assert_eq(GameAPI.snapshot()["screen"], "life_summary")
	assert_true(_begin()["ok"])
	assert_eq([Run.circle, Hourglass.rate()], [1, 1.0], "po wygranej ta sama trasa")
	DB.balance.override("run.circle", 99)
	assert_eq(LevelSystem.validate().size(), 1)


func test_runner_can_force_circle() -> void:
	GameAPI.forced_circle = 2
	assert_true(_begin()["ok"])
	assert_eq(Run.circle, 2)


func test_no_level_choice_left() -> void:
	GameAPI.decide({"id": "next_life"})
	var gone := ["choose_level", "back_to_levels", "circle_seen", "level_seen", "debug_set_circle"]
	for a in GameAPI.available_actions():
		assert_false(gone.has(String(a["id"])), String(a["id"]))
		assert_false((a["params"] as Dictionary).has("circle"), "%s bez Kregu" % a["id"])
	for id: String in gone:
		assert_eq(GameAPI.decide({"id": id, "params": {"circle": 1, "level": 1}})["reason"], "not_available", id)
	assert_eq(GameAPI.decide({"id": "begin_life", "params": {"circle": 1, "level": 1}})["reason"], "not_available")
	assert_false(GameAPI.snapshot().has("levels"))


func test_loss_is_not_a_win() -> void:
	_begin()
	Run.sand_ticks = 1
	GameAPI.advance(DB.balance.s_to_ticks(120.0))
	assert_false(Run.is_alive)
	assert_eq(GameAPI.last_summary["reason"], "sand_out")
	assert_false(bool(GameAPI.last_summary["won"]))
	assert_eq(Meta.wins, 0)


## Meta z czasow wyboru poziomu: nieznane pola pominiete, reszta zostaje.
func test_old_meta_loads() -> void:
	Meta.load_from_dict({"schema": 10, "scars": 11, "wins": 4, "circle_unlocked": 2, "last_circle": 5, "last_level": 3,
		"levels_closed": ["1:1", "1:2", "1:3"], "level_best": {"1:1": {"wave": 9, "time_s": 50.0}},
		"level_times": {"1:1": 420.5}, "levels_seen": ["1:1"], "circles_seen": [1]})
	assert_eq([Meta.scars, Meta.wins], [11, 4])
	for k: String in ["circle_unlocked", "last_circle", "last_level", "levels_closed", "level_best"]:
		assert_false(Meta.to_dict().has(k), k)
	Meta.load_from_dict({"schema": 6, "circle_unlocked": 3, "scars": 11})
	assert_eq(Meta.scars, 11)
	assert_true(_begin()["ok"])
	assert_eq(Run.circle, 1)


## Zycie zapisane na poziomie 3: pola poziomu pominiete, gra toczy sie dalej z tempem 1.0.
func test_old_run_loads() -> void:
	_begin()
	GameAPI.advance(20)
	var sand := Run.sand_ticks
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	d["level"] = 3
	var st: Dictionary = JSON.to_native(d["state"])
	(st["run"] as Dictionary)["level"] = 3
	(st["run"] as Dictionary)["level_sand_mult"] = 1.4
	d["state"] = JSON.from_native(st)
	assert_eq(Save.apply_run_dict(d), "")
	assert_eq([Run.sand_ticks, Run.circle, Hourglass.rate()], [sand, 1, 1.0])


## Pauza Kajdan trwa tylko do wyboru: warzenie Alembiku staje, a po pick_shackle dochodzi do konca.
func test_shackle_pause_resumes_alembic() -> void:
	DB.balance.override("years.shackles_offered", true)
	_begin()
	Run.survivors.brew(Run.survivors.spawn(10))
	Run.years_sys.pending.append({"stage": 0, "n": 1, "of": 1})
	Run.years_sys._maybe_open()
	assert_true(Hourglass.is_paused())
	var left := Run.survivors.cauldrons[0].left_ticks
	GameAPI.advance(100)
	assert_eq(Run.survivors.cauldrons[0].left_ticks, left, "w pauzie stoi")
	GameAPI.decide({"id": "pick_shackle", "params": {"shackle": Run.years_sys.offer["cards"][0]}})
	assert_false(Hourglass.is_paused(), "wybor zdejmuje pauze")
	GameAPI.advance(left)
	assert_true(Run.survivors.cauldrons[0].ready, "uwarzone po wyborze Kajdan")


## Oferta pomija tylko tresc bez dzialania (stat martwy); przerobione karty z powrotem w grze.
func test_dead_content_not_offered() -> void:
	DB.balance.override("years.shackles_offered", true)
	_begin()
	for id: StringName in [&"heavy_sand", &"rusted_gears", &"short_fuse"]:
		assert_true(Run.years_sys.wearable().has(YearsSystem.shackle(id)), String(id))
	assert_false(Run.years_sys.wearable().has(YearsSystem.shackle(&"cold_choir")), "stat martwy")
	assert_true(EffectSystem.is_dead_stat(&"trial_survive_add"))
	assert_false(EffectSystem.is_dead_stat(&"start_sand"))
