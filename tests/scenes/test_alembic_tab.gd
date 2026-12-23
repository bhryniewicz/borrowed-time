# Zakładka ALEMBIK (23.12.2026): magazyn zamiast druku szans, wydobycie odsłaniane przy naczyniu, brak napisu nad
# gotowym naczyniem, zegar w progu, szanse na życzenie.
extends GutTest

var _reduced := false


func before_each() -> void:
	Save.enabled = false
	_reduced = Settings.reduce_motion
	Settings.reduce_motion = false
	GameAPI.start_life({"seed": 5})


func after_each() -> void:
	Settings.reduce_motion = _reduced
	GameAPI.decide({"id": "debug_end_life"})


## Ekran z gotowym naczyniem 0 (wynik `res`).
func _screen(res: StringName) -> AlembicTabScreen:
	var sv := Run.survivors
	sv.brew(sv.spawn(15))
	sv.cauldrons[0].left_ticks = 1
	sv.tick(1)
	sv.cauldrons[0].result = res
	var al := AlembicTabScreen.new()
	al.size = Vector2(1920, 1080)
	add_child_autofree(al)
	return al


func _slot(al: AlembicTabScreen) -> AlembicSlot:
	return al.find_child("Chamber_0", true, false) as AlembicSlot


func _count_text(al: AlembicTabScreen, key: String) -> String:
	var cell := al.find_child("Store_%s" % key, true, false) as AlembicStore.Cell
	return cell._new.text


func test_store_lists_every_result() -> void:
	Run.crystals[&"garnet"] = 3
	var al := _screen(&"quartz")
	for key: String in ["souls", "quartz", "garnet", "onyx", "opal"]:
		assert_not_null(al.find_child("Store_%s" % key, true, false), "tabliczka %s" % key)
		assert_ne(AlembicStore.desc_of(key), "", "zdanie o %s" % key)
	assert_eq(_count_text(al, "garnet"), "×3")
	assert_eq(_count_text(al, "opal"), "×0")
	assert_null(al.find_child("AlembicList", true, false), "druk szans schowany za CORNER")


func test_ready_has_no_caption_and_brewing_shows_time() -> void:
	var al := _screen(&"quartz")
	var time := _slot(al).find_child("Time", true, false) as Label
	assert_eq(time.text, "", "gotowe naczynie bez napisu")
	GameAPI.decide({"id": "alembic_collect", "params": {"cauldron": 0}})
	var sv := Run.survivors
	sv.brew(sv.spawn(15))
	al.refresh()
	assert_ne(time.text, "", "warzy się – czas w progu")


func test_collect_reveals_then_flies_to_store() -> void:
	var al := _screen(&"opal")
	_slot(al).pressed.emit(0)
	assert_eq(Run.crystal_count(&"opal"), 0, "w napięciu jeszcze nic nie padło")
	_slot(al).pressed.emit(0)
	assert_eq(al.find_children("WinFx", "", true, false).size(), 1, "drugi klik nie dubluje pokazu")
	await wait_seconds(AlembicWinFx.TENSE_S[2] + 0.2)
	assert_eq(Run.crystal_count(&"opal"), 1, "trafienie = odbiór")
	al.refresh()
	assert_eq(_count_text(al, "opal"), "×0", "licznik czeka na przylot")
	await wait_seconds(AlembicWinFx.HOLD_S[2] + AlembicWinFx.FLY_S + AlembicWinFx.TAIL_S + 0.4)
	assert_eq(_count_text(al, "opal"), "×1", "ikona doleciała")
	assert_null(al.find_child("WinFx", true, false), "po pokazie czysto")


func test_closing_in_tension_keeps_the_vessel_ready() -> void:
	var al := _screen(&"garnet")
	_slot(al).pressed.emit(0)
	remove_child(al)
	assert_eq(Run.crystal_count(&"garnet"), 0)
	assert_true(Run.survivors.cauldrons[0].ready, "nic nie przepada – naczynie dalej gotowe")
	add_child(al)


func test_reduced_motion_collects_at_once() -> void:
	Settings.reduce_motion = true
	var al := _screen(&"quartz")
	_slot(al).pressed.emit(0)
	assert_eq(Run.crystal_count(&"quartz"), 1, "od razu, bez napięcia")
	await wait_seconds(AlembicWinFx.REDUCED_S + 0.3)
	assert_eq(_count_text(al, "quartz"), "×1")


func test_strength_follows_rarity() -> void:
	assert_eq(AlembicWinFx.tier_of("souls"), 0)
	assert_eq(AlembicWinFx.tier_of("quartz"), 0)
	assert_eq(AlembicWinFx.tier_of("garnet"), 1)
	assert_eq(AlembicWinFx.tier_of("onyx"), 2)
	assert_eq(AlembicWinFx.tier_of("opal"), 2)
