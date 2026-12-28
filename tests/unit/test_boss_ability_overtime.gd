extends GutTest
# Pan Nadgodzina (boss_abilities/overtime.gd): wskazowka zabiera czas, obrazenia zmniejszaja ugryzienie, postoj bossa
# zatrzymuje wskazowke, wahadlo na zmiane przyspiesza i zwalnia. Prawdziwy hub i sala.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const DATA := "res://data/boss_abilities/overtime.json"
const BOSS := "overtime"
const HP := 100000

var rec: RefCounted = null
var cfg: Dictionary = {}


func before_each() -> void:
	cfg = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	rec = Recorder.new(["boss_ability_announced", "boss_ability_fired", "sand_removed"])


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


func _start(overrides: Dictionary = {}) -> void:
	var plans := [[{"kind": "horde", "count": 1}], [{"kind": "wave", "count": 1}]]
	Flow.start({"phase.paths.enabled": true, "phase.boss.mini_hp": HP, "phase.floor_time_s.min": 600,
		"phase.floor_time_s.max": 600}.merged(overrides, true), plans)
	Run.phase.bosses.floor_id = BOSS
	Run.phase.ability.prepare(Run.phase.ability_boss())


## Walka, w ktorej boss wszedl juz na sale i wskazowka ruszyla.
func _fight(overrides: Dictionary = {}) -> void:
	_start(overrides)
	assert_true(Flow.until(PhaseSystem.HORDE))
	for i in 400:
		GameAPI.advance(1)
		if not _state()["held"]:
			return
	fail_test("boss nie wszedl na sale")


func _wait(seconds: float) -> void:
	GameAPI.advance(DB.balance.s_to_ticks(seconds))


func _json() -> Dictionary:
	return GameAPI.snapshot()["run"]["phase"]["boss"]["ability"]


func _state() -> Dictionary:
	return _json()["state"]


func _boss() -> VictimSystem.VictimInst:
	return Run.phase.ability.ctx.victim()


func _hit(part: float) -> void:
	Run.traps.hurt(_boss(), HP * part, Run.machines.instances[0], &"single")


func _hold(seconds: float) -> void:
	_boss().held_until = Run.life_time_ticks + DB.balance.s_to_ticks(seconds)


func _named(ev: String, ability: String) -> Array:
	return (rec.call(&"of", ev) as Array).filter(func(p: Dictionary) -> bool: return p["ability"] == ability)


func _stolen() -> float:
	var out := 0.0
	for p: Dictionary in rec.call(&"of", "sand_removed"):
		if p["source"] == "boss_ability":
			out += float(p["amount_s"])
	return out


func test_preview_before_play() -> void:
	_start()
	var j := _json()
	assert_eq(j["id"], BOSS)
	assert_eq((j["preview"] as Array).size(), 3)
	assert_eq(float(j["preview"][0]["args"]["s"]), cfg["bite_s"])
	assert_eq(float(j["preview"][0]["args"]["cap"]), cfg["cap_s"])
	for row: Dictionary in j["preview"]:
		assert_ne(tr(row["text_key"]), row["text_key"])
		assert_false(tr(row["text_key"]).format(row["args"]).contains("{"), "wszystkie pola tekstu maja liczby")
		assert_false(tr(row["text_key"]).format(row["args"]).contains(".0"), "liczby calkowite bez .0")


func test_bite_is_announced_then_steals_full() -> void:
	_fight()
	_wait(float(cfg["every_s"]) - 0.2)
	assert_eq(_stolen(), 0.0)
	var told := _named("boss_ability_announced", "bite")
	assert_eq(told.size(), 1)
	assert_almost_eq(float(told[0]["lead_s"]), float(cfg["lead_s"]), 0.11)
	assert_false(tr(told[0]["text_key"]).format(told[0]["args"]).contains("{"))
	assert_eq(_state()["phase"], "bite_warning")
	assert_eq(_state()["next"], "bite")
	_wait(0.4)
	assert_eq(_stolen(), float(cfg["bite_s"]))
	assert_eq(_named("boss_ability_fired", "bite")[0]["lost_s"], float(cfg["bite_s"]))
	assert_lt(float(_state()["hand"]), 0.1)


func test_damage_shrinks_next_bite_only() -> void:
	_fight()
	_hit(float(cfg["step_pct"]) * 2.5)
	var less := float(cfg["bite_s"]) - 2.0 * float(cfg["step_s"])
	assert_almost_eq(float(_state()["bite_s"]), less, 0.001)
	_wait(float(cfg["every_s"]) + 0.2)
	assert_almost_eq(_stolen(), less, 0.001)
	assert_eq(_state()["bite_s"], float(cfg["bite_s"]), "obrazenia licza sie od poprzedniego bicia")


func test_heavy_damage_cancels_bite() -> void:
	_fight({"boss_abilities.overtime.step_s": 5})
	_hit(0.9)
	_wait(float(cfg["every_s"]) + 0.2)
	assert_eq(_stolen(), 0.0)
	assert_eq(_named("boss_ability_fired", "bite").size(), 1)


func test_held_boss_stops_the_hand_and_warning_repeats() -> void:
	_fight()
	_wait(float(cfg["every_s"]) - float(cfg["lead_s"]) + 0.5)
	assert_eq(_named("boss_ability_announced", "bite").size(), 1)
	var before := float(_state()["bite_in_s"])
	_hold(8.0)
	_wait(7.5)
	assert_eq(_state()["phase"], "held")
	assert_almost_eq(float(_state()["bite_in_s"]), before, 0.11)
	assert_eq(_stolen(), 0.0)
	_wait(1.0)
	assert_eq(_named("boss_ability_announced", "bite").size(), 2)
	_wait(float(cfg["lead_s"]))
	assert_eq(_stolen(), float(cfg["bite_s"]))


func test_pendulum_alternates_and_is_announced() -> void:
	_fight()
	var base := PhaseSystem.RoomLayout.speed_of(_boss())
	for i in 2:
		var s: Dictionary = cfg["swings"][i]
		assert_eq(_state()["swing"], s["ability"])
		_wait(float(cfg["swing_at_s"]) - 0.2)
		assert_eq(_named("boss_ability_announced", s["ability"]).size(), 1)
		assert_eq(_named("boss_ability_fired", s["ability"]).size(), 0)
		_wait(0.4)
		assert_eq(_named("boss_ability_fired", s["ability"]).size(), 1)
		assert_almost_eq(_boss().speed, base * float(s["mult"]), 0.001)
		_wait(float(s["s"]) + 0.2)
		assert_almost_eq(_boss().speed, base, 0.001)
		_wait(float(cfg["every_s"]) - float(cfg["swing_at_s"]) - float(s["s"]) - 0.4)


func test_cap_ends_bites() -> void:
	_fight({"boss_abilities.overtime.cap_s": 45})
	_wait(float(cfg["every_s"]) * 4.0)
	assert_eq(_stolen(), 45.0)
	assert_eq(_named("boss_ability_announced", "bite").size(), 2)
	assert_eq(_state()["bite_s"], 0.0)


func test_bite_never_empties_the_clock() -> void:
	_fight()
	var least := float(cfg["min_left_s"])
	Hourglass.set_sand(DB.balance.s_to_ticks(float(cfg["every_s"]) + least + 5.0), &"test")
	_wait(float(cfg["every_s"]) - 0.5)
	assert_between(float(_state()["bite_s"]), 0.1, float(cfg["bite_s"]) - 1.0, "zapowiedz mowi prawde")
	_wait(1.0)
	assert_true(Run.is_alive)
	assert_eq(_named("boss_ability_fired", "bite").size(), 1)
	assert_almost_eq(Hourglass.sand_s(), least, 0.6)


func test_every_effect_has_its_own_warning_window() -> void:
	assert_between(float(cfg["lead_s"]), 3.0, 5.0)
	assert_lte(float(cfg["lead_s"]), float(cfg["swing_at_s"]))
	assert_lte(float(cfg["swing_at_s"]) + float(cfg["lead_s"]), float(cfg["every_s"]))


func test_state_round_trip_through_json() -> void:
	_fight()
	_wait(8.0)
	_hit(0.15)
	var script: RefCounted = Run.phase.ability.script_obj
	var saved: Dictionary = JSON.parse_string(JSON.stringify(script.call(&"to_dict")))
	var copy: RefCounted = (script.get_script() as GDScript).new()
	copy.call(&"setup", script.get(&"ctx"), cfg)
	copy.call(&"from_dict", saved)
	assert_eq(JSON.stringify(copy.call(&"snapshot")), JSON.stringify(script.call(&"snapshot")))
	assert_eq(JSON.stringify(copy.call(&"to_dict")), JSON.stringify(script.call(&"to_dict")))
