extends GutTest
# Poziomy perkow: dane (PerkDef.levels), efekty wg poziomu, awans, zapis zycia.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Levels := preload("res://scripts/systems/perk_levels.gd")
const Gift := PhaseSystem.Encounter.Gift
const HANDS: StringName = &"careful_hands"
const SRC: StringName = &"jackpot"

var rec: RefCounted


func before_each() -> void:
	rec = Recorder.new(["perk_leveled"])


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


func _start(perks: Array = [], levels: Dictionary = {}) -> void:
	Flow.start({}, Flow.PLANS, Flow.SEED, {"perks": perks, "perk_levels": levels})


## Perk tylko do testu: wchodzi do DB na czas testu.
func _def(effects: Array[Dictionary], levels: Dictionary, args: Dictionary) -> PerkDef:
	var d := PerkDef.new()
	d.id = &"test_perk"
	d.name_key = "PERK_CAREFUL_HANDS_NAME"
	d.desc_key = "PERK_CAREFUL_HANDS_DESC"
	d.effects = effects
	d.levels = levels
	d.desc_args = args
	return d


func test_pool_perks_have_levels_and_show_every_number() -> void:
	assert_eq(Levels.validate(), [] as Array[String])
	for id: String in DB.balance.get_value("phase.reward.pool"):
		var def := DB.perk(StringName(id)) as PerkDef
		assert_gt(def.max_level(), 1, id)
		assert_eq(def.at_level(1).effects, def.effects, "poziom 1 = wartosci z effects")
		for n in range(2, def.max_level() + 1):
			assert_ne(Levels.args_at(def, n), Levels.args_at(def, n - 1), "%s poziom %d widac w opisie" % [id, n])
	assert_eq((DB.perk(HANDS) as PerkDef).effects[0]["value"], 0.5, "kopia poziomu nie psuje definicji")


func test_validate_catches_bad_levels() -> void:
	var eff: Array[Dictionary] = [{"type": "stat_mod", "stat": "salvage_scrap", "op": "add", "value": 1}]
	var args := {"n": ["@effects.0.value", "int"]}
	assert_eq(_def(eff, {"effects.0.value": [1, 2]}, args)._validate().size(), 0)
	for bad: Dictionary in [{"effects.0.value": [2, 3]}, {"effects.0.value": [1]}, {"effects.0.nope": [1, 2]},
			{"effects.0.value": [1, "x"]}, {"effects.0.value": [1, 1]}, {"icon_id": [1, 2]}]:
		assert_gt(_def(eff, bad, args)._validate().size(), 0, str(bad))
	assert_gt(_def(eff, {"effects.0.value": [1, 2]}, {})._validate().size(), 0, "liczby nie ma w opisie")
	var once: Array[Dictionary] = [{"type": "battle_slot_unlock", "value": 1}]
	assert_gt(_def(once, {"effects.0.value": [1, 2]}, args)._validate().size(), 0, "typ bez awansu")


func test_advance_gives_then_raises_to_the_top() -> void:
	_start()
	var base := Run.effects.stat(&"salvage_scrap")
	var rows: Array = (DB.perk(HANDS) as PerkDef).levels["effects.1.value"]
	assert_eq(Run.perk_level(HANDS), 0)
	for n in range(1, rows.size() + 1):
		var r := Levels.advance(HANDS, SRC)
		assert_eq([r["level_from"], r["level_to"], r["kind"]], [n - 1, n, "new" if n == 1 else "upgrade"])
		assert_eq(Run.effects.stat(&"salvage_scrap"), base + float(rows[n - 1]), "poziom zastepuje poprzedni")
	assert_false(Levels.can_upgrade(HANDS))
	assert_eq(Levels.advance(HANDS, SRC)["level_to"], rows.size(), "maksimum bez zmian")
	assert_eq(Run.perks, [HANDS] as Array[StringName])
	assert_eq(rec.call(&"of", "perk_leveled").size(), rows.size())
	assert_eq(rec.call(&"of", "perk_leveled")[0]["source"], "jackpot")
	assert_eq(GameAPI.snapshot()["run"]["perk_levels"], {"careful_hands": rows.size()})


func test_one_off_effect_gives_only_the_difference() -> void:
	_start()
	for n in [1, 2, 3]:
		Levels.advance(&"quartz_seed", SRC)
		assert_eq(Run.crystal_count(&"quartz"), n)


func test_start_with_levels() -> void:
	_start(["careful_hands", "quartz_seed"], {"careful_hands": 3, "quartz_seed": 2})
	assert_eq(Run.effects.stat(&"salvage_currency_pct"), 1.0)
	assert_eq(Run.crystal_count(&"quartz"), 2)


func test_used_rescue_and_hook_stay_used() -> void:
	var eff: Array[Dictionary] = [{"type": "extra_life_minute_once", "value": 10},
		{"type": "event_hook", "event": "wave_started", "first_per": "wave", "effect": {"type": "add_scrap", "value": 1}}]
	var def := _def(eff, {"effects.0.value": [10, 20], "effects.1.effect.value": [1, 5]},
		{"s": ["@effects.0.value", "mmss"], "n": ["@effects.1.effect.value", "int"]})
	assert_eq(def._validate().size(), 0)
	_start()
	var perks: Dictionary = DB.defs[&"perks"]
	perks[def.id] = def
	Levels.advance(def.id, SRC)
	Run.effects.take_rescue()
	Run.effects.hooks[0]["seen"]["1"] = true
	Levels.advance(def.id, SRC)
	perks.erase(def.id)
	assert_eq(Run.effects.rescues.size(), 1)
	assert_eq([Run.effects.rescues[0]["used"], Run.effects.rescues[0]["value_s"]], [true, 20.0])
	assert_eq(Run.effects.hooks.size(), 1)
	assert_eq(Run.effects.hooks[0]["seen"], {"1": true})
	assert_eq(Run.effects.hooks[0]["effect"]["value"], 5)


func test_blocked_perk_waits_with_upgrade() -> void:
	_start(["careful_hands"])
	Run.years_sys.blocks.append({"offer": {"id": "x", "kind": "block_perk", "perk": "careful_hands"},
		"stash": PerkBlock.block(HANDS)})
	assert_false(Levels.can_upgrade(HANDS))
	assert_eq(Levels.upgradable(), [] as Array[StringName])
	PerkBlock.restore(Run.years_sys.blocks.pop_back()["stash"])
	assert_true(Levels.can_upgrade(HANDS))


func test_levels_survive_a_save() -> void:
	_start(["chalk_outline"])
	Levels.advance(HANDS, SRC)
	Levels.advance(HANDS, SRC)
	var pct := Run.effects.stat(&"salvage_currency_pct")
	var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
	assert_eq([Run.perk_level(HANDS), Run.perk_level(&"chalk_outline")], [2, 1])
	assert_eq(Run.effects.stat(&"salvage_currency_pct"), pct)
	Levels.advance(HANDS, SRC)
	assert_eq(Run.effects.stat(&"salvage_currency_pct"), 1.0, "awans po wczytaniu zastepuje stary poziom")


## Mentor (Dar) podnosi posiadany perk; perk na maksimum pomija; nic do podniesienia = nowy perk (test_encounters).
func test_mentor_raises_an_owned_perk() -> void:
	_start(["careful_hands", "chalk_outline"], {"chalk_outline": 2})
	DB.balance.override("phase.reward.max_perks", 1)
	var all: Array = DB.balance.get_value(Gift.PATH + "variants")
	DB.balance.override(Gift.PATH + "variants", all.filter(func(v: Dictionary) -> bool: return v["id"] == "mentor"))
	for n in [2, 3]:
		var data := Gift.draw()
		var r: Dictionary = data["reward"]
		assert_eq([r["kind"], r["perk"], r["level_from"], r["level_to"]], ["perk", "careful_hands", n - 1, n])
		assert_eq(Gift.decide(data, {})["level_to"], n)
		assert_eq(Run.perk_level(HANDS), n)
	assert_eq(Run.perks.size(), 2, "bez nowego perka")
	assert_eq(rec.call(&"of", "perk_leveled")[0]["source"], "gift")
