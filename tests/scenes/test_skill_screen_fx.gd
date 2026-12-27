# Umiejętności automatu bojowego na całą salę (skill_screen_fx.gd): każda ma parametry, pokrywa całe pole gry, gęste
# leży pod pułapkami, następna wygasza poprzednią, a „Ogranicz ruch” daje jeden błysk z ikoną.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const FX := preload("res://scripts/ui/skill_screen_fx.gd")
const CAP_MAX := 0.35
const FLASH_MAX_S := 0.15

var _hub: Control


func before_each() -> void:
	Settings.persist = false
	var cellar: Control = CELLAR.instantiate()
	add_child_autofree(cellar)
	_hub = cellar.find_child("SpellFxHub", true, false) as Control
	FLOW.start({"phase.boss.mini_hp": 4})
	assert_true(FLOW.until(PhaseSystem.HORDE))
	await wait_process_frames(3)


func after_each() -> void:
	FLOW.stop()
	Settings.reduce_motion = false


func _cast(id: String, applied := true) -> void:
	EventBus.emit(&"spell_cast", {"id": id, "count": 1, "overload": false, "applied": applied, "duration_s": 0.0})
	await wait_until(func() -> bool: return id in _hub.screen.running(), 5.0)


func test_every_spell_has_readable_parameters() -> void:
	for id: String in (DB.balance.get_value("battle_reels.spells", {}) as Dictionary):
		var c := FX.config(id)
		assert_false(c.is_empty(), id)
		assert_lte(float(c.get("cap", 1.0)), CAP_MAX, "%s: środek sali widać" % id)
		assert_lte(float(c.get("flash_s", 1.0)), FLASH_MAX_S, "%s: krótki błysk" % id)
		for k: String in ["c_dark", "c_main", "c_light"]:
			assert_true(Pal.get(StringName(str(c[k]).to_upper())) is Color, "%s: %s = token palety" % [id, k])
	assert_true(FX.config("_note").is_empty())
	assert_true(FX.config("base").is_empty())


func test_each_effect_covers_the_whole_hall_under_the_traps() -> void:
	for id: String in (DB.balance.get_value("battle_reels.spells", {}) as Dictionary):
		_hub.clear()
		await _cast(id)
		var s: Dictionary = _hub.screen.current()
		assert_eq(s["id"], id)
		var field: Rect2 = s["ctx"].field
		var low := (s["nodes"] as Array)[0] as Control
		for n: Control in s["nodes"]:
			if n.name.begins_with("SkillFloor") or n.name.begins_with("SkillVeil"):
				assert_eq(n.get_rect(), field, "%s: cała sala" % id)
			if n.name.begins_with("SkillFloor"):
				low = n
		assert_true(_hub._low.is_ancestor_of(low), "posadzka: pod pułapkami")


func test_strikes_then_fades_out_and_cleans_up() -> void:
	await _cast("bolt")
	await wait_until(func() -> bool: return _hub.screen.current().get("phase", "") == "main", 4.0)
	assert_eq(_hub.screen.current()["phase"], "main")
	var nodes: Array = (_hub.screen.current()["nodes"] as Array).duplicate()
	await wait_until(func() -> bool: return _hub.screen.running().is_empty(), 8.0)
	await wait_process_frames(2)
	assert_true(_hub.screen.running().is_empty())
	for n: Variant in nodes:
		assert_false(is_instance_valid(n))


func test_next_skill_dims_the_previous_one() -> void:
	_hub.screen.play(_hub._context("bolt", {}, {}))
	_hub.screen.play(_hub._context("blast", {}, {}))
	assert_eq(_hub.screen.running().size(), 2)
	assert_true(bool(_hub.screen._shows[0]["cut"]))
	assert_eq(_hub.screen.current()["id"], "blast")
	await wait_until(func() -> bool: return _hub.screen.running().size() == 1, 2.0)
	assert_eq(_hub.screen.running(), ["blast"] as Array[String])


func test_reduced_motion_is_one_soft_glow_with_the_icon() -> void:
	Settings.reduce_motion = true
	await _cast("frenzy")
	var s: Dictionary = _hub.screen.current()
	assert_true(bool(s["still"]))
	assert_eq(s["nodes"].filter(func(n: Node) -> bool: return n is TextureRect).size(), 1, "ikona")
	assert_false("frenzy" in _hub.running(), "bez taśm w sali")
	var peak := 0.0
	while not _hub.screen.running().is_empty():
		peak = maxf(peak, float(s["level"]))
		await wait_process_frames(1)
	assert_between(peak, 0.1, float(s["cfg"]["still_a"]) + 0.01)


func test_end_of_life_clears_the_hall() -> void:
	await _cast("overtime")
	_hub.clear()
	assert_true(_hub.screen.running().is_empty())
