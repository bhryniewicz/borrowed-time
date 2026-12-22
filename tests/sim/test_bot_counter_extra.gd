extends GutTest
# Q-294 / Q-295 (b): klucze economy botow dla nowych pozycji Lady (floor_slot, bloodletting,
# fill_slots) – domyslnie wylaczone; wlaczane profilem albo nadpisaniem
# w pamieci sim_bot.economy.<klucz> (--override). Tylko akcje z available_actions().

const BLOODY := "res://scripts/sim/bots/bot_bloody.gd"
const RICH_BLOOD := 100000
const RICH_SAND_S := 5000.0
const PLAY_S := 60.0
const BLOODLETTING_CAP := 2


func before_each() -> void:
	EventBus.disable_log()
	if Run.demon != null:
		Run.demon.clear()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func _bot() -> BotBase:
	return (load(BLOODY) as GDScript).new(1) as BotBase


func _rich_life() -> void:
	DB.balance.override("counter.shelf_size", 99)  # cala pula na polce
	GameAPI.start_life({"seed": 7})
	Hourglass.add_sand(DB.balance.s_to_ticks(RICH_SAND_S), &"debug")
	Run.blood = RICH_BLOOD


## Jak runner: advance(1 s) + kroki bota (bez kopert i drzewka – szybciej).
func _play(bot: BotBase, seconds: float) -> void:
	var step := DB.balance.s_to_ticks(1.0)
	for i in int(seconds):
		if not Run.is_alive:
			return
		GameAPI.advance(step)
		if Run.is_alive:
			bot.years_step()
			bot.step()
			bot.economy_step()
			bot.schematic_step()


func _uses(item: StringName) -> int:
	return int(Run.counter.uses.get(item, 0))


func test_keys_off_by_default() -> void:
	var bot := _bot()
	for k: String in ["floor_slot", "bloodletting", "fill_slots"]:
		assert_false(bot.economy().has(k), "klucz %s domyslnie wylaczony" % k)
	_rich_life()
	_play(bot, PLAY_S)
	assert_eq(_uses(&"floor_slot"), 0)
	assert_eq(_uses(&"bloodletting"), 0)


func test_override_enables_floor_slot_bloodletting_and_fill() -> void:
	DB.balance.override("sim_bot.economy.floor_slot", true)
	DB.balance.override("sim_bot.economy.bloodletting", BLOODLETTING_CAP)
	DB.balance.override("sim_bot.economy.fill_slots", ["sand_cage"])
	var bot := _bot()
	assert_true(bot.economy().has("floor_slot"))
	var prof: Dictionary = (bot.get(&"params") as Dictionary).get("economy", {})
	for k: Variant in prof:
		assert_true(bot.economy().has(k), "nadpisanie nakladane na polityke profilu (%s)" % k)
	_rich_life()
	Run.schematics.grant(&"sand_cage", ReelSystem.SOURCE_WIN)  # 21.12.2026: schemat tylko z bonusu automatu
	var start_slots := Run.slots_total
	_play(bot, PLAY_S)
	assert_gt(_uses(&"floor_slot"), 0, "+1 SLOT kupiony")
	assert_gt(Run.slots_total, start_slots)
	assert_eq(_uses(&"bloodletting"), BLOODLETTING_CAP, "Upust do limitu z klucza")
	assert_gt(Run.machines.instances.size(), start_slots, "bot stawia Maszyny na nowych miejscach")


func test_floor_slot_cap_number() -> void:
	DB.balance.override("sim_bot.economy.floor_slot", 1)
	var bot := _bot()
	_rich_life()
	_play(bot, PLAY_S)
	assert_eq(_uses(&"floor_slot"), 1)
