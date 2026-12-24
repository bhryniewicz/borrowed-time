# Zakładka ALEMBIK (24.12.2026): rząd kryształów bez Dusz i bez szans, wydobycie odsłaniane przy naczyniu, brak napisu
# na gotowym naczyniu, czas na linii wokół wnęki.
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


func test_store_lists_every_crystal_from_the_start() -> void:
	Run.crystals = {&"garnet": 3}
	var al := _screen(&"quartz")
	for key: String in ["quartz", "garnet", "onyx", "opal", "amethyst"]:
		var cell := al.find_child("Store_%s" % key, true, false) as AlembicStore.Cell
		assert_not_null(cell, "tabliczka %s" % key)
		assert_eq(cell._icon.self_modulate, Color.WHITE, "%s nieprzyćmiony" % key)
		assert_ne(AlembicStore.desc_of(key), "", "zdanie o %s" % key)
	assert_null(al.find_child("Store_souls", true, false), "bez tabliczki Dusz")
	assert_null(al.find_child("Title", true, false), "bez nagłówka magazynu")
	assert_eq(_count_text(al, "garnet"), "×3")
	assert_eq(_count_text(al, "opal"), "×0")


func test_no_odds_anywhere() -> void:
	var al := _screen(&"quartz")
	_slot(al).mouse_entered.emit()
	for key: String in ["quartz", "garnet", "onyx", "opal", "amethyst"]:
		(al.find_child("Store_%s" % key, true, false) as Control).mouse_entered.emit()
		await wait_seconds(0.1)
		for l: Label in al.find_children("*", "Label", true, false):
			assert_false(l.text.contains("%"), "bez procentów: %s" % l.text)
	await wait_seconds(0.4)
	assert_eq(al.find_children("*", "AlembicOddsTip", true, false).size(), 0)
	assert_eq(al.find_children("*", "AlembicList", true, false).size(), 0)


func test_ready_has_no_caption_and_brewing_shows_time() -> void:
	var al := _screen(&"quartz")
	var time := _slot(al).find_child("Time", true, false) as Label
	assert_eq(time.text, "", "gotowe naczynie bez napisu")
	GameAPI.decide({"id": "alembic_collect", "params": {"cauldron": 0}})
	var sv := Run.survivors
	sv.brew(sv.spawn(15))
	al.refresh()
	assert_ne(time.text, "", "warzy się – czas w rogu")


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


func test_store_order_and_unknown_crystal_last() -> void:
	var keys: Array[String] = ["amethyst", "nowy", "opal", "quartz", "garnet", "onyx"]
	assert_eq(AlembicStore.sorted(keys), ["quartz", "garnet", "onyx", "opal", "amethyst", "nowy"] as Array[String])
	var al := _screen(&"quartz")
	assert_eq(al._store._order.size(), DB.all(&"crystals").size(), "tabliczka dla każdego kryształu z danych")


## Zegary tabliczek: każda błyska co 10–15 s, dwie nigdy naraz, w spoczynku i po błysku stoi zwykła ikona.
func test_glints_never_overlap() -> void:
	for d: Resource in DB.all(&"crystals"):
		Run.crystals[StringName(str(d.get(&"id")))] = 1
	var st := _screen(&"quartz")._store
	var last := {}
	var end := -1.0
	var t := 0.0
	st.set_process(false)
	while t < 60.0:
		for k in st._order:
			var before := float(st._glint_in[k])
			st.set_meta(k, before)
		st._process(0.05)
		t += 0.05
		for k in st._order:
			if float(st._glint_in[k]) > float(st.get_meta(k)):
				assert_gt(t, end, "%s w ciszy po poprzednim" % k)
				if last.has(k):
					assert_between(t - float(last[k]), AlembicStore.GLINT_EVERY_S.x - 0.1, 25.0, k)
				last[k] = t
				end = t + 0.8
	assert_eq(last.size(), st._order.size(), "błysnęła każda")


func test_only_owned_crystals_glint() -> void:
	Run.crystals = {&"garnet": 1}
	var st := _screen(&"quartz")._store
	st.set_process(false)
	var lit := {}
	for i in 600:
		st._process(0.05)
		for k in st._order:
			if (st._cells[k] as AlembicStore.Cell)._glint.frame_count() > 0:
				lit[k] = true
	assert_eq(lit.keys(), ["garnet"])


func test_no_glint_in_reduced_motion() -> void:
	Settings.reduce_motion = true
	Run.crystals = {&"garnet": 1}
	var st := _screen(&"quartz")._store
	var before: Dictionary = st._glint_in.duplicate()
	st._process(30.0)
	assert_eq(st._glint_in, before)
