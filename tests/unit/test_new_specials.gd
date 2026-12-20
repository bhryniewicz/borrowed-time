extends GutTest
# Szczegolni dodani 20.12 (autor: wartosci dowolne, ROBOCZE): Heretyk (special_heretic), Handlarz relikwii
# (special_peddler) i Sukkub (special_succubus). Laduja sie z DB, przechodza _validate(),
# dziela pule Szczegolnych po rowno i wypadaja z fali.

const NEW := [&"special_heretic", &"special_peddler", &"special_succubus"]


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	GameAPI.start_life({"seed": 2012})


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func test_loaded_and_valid() -> void:
	for id: StringName in NEW:
		var d := DB.victim(id) as VictimDef
		assert_not_null(d, String(id))
		if d == null:
			continue
		assert_eq(d._validate().size(), 0, "%s: %s" % [id, d._validate()])
		assert_true(d.is_rare)
		assert_ne(d.special_id, &"")
		assert_eq(String(d.art_id), "victim_%s" % d.special_id)
		assert_eq(d.name_key, "VICTIM_SPECIAL_%s_NAME" % String(d.special_id).to_upper())
		assert_ne(tr(d.name_key), d.name_key, "klucz w strings.csv")
		assert_false(DB.choir_special(d.special_id).is_empty(), "wpis w choir_specials.json")
	assert_eq(DB.validate().filter(func(e: String) -> bool: return e.contains("special_heretic") \
		or e.contains("special_peddler") or e.contains("heretic") or e.contains("peddler") \
		or e.contains("succubus")), [])


func test_share_equal_with_other_specials() -> void:
	var table := Run.victims.share_table()
	var p := float(table[&"special_clockmaker"])
	assert_gt(p, 0.0)
	for id: StringName in NEW:
		assert_almost_eq(float(table[id]), p, 0.000001, String(id))
	var total := 0.0
	for k: Variant in table:
		total += float(table[k])
	assert_almost_eq(total, 1.0, 0.0001)


func test_roll_from_wave() -> void:
	# Wszystko poza nowymi Szczegolnymi na 0 – fala daje tylko je.
	for d: Resource in DB.all(&"victims"):
		if not NEW.has(StringName(str(d.get(&"id")))):
			DB.override_def("victims/%s" % d.get(&"id"), "weight_share", 0.0)
	DB.balance.override("victims.innocent_share_of_rare", 0.0)
	DB.balance.override("victims.rare_pct_base", 100)
	var seen := {}
	for i in 200:
		var v := Run.victims.roll_victim()
		seen[v.weight_id] = true
		assert_true(v.is_rare)
	for id: StringName in NEW:
		assert_true(seen.has(id), "%s wypada z fali" % id)


func test_trophy_and_valuation() -> void:
	var m := Run.machines.build(&"sand_cage", true)
	for id: StringName in NEW:
		var v := Run.victims.make_victim(id, &"plain")
		var d := DB.victim(id) as VictimDef
		assert_eq(v.rare_kind(), &"special")
		assert_eq(v.special_id, d.special_id)
		m.victims.append(v)
		var o: Dictionary = Run.resolve.resolve(m)[0]
		m.victims.clear()
		assert_eq(o["trophy_kind"], String(d.trophy_special), String(id))


func test_succubus_values() -> void:
	var d := DB.victim(&"special_succubus") as VictimDef
	assert_eq(d.blood, 35)
	assert_eq(d.souls, 35)
	assert_eq(d.trial_points_add, -20)
	assert_true(d.glow)
	assert_eq(d.art_id, &"victim_succubus")
	var cs: Dictionary = DB.choir_special(&"succubus")
	var types := []
	for e: Dictionary in cs["effects"]:
		types.append(String(e["type"]))
		var status := ""
		for c: Dictionary in DB.effects:
			if String(c.get("id", "")) == String(e["type"]):
				status = String(c.get("status", ""))
		assert_eq(status, "implemented", String(e["type"]))
	assert_eq(types, ["add_blood", "add_souls"])
	assert_ne(tr("CHOIR_SPECIAL_SUCCUBUS_DESC"), "CHOIR_SPECIAL_SUCCUBUS_DESC")


func test_rare_share_sum_unchanged() -> void:
	var sum := 0.0
	var n := 0
	for d: Resource in DB.all(&"victims"):
		if StringName(str(d.get(&"special_id"))) != &"":
			sum += float(d.get(&"weight_share"))
			n += 1
	assert_eq(n, 8)
	assert_almost_eq(sum, 0.02, 0.000001)
