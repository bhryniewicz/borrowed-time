# Pozycja STAN na karcie stojącej Maszyny (29.12.2026): życie liczbami, pole NAPRAW z ceną tylko przy uszkodzonej,
# powód odmowy, klik = `repair_machine` i odcisk; kolor paska nad pułapką idzie ze stopnia uszkodzenia.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const REPAIR := preload("res://scripts/ui/machine_sheet_repair.gd")
const VALVES := 50

var _ms: MachinesScreen


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = true
	TranslationServer.set_locale("pl")
	FLOW.start({})


func after_each() -> void:
	FLOW.stop()
	Settings.reduce_motion = false
	TranslationServer.set_locale("en")


func _inst() -> MachineSystem.MachineInst:
	return Run.machines.instances[0]


func _open(left: float, scrap: int) -> REPAIR:
	if left < 1.0:
		Run.phase.health._hurt(_inst(), _inst().hp_max * (1.0 - left))
	Run.scrap = scrap
	_ms = MachinesScreen.new()
	_ms.setup({"machine": String(_inst().def_id), "inst": _inst().id})
	_ms.size = Vector2(1920, 1080)
	add_child_autofree(_ms)
	await get_tree().process_frame
	_ms.refresh()
	return _ms.sheet().repair


func _click(c: Control) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	c.gui_input.emit(e)
	c._gui_input(e)


func test_full_life_has_no_field() -> void:
	var r := await _open(1.0, VALVES)
	assert_eq(r._head.text, "ŻYCIE %d / %d" % [_inst().hp_max, _inst().hp_max])
	assert_eq(r._line.text, "Sprawna")
	assert_false(r.field.visible)


func test_field_shows_price_repairs_and_gets_stamped() -> void:
	var r := await _open(0.3, VALVES)
	var price := int(MachineHealth.repair_cost(_inst())["scrap"])
	assert_true(r.field.visible and r.field.enabled)
	assert_eq(r.field.word.text, "NAPRAW %d" % price)
	assert_eq(r._line.text, "Mocno uszkodzona")
	_click(r.field)
	assert_eq(Run.scrap, VALVES - price)
	assert_eq(MachineHealth.points(_inst()), _inst().hp_max)
	assert_true(r.field.imprint.visible, "odcisk")
	_ms.refresh()
	assert_eq(r._line.text, "Sprawna", "karta odświeżona")
	assert_true(r.field.visible, "odcisk zostaje na karcie")
	_click(r.field)
	assert_eq(Run.scrap, VALVES - price, "drugi klik nic nie bierze")


func test_no_valves_says_why_and_keeps_price() -> void:
	var r := await _open(0.0, 0)
	assert_true(r.field.visible)
	assert_false(r.field.enabled)
	assert_eq(r.field.word.text, "NAPRAW %d" % int(MachineHealth.repair_cost(_inst())["scrap"]))
	assert_string_contains(r._line.text, "Zniszczona")
	assert_string_contains(r._line.text, tr("WHY_NO_SCRAP"))
	_click(r.field)
	assert_true(MachineHealth.is_broken(_inst()))


func test_bar_colour_follows_stage() -> void:
	var v := MachineHealthView.new()
	add_child_autofree(v)
	var art := TextureRect.new()
	add_child_autofree(art)
	for s: StringName in [&"none", &"light", &"heavy", &"broken"]:
		v.sync({"id": 1, "hp": 100 if s == &"none" else 40, "hp_max": 100, "damage_stage": String(s)}, art, 0.0)
		assert_eq(v.stage, s)
		assert_eq(v.bar_visible(), s != &"none")


func test_long_name_stays_on_paper() -> void:
	var s := MachineSheet.new()
	add_child_autofree(s)
	s.setup(DB.machine(&"sacred_light") as MachineDef, 8, {})
	await get_tree().process_frame
	assert_lte((s.find_child("Title", true, false) as Control).size.x, MachineSheet.TITLE.size.x)
