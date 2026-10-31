extends GutTest
# PerkDef._validate i DB.perks_in_branch; kompletnosc drzewka w data/perks (gdy Projektant doda dane).

const M5 := preload("res://tests/fixtures/m5_world.gd")


func before_each() -> void:
	M5.reset()


func after_each() -> void:
	M5.restore()


func test_valid_fixture_has_no_errors() -> void:
	for id in [&"test_sand_1", &"test_sand_3", &"test_nests_1", &"test_keys_1"]:
		assert_eq(DB.perk(id)._validate().size(), 0, String(id))


func test_bad_perk_errors() -> void:
	var p := load("res://tests/fixtures/perks/test_bad_perk.tres") as PerkDef
	var msgs := "\n".join(p._validate())
	assert_string_contains(msgs, "nieznany stat 'no_such_stat'")
	assert_string_contains(msgs, "'years_goal' nie jest modyfikowalny")
	assert_string_contains(msgs, "cost_scars < 1")
	assert_string_contains(msgs, "UWAGA: modifiers['sand_rate'] nic nie zmienia")


func test_bad_mult_and_keys() -> void:
	var p := PerkDef.new()
	p.id = &"x"
	p.name_key = "A"
	p.desc_key = "B"
	p.modifiers = {&"sand_rate": {"mult": 0.0, "plus": 1.0}}
	var msgs := "\n".join(p._validate())
	assert_string_contains(msgs, "mult <= 0")
	assert_string_contains(msgs, "nieznany klucz 'plus'")


func test_non_perkable_are_real_stats() -> void:
	var ranges := Balance.new().stat_ranges()
	for s in Balance.NON_PERKABLE:
		assert_true(ranges.has(s), String(s))


func test_source_and_accessors() -> void:
	var p := DB.perk(&"test_sand_3")
	assert_eq(p.source(), &"perk:test_sand_3")
	assert_eq(p.mult_of(&"scar_mult"), 1.2)
	assert_eq(p.add_of(&"scar_mult"), 0.0)
	assert_eq(p.add_of(&"start_sand"), 15.0)


func test_perks_in_branch_sorted_by_tier() -> void:
	var ids := []
	for p in DB.perks_in_branch(PerkDef.Branch.HOURGLASS):
		if String(p.id).begins_with("test_"):
			ids.append(p.id)
	assert_eq(ids, [&"test_sand_1", &"test_sand_2", &"test_sand_3"])


func test_data_perks_tree_complete() -> void:
	DB.reload()
	var all := DB.all(&"perks")
	if all.is_empty():
		pending("data/perks puste – czeka na Projektanta perkow")
		return
	var seen := {}
	var automation := 0
	for p: PerkDef in all:
		if p.is_extra():
			# M8: odnoga spoza siatki 8 x 3 (requires_perk) – rodzic musi istniec i byc perkiem siatki.
			var parent := DB.perk(p.requires_perk)
			assert_not_null(parent, "%s: requires_perk '%s' nie istnieje" % [p.id, p.requires_perk])
			if parent != null:
				assert_false(parent.is_extra(), "%s: odnoga odnogi" % p.id)
			continue
		var key := "%d:%d" % [p.branch, p.tier]
		assert_false(seen.has(key), "zdublowana para galaz/tier %s (%s)" % [key, p.id])
		seen[key] = p.id
		if p.branch == PerkDef.Branch.AUTOMATION:
			automation += 1
	if automation == 0:
		# M6: galaz AUTOMATION czeka na dane Projektanta perkow (KOLEJKA Q-040) – reszta drzewka musi byc pelna.
		assert_eq(seen.size(), (PerkDef.Branch.size() - 1) * PerkDef.TIER_MAX, "drzewko 7 x 3 (bez AUTOMATION)")
		pending("galaz AUTOMATION pusta – czeka na Projektanta perkow (Q-040)")
		return
	assert_eq(seen.size(), PerkDef.Branch.size() * PerkDef.TIER_MAX, "drzewko 8 x 3")
