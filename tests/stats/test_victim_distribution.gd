extends GutTest
# 10 000 ofiar z VictimSystem.roll_victim (strumien victims): udzialy Ciezarow ±1 pp od weight_share (O3),
# wyglad ±1,5 pp od 1/3 (M2 §12). Z09 (D218): grzechow nie ma.

const N := 10000


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 42})


func after_each() -> void:
	GameAPI.end_life(&"test")


func test_weights_looks() -> void:
	var weights := {}
	var looks := {}
	for i in N:
		var v := Run.victims.roll_victim()
		weights[v.weight_id] = int(weights.get(v.weight_id, 0)) + 1
		looks[v.look] = int(looks.get(v.look, 0)) + 1
	for d: Resource in DB.all(&"victims"):
		var id := StringName(str(d.get(&"id")))
		assert_almost_eq(float(weights.get(id, 0)) / N, float(d.get(&"weight_share")), 0.01, "Ciezar %s" % id)
	assert_eq(looks.size(), 3)
	for l: StringName in looks:
		assert_almost_eq(float(looks[l]) / N, 1.0 / 3.0, 0.015, "wyglad %s" % l)
