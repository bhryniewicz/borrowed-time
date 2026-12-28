extends GutTest
# Decyzja autora 23.12.2026: automat nie zatrzymuje piasku – licznik po pociagnieciu wyglada tak samo przy pudle
# i przy kazdym trafieniu (pauza tylko przy decyzji). Plus zaczep reels_skip_anim (przyszly perk).

const SEED := 77
const MISS := [{"id": "dud", "weight": 1}]
const BLOOD := [{"id": "blood", "weight": 1, "res": "blood", "amount": 6, "grade": 1}]
const SURVIVOR := [{"id": "survivor", "weight": 1, "res": "survivor", "amount": 1, "grade": 3}]
const SKULL := [{"id": "skull", "weight": 1, "res": "blood", "amount": 9, "grade": 2}]
const VISIT := [{"id": "controller", "weight": 1, "visit": true}]


func before_each() -> void:
	DB.balance.override("reels.fuel", "time")  # monety: test_reel_fuel
	DB.balance.override("phase.clock.runs_in_prep", true)  # zegar leci przed fala (stojacy zegar: test_play_wait)
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


## Piasek po kazdym ticku od pociagniecia (ten sam seed, inny wynik wymuszony workiem symboli).
func _trace(bag: Array, ticks: int) -> Array[int]:
	GameAPI.start_life({"seed": SEED})
	DB.balance.override("reels.symbols", bag)
	var out: Array[int] = []
	assert_true(bool(GameAPI.decide({"id": "pull_lever"})["ok"]))
	for _i in ticks:
		out.append(Run.sand_ticks)
		GameAPI.advance(1)
	return out


func test_sand_after_pull_is_the_same_for_every_result() -> void:
	# do otwarcia wyboru kontrolera (delay_s) – potem jest decyzja i piasek staje
	var n := DB.balance.s_to_ticks(float(DB.balance.get_value("reels.visit.delay_s", 0.0)))
	assert_gt(n, 0)
	var miss := _trace(MISS, n)
	assert_eq(miss[0] - miss[n - 1], n - 1, "piasek leci co tick")
	assert_eq(_trace(BLOOD, n), miss, "wygrana")
	assert_eq(_trace(SKULL, n), miss, "bonus")
	assert_eq(Run.reels.mode, ReelSystem.MODE_BONUS, "warunek testu: bonus trafiony")
	assert_eq(_trace(SURVIVOR, n), miss, "Ocalony")
	assert_gt(Run.reels.survivor_pending, 0, "warunek testu: Ocalony czeka")
	assert_eq(_trace(VISIT, n), miss, "kontroler")


func test_no_pause_event_on_pull() -> void:
	GameAPI.start_life({"seed": SEED})  # sprzata pauze po poprzednim tescie (Hourglass.reset)
	var got: Array = []
	var f := func(p: Dictionary) -> void: got.append(p)
	EventBus.pause_changed.connect(f)
	for bag: Array in [MISS, BLOOD, SKULL, SURVIVOR, VISIT]:
		_trace(bag, 1)
		assert_eq(Hourglass.pause_reasons(), [] as Array[StringName])
	EventBus.pause_changed.disconnect(f)
	assert_eq(got, [], "zadnego pause_changed")


func test_skip_anim_flag_in_snapshot() -> void:
	GameAPI.start_life({"seed": SEED})
	assert_eq(Run.snapshot()["reels"]["skip_anim"], false, "baza: animacje graja")
	assert_true(Run.effects.apply_effect({"type": "flag_set", "flag": "reels_skip_anim", "value": true}, &"perk:test"))
	assert_eq(Run.snapshot()["reels"]["skip_anim"], true)
