extends GutTest
# M9 §12 (statystyczny): 10 000 ofert Kajdan dla profilu kill 70 / spare 20 / gamble 10 – nigdy tag < 10%
# (gamble 10% jest na granicy: >= 10% wchodzi do stylow, ale oferta bierze 2 najwieksze style), 2 karty stylu
# + 1 ogolna, rozne karty; strumien shackles (ten sam seed – ta sama sekwencja).

const Calm := preload("res://tests/fixtures/calm.gd")
const Fx := preload("res://tests/fixtures/shackle_fixtures.gd")
const N := 10000


func before_each() -> void:
	Calm.apply()
	DB.balance.override("years.shackles_offered", true)
	EventBus.disable_log()
	Meta.reset()
	Fx.install()
	GameAPI.start_life({"seed": 42})
	# Jedyna karta stylu spare (Zimny Chor) ma martwy stat – na czas testu zywy efekt.
	var spare := YearsSystem.shackle(&"cold_choir").duplicate(true) as ShackleDef
	(DB.defs[&"shackles"] as Dictionary)[&"cold_choir"] = spare
	spare.effects = [{"type": "stat_mod", "stat": "trap_damage_mult", "op": "mult",
		"value": 0.9}] as Array[Dictionary]
	Run.profile.weights[&"kill"] = 70.0
	Run.profile.weights[&"spare"] = 20.0
	Run.profile.weights[&"gamble"] = 10.0


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func test_10000_offers() -> void:
	Rng.set_seed(42)
	var tag_n := {}
	var bad := 0
	for i in N:
		var cards := Run.years_sys.offer_shackles(3)
		if cards.size() != 3 or cards[0] == cards[1] or cards[1] == cards[2] or cards[0] == cards[2]:
			bad += 1
			continue
		var t0 := String(YearsSystem.shackle(cards[0]).tag)
		var t1 := String(YearsSystem.shackle(cards[1]).tag)
		var t2 := String(YearsSystem.shackle(cards[2]).tag)
		if t0 != "kill" or t1 != "spare" or not (t2 in ["time", "economy"]):
			bad += 1
		for t: String in [t0, t1, t2]:
			tag_n[t] = int(tag_n.get(t, 0)) + 1
	assert_eq(bad, 0, "kazda oferta: kill, spare (testowa karta), ogolna – rozne")
	assert_false(tag_n.has("automation"), "automation 0% nigdy")
	assert_false(tag_n.has("gamble"), "trzeci styl nie wypada (2 karty stylu)")
	assert_gt(int(tag_n.get("time", 0)), 0)
	assert_gt(int(tag_n.get("economy", 0)), 0)


## Oferta z danych (2 karty): najwiekszy styl + ogolna.
func test_two_choices_style_and_general() -> void:
	Rng.set_seed(42)
	var bad := 0
	for i in N:
		var cards := Run.years_sys.offer_shackles(int(Run.years_sys.circle["shackle_choices"]))
		if cards.size() != 2 or String(YearsSystem.shackle(cards[0]).tag) != "kill" \
				or not (String(YearsSystem.shackle(cards[1]).tag) in ["time", "economy"]):
			bad += 1
	assert_eq(bad, 0)


func test_same_seed_same_sequence() -> void:
	Rng.set_seed(7)
	var a: Array = []
	for i in 50:
		a.append(Run.years_sys.offer_shackles(3))
	Rng.set_seed(7)
	var b: Array = []
	for i in 50:
		b.append(Run.years_sys.offer_shackles(3))
	assert_eq(a, b)
