extends GutTest
# M8 §12 (statystyczne): 10 000 Kopert – wylosowana rzadkosc (rolled, przed zejsciem do sasiedniej) = wagi ± 1 pp;
# Czarna 45/45/10 ± 1 pp; zle karty Szara 10% ± 0,5 pp, Czerwona max 1 (P(zla w Kopercie) = 1 − 0,8³ ± 1,5 pp);
# pieczecie Drobnego Druku p3 = seals3_base; D107 – regula glebokosci kubelkow na danych gry (gdy sa).

const Fx := preload("res://tests/fixtures/envelope_fixtures.gd")
const N := 10000

var env: EnvelopeSystem


func before_each() -> void:
	EventBus.disable_log()
	Meta.reset()
	Fx.install()
	GameAPI.start_life({"seed": 42})
	env = Run.envelopes


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func _rarity_check(id: StringName) -> void:
	var e := EnvelopeSystem.env_def(id)
	var w := e.good_weights()
	var total := 0.0
	for k: Variant in w:
		total += float(w[k])
	var counts := {}
	var n := 0
	for i in N:
		for c: Dictionary in env._draw(e, false):
			if bool(c["bad"]):
				continue
			counts[int(c["rolled"])] = int(counts.get(int(c["rolled"]), 0)) + 1
			n += 1
	for r: Variant in w:
		assert_almost_eq(float(counts.get(int(r), 0)) / n, float(w[r]) / total, 0.01, "%s rz. %s" % [id, r])


func test_grey_rarity() -> void:
	_rarity_check(&"grey")


func test_red_rarity() -> void:
	_rarity_check(&"red")


func test_ash_rarity() -> void:
	_rarity_check(&"ash")


func test_black_outcomes_45_45_10() -> void:
	var e := EnvelopeSystem.env_def(&"black")
	var bad := 0
	var demonic := 0
	for i in N:
		var c: Dictionary = env._draw(e, false)[0]
		if bool(c["bad"]):
			bad += 1
		elif int(c["rolled"]) == 7:
			demonic += 1
	assert_almost_eq(float(bad) / N, 0.45, 0.01, "zła 45%")
	assert_almost_eq(float(demonic) / N, 0.10, 0.01, "Demoniczna 10%")
	assert_almost_eq(float(N - bad - demonic) / N, 0.45, 0.01, "mocna 45%")


func test_bad_card_rate() -> void:
	var grey := EnvelopeSystem.env_def(&"grey")
	var bad := 0
	var cards := 0
	for i in N:
		for c: Dictionary in env._draw(grey, false):
			cards += 1
			bad += 1 if bool(c["bad"]) else 0
	assert_almost_eq(float(bad) / cards, 0.10, 0.005, "Szara 10% na kartę")
	var red := EnvelopeSystem.env_def(&"red")
	var with_bad := 0
	for i2 in N:
		var nb := env._draw(red, false).filter(func(c: Dictionary) -> bool: return bool(c["bad"])).size()
		assert_lte(nb, 1)
		with_bad += 1 if nb > 0 else 0
	assert_almost_eq(float(with_bad) / N, 1.0 - pow(0.8, 3), 0.015, "Czerwona: 20% na kartę, max 1")


func test_fine_print_seals() -> void:
	var c3 := 0
	for i in N:
		if env.roll_seals() == 3:
			c3 += 1
	assert_almost_eq(float(c3) / N, float(DB.balance.get_value("envelopes.seals3_base", 0.0)), 0.015)


func test_d107_depth_rule_on_game_data() -> void:
	DB.reset_overrides()
	if DB.all(&"fate_cards").is_empty() or DB.all(&"envelopes").is_empty():
		pending("data/fate_cards albo data/envelopes puste – Projektant (D107)")
		return
	for res: Resource in DB.all(&"envelopes"):
		var e := res as EnvelopeDef
		for b: Array in DB.envelope_buckets(e):
			assert_gte(DB.bucket_size(e.id, int(b[0]), bool(b[1])), DB.depth_needed(float(b[2])),
				"D107: %s rz. %d %s" % [e.id, b[0], "złe" if b[1] else "dobre"])
