extends GutTest
# Potrojna Siodemka (boss_abilities/triple_seven.gd) na prawdziwym hubie: wynik widac przed skutkiem, szanse = pokazane,
# Dusze wydane na automat bojowy uniewazniaja zly wynik, a kazde przebicie drozeje.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const BOSS := "triple_seven"
const HP := 100000
const ROLLS := 10000
const SOULS := 500
const COINS := 100

var rec: RefCounted = null
var cfg: Dictionary = {}


func before_each() -> void:
	rec = Recorder.new(["boss_ability_announced", "boss_ability_fired", "machine_disrupted", "currency_changed"])


func after_each() -> void:
	rec.call(&"stop")
	GameAPI.clock_ui = false
	Flow.stop()


## Przed PLAY: na koncu pietra stoi Potrojna Siodemka.
func _start(overrides: Dictionary = {}) -> void:
	Flow.start(overrides, [[{"kind": "horde", "count": 1}], [{"kind": "wave", "count": 1}]])
	Run.phase.bosses.floor_id = BOSS
	Run.phase.ability.prepare(Run.phase.ability_boss())


## Walka, w ktorej automat bossa zawsze daje `result` ("" = szanse z danych).
func _fight(result: String = "", overrides: Dictionary = {}) -> void:
	var o := {"phase.boss.mini_hp": HP, "phase.floor_time_s.min": 600, "phase.floor_time_s.max": 600,
		"battle_reels.fuel": "souls", "battle_reels.cost_souls": 5}
	if result != "":
		for r: String in ["coins", "hammer", "jackpot"]:
			o["boss_abilities.%s.odds.%s" % [BOSS, r]] = 1.0 if r == result else 0.0
	_start(o.merged(overrides, true))
	cfg = DB.boss_ability(BOSS)
	assert_true(Flow.until(PhaseSystem.HORDE))


func _wait(seconds: float) -> void:
	GameAPI.advance(DB.balance.s_to_ticks(seconds))


func _to_result() -> void:
	_wait(float(cfg["first_s"]) + 0.1)


func _to_effect() -> void:
	_wait(float(cfg["lead_s"]) + 0.1)


func _state() -> Dictionary:
	return GameAPI.snapshot()["run"]["phase"]["boss"]["ability"]["state"]


func _fired(ability: String) -> Array:
	return (rec.call(&"of", "boss_ability_fired") as Array).filter(
		func(p: Dictionary) -> bool: return p["ability"] == ability)


func _pull(times: int = 1) -> void:
	for _i in times:
		assert_true(Flow.act(&"battle_pull"))


func test_odds_sum_and_preview_before_play() -> void:
	_start()
	assert_false(Run.phase.is_fighting())
	cfg = DB.boss_ability(BOSS)
	var sum := 0.0
	for r: String in cfg["odds"]:
		sum += float(cfg["odds"][r])
	assert_almost_eq(sum, 1.0, 0.0001)
	assert_lt(float(cfg["lead_s"]), float(cfg["every_s"]))
	var list: Array = GameAPI.snapshot()["run"]["phase"]["boss"]["ability"]["preview"]
	assert_eq(list.size(), 5)
	assert_eq(list.slice(1, 4).map(func(p: Dictionary) -> int: return p["args"]["chance"]), [40, 35, 25])
	for p: Dictionary in list:
		assert_eq(tr(p["text_key"]).format(p["args"]).find("{"), -1, str(p["text_key"]))


func test_rolls_match_shown_odds() -> void:
	_fight()
	var ability: RefCounted = Run.phase.ability.script_obj
	Rng.set_seed(42)
	var hits := {"coins": 0, "hammer": 0, "jackpot": 0}
	for _i in ROLLS:
		ability.call(&"_spin")
		hits[ability.get(&"result")] += 1
	for r: String in hits:
		assert_almost_eq(hits[r] / float(ROLLS), float(cfg["odds"][r]), 0.015, r)


func test_coins_shown_then_taken() -> void:
	_fight("coins")
	Run.blood = COINS
	_to_result()
	var s := _state()
	assert_eq([s["phase"], s["result"], s["coins"]], ["shown", "coins", 25])
	assert_eq(Run.blood, COINS, "przed skutkiem nic nie znika")
	assert_eq(rec.call(&"of", "boss_ability_announced")[0]["lead_s"], float(cfg["lead_s"]))
	_to_effect()
	assert_eq(_fired("coins")[0]["coins"], 25)
	assert_eq(_state()["last"], {"result": "coins", "outcome": "hit"})
	assert_eq(_state()["phase"], "wait")


func test_coins_capped_and_empty_pockets() -> void:
	_fight("coins")
	Run.blood = COINS * 10
	_to_result()
	assert_eq(_state()["coins"], int(cfg["coins_max"]))
	Run.blood = 0
	_to_effect()
	assert_eq(_fired("coins")[0]["coins"], 0)
	assert_eq(_state()["last"]["outcome"], "fizzled")


func test_hammer_stops_marked_machine() -> void:
	_fight("hammer")
	_to_result()
	var best := -1
	for m: Dictionary in Run.phase.ability.ctx.machines():
		best = maxi(best, m["cost"])
	var id: int = _state()["targets"][0]
	assert_eq(DB.machine(Run.machines.get_inst(id).def_id).cost_blood
		+ DB.machine(Run.machines.get_inst(id).def_id).cost_souls, best)
	assert_false(MachineSystem.Reach.is_disabled(Run.machines.get_inst(id)))
	_to_effect()
	assert_true(MachineSystem.Reach.is_disabled(Run.machines.get_inst(id)))
	_wait(float(cfg["hammer_s"]))
	assert_false(MachineSystem.Reach.is_disabled(Run.machines.get_inst(id)))


func test_jackpot_hurts_boss_and_cannot_be_raised() -> void:
	_fight("jackpot")
	Run.souls = SOULS
	_to_result()
	assert_false(_state()["raise"]["can"])
	_pull(4)
	assert_eq(_state()["result"], "jackpot")
	_to_effect()
	assert_eq(Run.phase.ability.ctx.taken_mult, float(cfg["jackpot_mult"]))
	_wait(float(cfg["jackpot_s"]))
	assert_eq(Run.phase.ability.ctx.taken_mult, 1.0)


func test_raise_cancels_and_gets_dearer() -> void:
	_fight("hammer")
	GameAPI.clock_ui = true
	Run.souls = SOULS
	_pull(3)
	_to_result()
	assert_eq(_state()["raise"], {"need": 10, "paid": 0, "can": true, "count": 0}, "wczesniejsze krecenia sie nie licza")
	_pull()
	assert_eq(_state()["raise"]["paid"], 5)
	_pull()
	assert_eq(_state()["phase"], "wait")
	assert_eq(_state()["last"], {"result": "hammer", "outcome": "canceled"})
	assert_eq(_state()["raise"]["need"], 15)
	_to_effect()
	assert_eq(_fired("hammer").size(), 0)
	assert_eq(_fired("raised").size(), 1)
	_wait(float(cfg["every_s"]) - float(cfg["lead_s"]))
	assert_eq(_state()["phase"], "shown")
	_pull(2)
	assert_eq(_state()["phase"], "shown")
	_pull()
	assert_eq(_state()["raise"]["need"], 20)
	_wait(float(cfg["every_s"]))
	_pull(4)
	assert_eq(_state()["raise"]["need"], int(cfg["raise_max"]))


## Z ekranem: zly wynik zatrzymuje zegar, bossa i Maszyny, dopoki gracz nie przebije.
func test_fight_stands_until_raised() -> void:
	_fight("hammer")
	GameAPI.clock_ui = true
	Run.souls = SOULS
	_to_result()
	assert_true(_held())
	var before := [Run.sand_ticks, Run.life_time_ticks, Run.phase.boss_hp, _state()["effect_in_s"]]
	_wait(120.0)
	assert_eq([Run.sand_ticks, Run.life_time_ticks, Run.phase.boss_hp, _state()["effect_in_s"]], before)
	_pull()
	assert_true(_held(), "polowa przebicia")
	_pull()
	assert_false(_held())
	assert_eq(_state()["last"], {"result": "hammer", "outcome": "canceled"})
	_wait(1.0)
	assert_lt(Run.sand_ticks, before[0])


func test_pass_lets_the_result_happen() -> void:
	_fight("hammer")
	GameAPI.clock_ui = true
	Run.souls = SOULS
	assert_false(Flow.act(&"boss_pass"), "poza postojem nie ma takiej akcji")
	_to_result()
	assert_true(Flow.act(&"boss_pass"))
	assert_false(_held())
	assert_almost_eq(float(_state()["effect_in_s"]), float(cfg["lead_s"]), 0.11)
	_to_effect()
	assert_eq(_fired("hammer").size(), 1)
	assert_eq(Run.souls, SOULS)


func test_no_wait_without_a_choice() -> void:
	_fight("hammer")
	GameAPI.clock_ui = true
	Run.souls = int(cfg["raise_cost"]) - 1
	_to_result()
	assert_false(_held(), "nie stac na przebicie")
	_fight("jackpot")
	Run.souls = SOULS
	_to_result()
	assert_false(_held(), "trzy siodemki sa na korzysc gracza")


func test_kill_in_the_wait_ends_it() -> void:
	_fight("hammer")
	GameAPI.clock_ui = true
	Run.souls = SOULS
	_to_result()
	assert_true(_held())
	Run.traps.hurt(Run.phase.ability.ctx.victim(), HP * 2.0, Run.machines.instances[0], &"single")
	assert_false(_held())


## Bez ekranu (boty): przebija od razu tymi samymi akcjami, gra nie wisi.
func test_headless_raises_by_itself() -> void:
	_fight("hammer")
	Run.souls = SOULS
	_to_result()
	_wait(0.5)
	assert_false(_held())
	assert_eq(_fired("raised").size(), 1)
	assert_eq(Run.souls, SOULS - int(cfg["raise_cost"]))


func _held() -> bool:
	return bool(GameAPI.snapshot()["run"]["phase"]["boss"]["ability"]["held"])


func test_save_keeps_shown_result() -> void:
	_fight("hammer")
	GameAPI.clock_ui = true
	Run.souls = SOULS
	_to_result()
	_pull()
	var before := JSON.stringify(Run.snapshot())
	var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
	assert_eq(JSON.stringify(Run.snapshot()), before)
	rec.call(&"clear")
	_pull()
	assert_eq(_fired("raised").size(), 1, "przebicie dziala po wczytaniu, dokladnie raz")


func test_kill_ends_ability() -> void:
	_fight("hammer")
	_to_result()
	Run.traps.hurt(Run.phase.ability.ctx.victim(), HP * 2.0, Run.machines.instances[0], &"single")
	assert_eq(Run.phase.bosses_killed, 1)
	rec.call(&"clear")
	_wait(1.0)
	assert_eq(_fired("hammer").size(), 0)
