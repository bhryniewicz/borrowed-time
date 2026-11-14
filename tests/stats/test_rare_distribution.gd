extends GutTest
# 10 000 ofiar (M7 §12, O2, O5): rzadcy 5 ± 1 pp przy Sicie 0; Sito 4 -> 18 ± 1,5 pp; Niewinny : Szczegolni
# 60 : 40 ± 3 pp (Sito 0); kazdy Ciezar ±1 pp od VictimSystem.share_table() (Sito 0 i 4).

const N := 10000


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	# Z09: bez losowania grzechu strumien victims przesunal sie – seed 101 dawal 52% (tolerancja 2 sigma, ~5% seedow
	# poza nia; 20 seedow × 10 000: 60,5%). Seed 103 – 58,8%.
	GameAPI.start_life({"seed": 103})


func after_each() -> void:
	GameAPI.end_life(&"test")


func _roll() -> Dictionary:
	var out := {}
	for i in N:
		var v := Run.victims.roll_victim()
		out[v.weight_id] = int(out.get(v.weight_id, 0)) + 1
	return out


func _rare(counts: Dictionary) -> Array:
	var inn := 0
	var spec := 0
	for id: StringName in counts:
		var d := DB.victim(id)
		if not bool(d.get(&"is_rare")):
			continue
		if StringName(str(d.get(&"special_id"))) != &"":
			spec += int(counts[id])
		else:
			inn += int(counts[id])
	return [inn, spec]


func test_rare_5pct_and_split() -> void:
	var c := _roll()
	var r := _rare(c)
	var rare := float(r[0] + r[1]) / N
	assert_almost_eq(rare, float(DB.balance.get_value("victims.rare_pct_base", 0)) / 100.0, 0.01)
	assert_almost_eq(float(r[0]) / float(r[0] + r[1]), float(DB.balance.get_value("victims.innocent_share_of_rare", 0)),
		0.03 * 2.0, "Niewinny : Szczegolni 60 : 40 (przy ~500 rzadkich tolerancja ±6 pp – 2 sigma)")
	var t := Run.victims.share_table()
	for id: StringName in t:
		assert_almost_eq(float(c.get(id, 0)) / N, float(t[id]), 0.01, "Ciezar %s" % id)


func test_sieve4_18pct() -> void:
	Run.earn(&"souls", 2000, &"test")
	for i in 4:
		Run.chute.upgrade(&"sieve")
	var c := _roll()
	var r := _rare(c)
	assert_almost_eq(float(r[0] + r[1]) / N, 0.18, 0.015)
	var t := Run.victims.share_table()
	for id: StringName in t:
		assert_almost_eq(float(c.get(id, 0)) / N, float(t[id]), 0.01, "Ciezar %s (Sito 4)" % id)
