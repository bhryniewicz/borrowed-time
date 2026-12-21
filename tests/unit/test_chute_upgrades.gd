extends GutTest
# Tlum (M7 §12, O2, D28, Q-080; Sito usuniete 21.12.2026): poziomy z data/chute_upgrades.json – pierscienie, fala,
# interwal, wycena; ceny 40/80/160/320 Krwi; suma udzialow = 1; nadpisanie --override
# chute_upgrades.<sciezka>.<poziom>.<pole>.
# Z08 (D207, D220): zakup tylko w Ladzie – buy_counter {item: crowd} (dawne buy_crowd usuniete);
# kucie pierscienia = poziom Tlumu -> ring_forged {index, rings, source}.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	GameAPI.start_life({"seed": 91})
	rec = Recorder.new(["chute_upgraded", "victims_revalued", "victim_arrived", "ring_forged"])


func after_each() -> void:
	rec.call(&"stop")
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _b(path: String) -> Variant:
	return DB.balance.get_value(path, null)


## Zakup sciezki Zsypu w Ladzie: "buy_crowd" -> buy_counter {item: crowd}.
func _act(id: String) -> Dictionary:
	return GameAPI.decide({"id": "buy_counter", "params": {"item": id.trim_prefix("buy_")}})


func _counter_action(item: String) -> Dictionary:
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"buy_counter" and str(a["params"].get("item", "")) == item:
			return a
	return {}


func _rich() -> void:
	Run.earn(&"blood", 5000, &"test")
	Run.earn(&"souls", 5000, &"test")


func test_crowd_levels_rings_wave_value() -> void:
	_rich()
	for lv in range(1, DB.chute_max_level(&"crowd") + 1):
		assert_true(bool(_act("buy_crowd")["ok"]))
		var d := DB.chute_level(&"crowd", lv)
		assert_eq(Run.chute.crowd_level, lv)
		assert_eq(Run.chute.rings.size(), int(d["rings"]), "pierscienie poziom %d" % lv)
		assert_eq(Run.chute.wave_size(), int(d["wave"]))
		assert_eq(Run.chute.interval_ticks(), DB.balance.s_to_ticks(float(d["interval_s"])))
		assert_almost_eq(Run.victims.chute_value_mult(), float(d["value_mult"]), 0.0001)
	var r := _act("buy_crowd")
	assert_false(bool(r["ok"]))
	assert_eq(r["result"]["why_disabled"], "limit", "max poziom = limit pozycji Lady")


func test_crowd_1_ac() -> void:
	# AC (dane po Q-080): RING 40 -> piaty pierscien, fala 3, wycena ×0,9; D204: nowy pierscien pusty do nastepnej fali
	Run.earn(&"blood", 40, &"test")
	for k in Run.chute.rings.size():
		if Run.chute.rings[k] == null:
			Run.chute.rings[k] = Run.victims.make_victim(&"medium", &"plain")
	assert_true(bool(_act("buy_crowd")["ok"]))
	assert_eq(Run.blood, 0)
	assert_eq(Run.chute.rings.size(), 5)
	assert_null(Run.chute.rings[4], "D204: bez rynny – nowy pierscien czeka na fale")
	assert_eq(Run.chute.wave_size(), 3)
	assert_eq((Run.chute.rings[3] as VictimSystem.VictimInst).blood, ResolveSystem.round_currency(10 * 0.9),
		"wycena czekajacych przeliczona (×0,9)")
	var p: Dictionary = rec.call(&"of", "chute_upgraded")[0]
	assert_eq(p["path"], "crowd")
	assert_eq(int(p["level"]), 1)


func test_costs() -> void:
	var crowd := [40, 80, 160, 320]
	_rich()
	for i in 4:
		var a := _counter_action("crowd")
		assert_eq(int(a["cost"]["blood"]), crowd[i])
		assert_eq(int(a["preview"]["level"]), i)
		_act("buy_crowd")
	assert_eq(Run.blood, 5000 - 600)
	assert_eq((_b("chute.ring_prices") as Array).map(func(x: Variant) -> int: return int(x)), crowd,
		"ceny na scianie = Tlum (D28)")


func test_no_currency() -> void:
	assert_eq(_act("buy_crowd")["result"]["why_disabled"], "no_currency")


## Z08: przy Zsypie nie ma juz akcji zakupu; kucie = Tlum -> ring_forged z indeksem nowego pierscienia.
func test_only_counter_and_ring_forged() -> void:
	for a: Dictionary in GameAPI.available_actions():
		assert_false([&"buy_crowd", &"buy_sieve"].has(a["id"]), "brak zakupu przy Zsypie (D220)")
	_rich()
	var n := Run.chute.rings.size()
	assert_true(bool(_act("buy_crowd")["ok"]))
	var f: Array = rec.call(&"of", "ring_forged")
	assert_eq(f.size(), Run.chute.rings.size() - n)
	assert_eq(int(f[0]["index"]), n)
	assert_eq(f[0]["source"], "counter:crowd")
	assert_true(_counter_action("sieve").is_empty(), "Sito usuniete 21.12.2026")


func test_shares_base() -> void:
	var t := Run.victims.share_table()
	assert_almost_eq(float(t[&"innocent"]) / Run.victims.rare_share(), float(_b("victims.innocent_share_of_rare")), 0.0001)
	var sum := 0.0
	for k: Variant in t:
		sum += float(t[k])
	assert_almost_eq(sum, 1.0, 0.000001, "suma udzialow = 1")


func test_base_shares() -> void:
	var t := Run.victims.share_table()
	assert_almost_eq(float(t[&"innocent"]), 0.03, 0.0001)
	# Szczegolni po rowno: 0.02 / liczba Szczegolnych (8 od 20.12 – Heretyk, Handlarz relikwii, Sukkub).
	var specials: Array = DB.all(&"victims").filter(func(d: Resource) -> bool: return str(d.get(&"special_id")) != "")
	assert_eq(specials.size(), 8)
	for d: Resource in specials:
		assert_almost_eq(float(t[StringName(str(d.get(&"id")))]), 0.02 / specials.size(), 0.0001)


func test_override_level_field() -> void:
	DB.balance.override("chute_upgrades.crowd.1.interval_s", 9.0)
	_rich()
	_act("buy_crowd")
	assert_eq(Run.chute.interval_ticks(), DB.balance.s_to_ticks(9.0))
