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
	DB.reset_overrides()


## Ekran z gotowym naczyniem 0 (wynik `res`).
func _screen(res: StringName) -> AlembicTabScreen:
	var sv := Run.survivors
	sv.brew(sv.spawn(15))
	sv.cauldrons[0].left_ticks = 1
	sv.tick(1)
	sv.cauldrons[0].result = res
	AlembicDistill.roll_next(sv.cauldrons[0])
	var al := AlembicTabScreen.new()
	al.size = Vector2(1920, 1080)
	add_child_autofree(al)
	return al


func _slot(al: AlembicTabScreen) -> AlembicSlot:
	return al.find_child("Chamber_0", true, false) as AlembicSlot


## Klik w gotowe naczynie i pierwsze losowanie – do zapalenia klawiszy maszyny.
func _start(al: AlembicTabScreen) -> void:
	_slot(al).pressed.emit(0)
	await _keys(al)


func _keys(al: AlembicTabScreen) -> void:
	await wait_until(func() -> bool: return al._flow == null or al._flow.keys().is_open(), 12.0)


func _press(al: AlembicTabScreen, id: String) -> void:
	al._flow.keys().key(id).press()


func _end(al: AlembicTabScreen) -> void:
	await wait_until(func() -> bool: return al._flow == null, 12.0)


func _odds(p: float) -> void:
	DB.balance.override("survivors.distill.chances", [p])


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
		for l: Label in al._field.find_children("*", "Label", true, false):  # szansa próby stoi tylko na drukach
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


func test_first_draw_always_stops_on_the_crystal() -> void:
	var al := _screen(&"opal")
	_slot(al).pressed.emit(0)
	var drum := al._flow._drum
	assert_false(Array(drum._seq).has(AlembicDistillDrum.X), "pierwsza taśma bez X")
	assert_false(al._flow.keys().is_open(), "klawisze dopiero po losowaniu")
	_slot(al).pressed.emit(0)
	assert_eq(al.find_children("DistillFlow", "", true, false).size(), 1, "drugi klik nie dubluje maszyny")
	await _keys(al)
	assert_eq(drum.crystals[drum._kind(roundi(drum._turn)) - 1], "opal")
	assert_false(Hourglass.is_paused(), "czas płynie")
	assert_eq(Run.crystal_count(&"opal"), 0, "nic przed wzięciem")
	for l: Label in al._flow.find_children("*", "Label", true, false):
		assert_false(l.text.contains("%"), "bez szans: %s" % l.text)
	for id: String in AlembicDistillKeys.IDS:
		assert_eq(al._flow.keys().key(id).find_children("*", "Label", true, false).size(), 0, "ikona, nie napis")
	_press(al, "take")
	await wait_seconds(0.3)
	assert_eq(Run.crystal_count(&"opal"), 1)
	al.refresh()
	assert_eq(_count_text(al, "opal"), "×0", "licznik czeka na przylot")
	await _end(al)
	assert_eq(_count_text(al, "opal"), "×1", "ikona doleciała")


func test_closing_in_the_first_draw_keeps_the_vessel_ready() -> void:
	var al := _screen(&"garnet")
	_slot(al).pressed.emit(0)
	remove_child(al)
	assert_eq(Run.crystal_count(&"garnet"), 0)
	assert_true(Run.survivors.cauldrons[0].ready, "nic nie przepada – naczynie dalej gotowe")
	add_child(al)


func test_strength_follows_rarity() -> void:
	assert_eq(AlembicWinFx.tier_of("souls"), 0)
	assert_eq(AlembicWinFx.tier_of("quartz"), 0)
	assert_eq(AlembicWinFx.tier_of("garnet"), 1)
	assert_eq(AlembicWinFx.tier_of("onyx"), 2)
	assert_eq(AlembicWinFx.tier_of("opal"), 2)


func test_store_stands_on_the_banner_axis() -> void:
	var al := _screen(&"quartz")
	var axis := al._banner.position.y + al._banner.cloth_height() * 0.5
	assert_almost_eq(al._store.get_rect().get_center().y, axis, 1.0)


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


# --- destylacja -----------------------------------------------------------------------------------------------------

func test_distil_shows_the_whole_pool_and_x() -> void:
	Settings.reduce_motion = true
	_odds(1.0)
	var al := _screen(&"opal")
	var c := Run.survivors.cauldrons[0]
	c.next_result = &"quartz"
	c.amount = 2
	await _start(al)
	_press(al, "more")
	await wait_seconds(0.3)
	await _keys(al)
	var drum := al._flow._drum
	assert_eq(drum.crystals.size(), 5, "bez kolejności – wszystkie kryształy")
	for kind in drum.crystals.size() + 1:
		assert_true(Array(drum._seq).has(kind), "na taśmie rodzaj %d" % kind)
	assert_eq(drum.crystals[drum._kind(roundi(drum._turn)) - 1], "quartz", "staje na wyniku, także pospolitszym")
	assert_eq(Run.crystals.size(), 0, "dopiero po wzięciu")
	_press(al, "take")
	await _end(al)
	assert_eq(Run.crystal_count(&"quartz"), 2, "ilość z naczynia")
	assert_eq(_count_text(al, "quartz"), "×2")


func test_pool_comes_from_the_state() -> void:
	var all: Array[String] = ["quartz", "garnet", "opal"]
	assert_eq(AlembicDistillFlow.pool({"crystal": "opal"}, all), all, "bez listy – wszystkie")
	var d := {"crystal": "onyx", "pool": [{"crystal": "garnet", "weight": 2.0}]}
	assert_eq(AlembicDistillFlow.pool(d, all), ["garnet", "onyx"] as Array[String])


func test_x_empties_the_vessel_only_after_the_drum() -> void:
	_odds(0.0001)
	var al := _screen(&"garnet")
	await _start(al)
	_press(al, "more")
	await wait_for_signal(EventBus.alembic_distilled, 4.0)
	await wait_seconds(0.4)
	assert_eq(_slot(al)._state(), "ready", "ekran nie zdradza wyniku przed bębnem")
	await _end(al)
	assert_eq(_slot(al)._state(), "empty")
	assert_eq(Run.crystals.size(), 0)


func test_leaving_mid_game_keeps_the_crystal() -> void:
	_odds(1.0)
	var al := _screen(&"garnet")
	Run.survivors.cauldrons[0].next_result = &"onyx"
	await _start(al)
	_press(al, "more")
	await wait_for_signal(EventBus.alembic_distilled, 4.0)
	remove_child(al)
	assert_eq(AlembicDistillFlow.read(0)["crystal"], "onyx")
	add_child(al)
