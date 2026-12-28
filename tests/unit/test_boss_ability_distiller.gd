extends GutTest
# Glowny destylator (boss 5): zapowiedz lyku, komora albo Dusze, zakrztuszenie, pelna kolba, rozbicie i leczenie.
# Wiekszosc na podstawionym ctx; na koncu ten sam skrypt na prawdziwym ctx w walce.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Ability := preload("res://scripts/systems/boss_abilities/distiller.gd")
const Ctx := preload("res://scripts/systems/boss_abilities/_ctx.gd")
const HP := 1000.0
const DT := 0.05
const TEXT_END := "_key"

var ab: RefCounted = null
var cfg: Dictionary = {}
var hp: float = HP
var souls: int = 0
var speed: float = 1.0
var spins: bool = false
var held: bool = false
var rooms: Array = []
var fired: Array = []
var told: Array = []
var canceled: Array = []


func before_each() -> void:
	cfg = DB.boss_ability("distiller").duplicate(true)
	hp = HP
	souls = 100
	speed = 1.0
	spins = false
	held = false
	fired = []
	told = []
	canceled = []
	rooms = [_room(0, "bolt", 2, 5), _room(1, "mark", 5, 6), _room(2, "repair", 6, 12)]
	ab = _make()


func after_each() -> void:
	ab = null


func _room(i: int, id: String, have: int, need: int) -> Dictionary:
	return {"index": i, "id": id, "have": have, "need": need, "ready": false}


func _make() -> RefCounted:
	var out: RefCounted = Ability.new()
	out.call(&"setup", {
		"boss_hp": func() -> float: return hp, "boss_hp_max": func() -> float: return HP,
		"heal_boss": _heal, "set_boss_speed_mult": _speed, "take_souls": _take, "drain_chamber": _drain,
		"chambers": func() -> Array: return rooms, "souls": func() -> int: return souls,
		"cancel_announce": func(what: String) -> void: canceled.append(what),
		"can_spin": func() -> bool: return spins, "hold": _hold.bind(true), "unhold": _hold.bind(false),
		"emit": func(e: String, d: Dictionary) -> void: fired.append({"e": e}.merged(d)),
		"announce": func(k: String, a: Dictionary, s: float) -> void: told.append({"k": k, "a": a, "s": s}),
	}, cfg)
	return out


func _hold(on: bool) -> bool:
	var was := held
	held = on
	return was != on


func _heal(n: float) -> float:
	var before := hp
	hp = minf(HP, hp + n)
	return hp - before


func _speed(m: float, _s: float) -> bool:
	speed = m
	return true


func _take(n: int) -> int:
	var t := mini(n, souls)
	souls -= t
	return t


func _drain(i: int) -> int:
	var had := int(rooms[i]["have"])
	rooms[i]["have"] = 0
	return had


func _run(s: float) -> void:
	for i in roundi(s / DT):
		ab.call(&"tick", DT)


func _state() -> Dictionary:
	return ab.call(&"snapshot")


## Do etapu `phase`, najwyzej `max_s` sekund.
func _until(phase: String, max_s: float = 60.0) -> bool:
	for i in roundi(max_s / DT):
		if _state()["phase"] == phase:
			return true
		ab.call(&"tick", DT)
	return false


func _hurt(n: float) -> void:
	hp -= n
	ab.call(&"on_hp_changed", hp, HP)


func _names() -> Array:
	return fired.map(func(f: Dictionary) -> String: return f["e"])


## Komory od razu wystarczaja na pelna kolbe.
func _to_brew() -> void:
	cfg["flask_max"] = 5
	ab.call(&"on_fight_start")
	assert_true(_until("brew"))


func test_preview_and_texts_exist() -> void:
	var list: Array = ab.call(&"preview")
	assert_eq(list.size(), 5)
	for p: Dictionary in list:
		assert_ne(tr(p["text_key"]), p["text_key"])
		assert_false(tr(p["text_key"]).format(p["args"]).contains("{"), p["text_key"])
	for k: String in cfg:
		if k.ends_with(TEXT_END):
			assert_ne(tr(cfg[k]), cfg[k], k)


func test_target_is_known_before_the_fight() -> void:
	var t: Dictionary = _state()["targets"][0]
	assert_eq(t["id"], "mark", "5/6 jest pelniejsze niz 6/12")
	assert_false(t["locked"])
	assert_eq(_state()["phase"], "idle")


func test_sip_is_announced_before_it_happens() -> void:
	ab.call(&"on_fight_start")
	assert_true(_until("aim"))
	assert_eq(told[0]["k"], cfg["sip_key"])
	assert_almost_eq(float(told[0]["s"]), float(cfg["lead_s"]), 0.001)
	assert_between(float(cfg["lead_s"]), 3.0, 5.0)
	assert_eq(rooms[1]["have"], 5, "zapowiedz jeszcze nic nie zabiera")
	_run(float(cfg["lead_s"]) + DT)
	assert_eq(rooms[1]["have"], 0)
	assert_eq(_state()["flask"], 5)


func test_target_stays_after_the_announcement() -> void:
	ab.call(&"on_fight_start")
	_until("aim")
	rooms[0]["have"] = 5
	assert_eq(_state()["targets"][0]["id"], "mark")
	_run(float(cfg["lead_s"]) + DT)
	assert_eq(rooms[0]["have"], 5)


func test_casting_the_target_makes_him_choke() -> void:
	ab.call(&"on_fight_start")
	_until("aim")
	ab.call(&"on_spell_cast", {"id": "bolt"})
	assert_eq(_state()["phase"], "aim", "inne zaklecie nic nie zmienia")
	ab.call(&"on_spell_cast", {"id": "mark"})
	assert_eq(_state()["phase"], "wait")
	assert_eq(_names(), ["choke"])
	assert_eq(canceled, ["sip"])
	_run(float(cfg["lead_s"]) + DT)
	assert_eq(_state()["flask"], 0)
	assert_eq(rooms[1]["have"], 5, "reszta w komorze zostaje")


func test_fight_stands_while_the_player_can_answer() -> void:
	ab.call(&"on_fight_start")
	assert_true(_until("aim"))
	assert_false(held, "bez Dusz i gotowej komory nie ma na co czekac")
	ab.call(&"on_fight_start")
	spins = true
	assert_true(_until("aim"))
	assert_true(held)
	assert_eq(ab.call(&"hold_action"), {}, "komora niegotowa: bez ekranu odpuszcza")
	rooms[1]["ready"] = true
	assert_eq(ab.call(&"hold_action"), {"id": "battle_cast", "params": {"spell": "mark"}})
	ab.call(&"on_spell_cast", {"id": "mark"})
	assert_false(held)
	assert_eq(_names(), ["choke"])


func test_out_of_souls_ends_the_wait() -> void:
	spins = true
	ab.call(&"on_fight_start")
	_until("aim")
	ab.call(&"on_reels_spun", {})
	assert_true(held)
	spins = false
	ab.call(&"on_reels_spun", {})
	assert_false(held)


func test_no_wait_when_he_drinks_souls() -> void:
	for r: Dictionary in rooms:
		r["have"] = 0
	spins = true
	ab.call(&"on_fight_start")
	_until("aim")
	assert_false(held)


func test_empty_chambers_mean_souls() -> void:
	for r: Dictionary in rooms:
		r["have"] = 0
	ab.call(&"on_fight_start")
	_until("aim")
	assert_eq(told[0]["k"], cfg["sip_souls_key"])
	_run(float(cfg["lead_s"]) + DT)
	assert_eq(souls, 100 - int(cfg["souls_max"]))
	assert_eq(_state()["flask"], floori(float(cfg["souls_max"]) / float(cfg["souls_per_charge"])))


func test_nothing_to_drink() -> void:
	rooms = []
	souls = 0
	ab.call(&"on_fight_start")
	_run(120.0)
	assert_eq(_state()["flask"], 0)
	assert_false(_names().has("heal"))


func test_full_flask_heals_when_ignored() -> void:
	hp = 500.0
	_to_brew()
	assert_eq(told.back()["k"], cfg["brew_key"])
	_run(float(cfg["brew_s"]) + DT)
	assert_almost_eq(hp, 500.0 + HP * float(cfg["heal_pct"]), 0.01)
	assert_eq(_state()["flask"], 0)
	assert_eq(_state()["phase"], "wait")


func test_enough_damage_breaks_the_flask() -> void:
	hp = 500.0
	_to_brew()
	var need := float(_state()["break_need_hp"])
	_hurt(need / 2.0)
	assert_eq(_state()["phase"], "brew")
	assert_almost_eq(float(_state()["break_done_hp"]), need / 2.0, 0.01)
	_hurt(need / 2.0)
	assert_eq(_state()["phase"], "wait")
	assert_true(_names().has("flask_broken"))
	_run(float(cfg["brew_s"]) + DT)
	assert_almost_eq(hp, 500.0 - need, 0.01)


func test_damage_before_the_window_does_not_count() -> void:
	cfg["flask_max"] = 5
	ab.call(&"on_fight_start")
	_hurt(400.0)
	assert_true(_until("brew"))
	assert_eq(_state()["break_done_hp"], 0.0)


func test_flask_slows_him_and_empty_one_does_not() -> void:
	_to_brew()
	assert_almost_eq(speed, 1.0 - float(cfg["slow_full_pct"]), 0.001)
	_hurt(HP / 2.0)
	assert_almost_eq(speed, 1.0, 0.001)


func test_save_round_trip() -> void:
	ab.call(&"on_fight_start")
	_until("aim")
	var data: Dictionary = JSON.parse_string(JSON.stringify(ab.call(&"to_dict")))
	var copy := _make()
	copy.call(&"from_dict", data)
	assert_eq(copy.call(&"snapshot"), _state())


func test_fight_end_stops_everything() -> void:
	ab.call(&"on_fight_start")
	_until("aim")
	ab.call(&"on_fight_end", true)
	fired = []
	_run(60.0)
	assert_eq(fired, [])
	assert_eq(_state()["phase"], "idle")


## Prawdziwe komory, zycie bossa i zaklecie z automatu (ctx huba, bez PhaseSystem).
func test_on_real_ctx() -> void:
	Flow.start({"phase.boss.mini_hp": 100000}, [[{"kind": "horde", "count": 1}], [{"kind": "horde", "count": 1}]])
	assert_true(Flow.until(PhaseSystem.HORDE))
	var ctx := Ctx.new()
	ctx.boss = "distiller"
	ctx.live = true
	ab = Ability.new()
	ab.call(&"setup", ctx.to_dict(), cfg)
	var forward := func(p: Dictionary) -> void: ab.call(&"on_spell_cast", p)  # robi to hub
	EventBus.spell_cast.connect(forward)
	Run.battle.meters = {"mark": 5}
	ab.call(&"on_fight_start")
	assert_true(_until("aim"))
	assert_eq(ctx.to_json()["announced"]["ability"], "sip")
	_run(float(cfg["lead_s"]) + DT)
	assert_eq(int(Run.battle.meters.get("mark", 0)), 0)
	assert_eq(_state()["flask"], 5)
	assert_lt(ctx.speed_mult, 1.0)
	# drugi lyk: komora dopelniona kreceniem rzuca sama i boss sie krztusi
	DB.balance.override("battle_reels.symbols", [{"id": "mark", "weight": 1, "spell": "mark"}])
	Run.battle.meters = {"mark": 5}
	Run.blood = 1000
	assert_true(_until("aim"))
	assert_true(Flow.act(&"battle_pull"))
	assert_eq(_state()["phase"], "wait")
	assert_eq(_state()["flask"], 5)
	EventBus.spell_cast.disconnect(forward)
	ab.call(&"on_fight_end", true)
	ctx.clear()
	Flow.stop()


## Pelna gra: hub, prawdziwe ciosy i leczenie, zapis stanu w snapshot().
func test_in_the_real_fight() -> void:
	var before := DB.bosses.duplicate(true)
	DB.bosses = DB.bosses.filter(func(b: Dictionary) -> bool:
		return b["pool"] != "random" or b["id"] == "distiller")
	Flow.start({"phase.boss.main_hp": 100000, "phase.boss.mini_hp": 100000,
		"boss_abilities.distiller.flask_max": 5}, [[{"kind": "horde", "count": 1}], [{"kind": "horde", "count": 1}]])
	DB.bosses = before
	assert_true(Flow.until(PhaseSystem.HORDE))
	var now := _game()
	assert_eq(now.get("id", ""), "distiller")
	if now.get("id", "") != "distiller":
		Flow.stop()
		return
	assert_eq((now["preview"] as Array).size(), 5)
	Run.battle.meters = {"mark": 5}
	assert_true(_game_until("aim"))
	assert_eq(_game()["announced"]["ability"], "sip")
	assert_true(_game_until("brew"))
	assert_lt(float(_game()["speed_mult"]), 1.0)
	var boss: VictimSystem.VictimInst = Run.phase.ability.ctx.victim()
	boss.hp = boss.hp_max / 2.0
	var low := boss.hp
	Run.phase.ability.script_obj.set(&"last_hp", low)
	assert_true(_game_until("wait"))
	assert_gt(boss.hp, low)
	Flow.stop()


func _game() -> Dictionary:
	return GameAPI.snapshot()["run"]["phase"]["boss"]["ability"]


func _game_until(phase: String) -> bool:
	for i in DB.balance.s_to_ticks(60.0):
		if Run.phase.ability.to_json()["state"]["phase"] == phase:
			return true
		GameAPI.advance(1)
	return false
