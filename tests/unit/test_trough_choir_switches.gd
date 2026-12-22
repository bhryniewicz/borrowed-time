extends GutTest
# P-099 pkt 3 / P-100 A (przelaczniki do pomiaru Analityka, domyslnie wylaczone):
# (1) siec Choru – usunieta razem z Chorem 21.12.2026.
# (2) akcje Koryta trough_pick / trough_deepen (tylko przy trough.enabled).


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _start() -> void:
	GameAPI.start_life({"seed": 100})


func _ids(id: StringName) -> Array[Dictionary]:
	return GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["id"] == id)


## Pelne Koryto jednym zabojstwem (fill_kill = pojemnosc I).
func _open_offer() -> void:
	DB.balance.override("trough.fill_kill", float(Run.trough.cap()))
	Run.trough.on_kill()
	assert_true(Run.trough.offered, "oferta otwarta")


# --- (2) akcje Koryta ---

func test_trough_actions_absent_when_disabled() -> void:
	_start()
	assert_eq(_ids(&"trough_deepen").size(), 0, "wylaczone – brak akcji")
	assert_eq(_ids(&"trough_pick").size(), 0)
	var r := GameAPI.decide({"id": "trough_deepen", "params": {}})
	assert_false(bool(r["ok"]))
	assert_eq(r["reason"], "not_available")


func test_trough_deepen_action() -> void:
	DB.balance.override("trough.enabled", true)
	_start()
	var d := _ids(&"trough_deepen")
	assert_eq(d.size(), 1)
	var price := Run.trough.deepen_price()
	assert_eq(int(d[0]["cost"]["blood"]), price)
	assert_eq(d[0]["kind"], TroughSystem.KIND)
	if Run.blood < price:
		assert_false(bool(d[0]["enabled"]))
		assert_eq(d[0]["why_disabled"], TroughSystem.WHY_NO_BLOOD)
	Run.earn(&"blood", price, &"test")
	var r := GameAPI.decide({"id": "trough_deepen", "params": {}})
	assert_true(bool(r["ok"]), str(r))
	assert_eq(Run.trough.level, 1)
	assert_eq(int(r["result"]["level"]), 1)


func test_trough_pick_only_with_offer() -> void:
	DB.balance.override("trough.enabled", true)
	_start()
	assert_eq(_ids(&"trough_pick").size(), 0, "bez oferty – brak trough_pick")
	_open_offer()
	var picks := _ids(&"trough_pick")
	assert_eq(picks.size(), Run.trough.options().size(), "po jednej na opcje")
	var dp := _ids(&"trough_deepen")
	assert_false(bool(dp[0]["enabled"]), "oferta otwarta – deepen zablokowany")
	assert_eq(dp[0]["why_disabled"], TroughSystem.WHY_OFFER_OPEN)
	var r := GameAPI.decide({"id": "trough_pick", "params": {"option": "frenzy"}})
	assert_true(bool(r["ok"]), str(r))
	assert_eq(r["result"]["option"], "frenzy")
	assert_true(Run.trough.frenzy_active())
	assert_false(Run.trough.offered)
	assert_eq(_ids(&"trough_pick").size(), 0, "po wyborze oferta zamknieta")
