extends GutTest
# Zaplata za fale (phase.wave_pay) zamiast lupu z Maszyn (phase.machine_loot false).

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	rec = Recorder.new(["wave_paid", "currency_changed", "victim_died", "victim_spared", "life_ended"])


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


func _sum(keys: Array) -> Dictionary:
	var out := {}
	for key: String in keys:
		var row: Dictionary = DB.balance.get_value("phase.wave_pay.%s" % key)
		for cur: String in row:
			out[cur] = int(out.get(cur, 0)) + int(row[cur])
	return out


func test_wave_and_horde_pay_from_data() -> void:
	Flow.start()
	assert_eq(Run.phase.to_json()["last_pay"], {})
	assert_true(Flow.until(PhaseSystem.HORDE_READY))
	assert_eq(Run.phase.last_pay, {"kind": "wave", "boss": "", "pay": _sum(["wave"])})
	assert_eq([Run.blood, Run.souls, Run.scrap], [_sum(["wave"])["blood"], 0, _sum(["wave"])["scrap"]])
	assert_true(Flow.until(PhaseSystem.OFFER))
	var paid: Array = rec.call(&"of", "wave_paid")
	assert_eq(paid.size(), 2)
	assert_eq([paid[1]["kind"], paid[1]["boss"], paid[1]["pay"]], ["horde", "mini", _sum(["horde", "mini"])])
	assert_eq(GameAPI.snapshot()["run"]["phase"]["last_pay"]["pay"], _sum(["horde", "mini"]))
	assert_eq(Run.scrap, int(_sum(["wave", "horde", "mini"])["scrap"]))


func test_main_boss_pays_before_win() -> void:
	Flow.start({}, [[{"kind": "horde", "count": 1}]])
	Flow.until(&"nigdy")
	assert_eq(str(rec.call(&"of", "life_ended")[0]["reason"]), "level_closed")
	assert_eq(rec.call(&"of", "wave_paid")[0]["pay"], _sum(["horde", "main"]))


## Zabojstwo pulapka nie placi walutami (zarabia sie na falach); wyjatek: Dusze Separatora (test_trap_system).
func test_kills_pay_nothing() -> void:
	Flow.start()
	assert_true(Flow.until(PhaseSystem.WAVE))
	while Run.kills == 0:
		GameAPI.advance(1)
	assert_eq([Run.blood, Run.souls], [0, 0])
	assert_eq(rec.call(&"count", "currency_changed"), 0)


func test_old_game_still_pays() -> void:
	GameAPI.start_life({"seed": 1})
	assert_true(ResolveSystem.pays(), "poza petla pietra bez zmian")
