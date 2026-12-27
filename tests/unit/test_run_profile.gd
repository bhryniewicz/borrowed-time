extends GutTest
# RunProfile (K3, W3): Waga z proporcji zarobionej Krwi/Dusz (prog 65%), nastroj demona, scales_changed.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 61})
	rec = Recorder.new(["scales_changed"])


func after_each() -> void:
	rec.call(&"stop")
	GameAPI.end_life(&"test")


func test_even_at_start() -> void:
	assert_eq(Run.profile.scales_state(), &"even")
	assert_eq(Run.profile.mood(), &"neutral")
	assert_almost_eq(Run.profile.blood_share(), 0.5, 0.0001)


func test_scales_bloody_at_65() -> void:
	Run.earn(&"blood", 65, &"test")
	Run.earn(&"souls", 35, &"test")
	assert_eq(Run.profile.scales_state(), &"bloody", "65% Krwi = krwawy")
	Run.earn(&"souls", 1, &"test")
	assert_eq(Run.profile.scales_state(), &"even", "64,4% – juz 50/50")
	Run.earn(&"souls", 200, &"test")
	assert_eq(Run.profile.scales_state(), &"soulful")


func test_mood_mapping() -> void:
	Run.earn(&"blood", 10, &"test")
	assert_eq(Run.profile.mood(), &"hungry")
	Run.earn(&"souls", 100, &"test")
	assert_eq(Run.profile.mood(), &"intrigued")
	var ev: Array = rec.call(&"of", "scales_changed")
	assert_eq(ev.size(), 2)
	assert_eq(ev[0]["mood"], "hungry")
	assert_eq(ev[1]["scales"], "soulful")


func test_spend_does_not_change_scales() -> void:
	Run.earn(&"blood", 100, &"test")
	assert_true(Run.spend(&"blood", Run.blood, &"test"))
	assert_eq(Run.profile.scales_state(), &"bloody", "Waga z zarobku, nie ze stanu")
	assert_false(Run.spend(&"blood", 1, &"test"), "za malo")
