extends GutTest
# M9 §12: RunProfile pelny – wagi zdarzen (balance.json → profile.weights), udzialy wsrod 6 tagow (Q-166 p. 10),
# top_tag, nastroj z Wagi (W3).

const Recorder := preload("res://tests/fixtures/event_recorder.gd")


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 97})


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func test_weights_and_shares() -> void:
	var pr := Run.profile
	EventBus.emit(&"counter_bought", {"item": "discount"})
	EventBus.emit(&"machine_built", {"free": true})
	EventBus.emit(&"machine_built", {"free": false})
	EventBus.emit(&"machine_built", {"free": false})
	assert_almost_eq(pr.total(), 3.0, 0.0001)
	assert_almost_eq(pr.share(&"time"), 1.0 / 3.0, 0.0001)
	assert_almost_eq(pr.share(&"economy"), 2.0 / 3.0, 0.0001, "darmowa Maszyna sie nie liczy")


func test_weights_override() -> void:
	DB.balance.override("profile.weights.machine.w", 5)
	EventBus.emit(&"machine_built", {"free": false})
	EventBus.emit(&"counter_bought", {"item": "discount"})
	assert_almost_eq(Run.profile.share(&"economy"), 5.0 / 6.0, 0.0001, "--override wag dziala")


func test_top_tag() -> void:
	assert_eq(Run.profile.top_tag(), &"", "brak zdarzen")
	EventBus.emit(&"counter_bought", {"item": "discount"})
	EventBus.emit(&"machine_built", {"free": false})
	EventBus.emit(&"machine_built", {"free": false})
	assert_eq(Run.profile.top_tag(), &"economy")


func test_mood_from_profile() -> void:
	Run.earn(&"blood", 100, &"test")
	assert_eq(Run.profile.mood(), &"hungry", "nastroj z Wagi (W3), nie z tagow")
	assert_eq(Run.profile.to_json()["top_tag"], "")
