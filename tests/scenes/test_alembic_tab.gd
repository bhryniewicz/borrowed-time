# Zakładka ALEMBIK (24.12.2026): rząd kryształów bez Dusz i bez szans, wydobycie odsłaniane przy naczyniu, naczynia
# bez liczb – postęp na linii wokół podstawy, co robią klawisze maszyny – w dymku.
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


## Decyzja autora 29.12.2026: trzy naczynia otwarte od początku życia – bez kłódek, cen i kupowania.
func test_new_life_shows_three_open_empty_vessels() -> void:
	var al := AlembicTabScreen.new()
	al.size = Vector2(1920, 1080)
	add_child_autofree(al)
	for i in AlembicTabScreen.CHAMBERS:
		var slot := al.find_child("Chamber_%d" % i, true, false) as AlembicSlot
		assert_eq(slot._state(), "empty", "naczynie %d puste" % i)
		assert_true(slot._still.is_visible_in_tree(), "naczynie %d stoi na kamieniu" % i)
		assert_eq(slot._row(), 0, "bez płynu")
		assert_eq(slot.tooltip_text, "", "bez ceny w dymku")
		assert_null(slot.find_child("Lock", true, false), "bez kłódki")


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


func test_vessel_shows_progress_only_on_the_line() -> void:
	var al := _screen(&"quartz")
	var line := _slot(al).find_child("Timer", true, false) as AlembicTimer
	assert_eq(line._state, "ready", "gotowe – cała linia")
	GameAPI.decide({"id": "alembic_collect", "params": {"cauldron": 0}})
	var sv := Run.survivors
	sv.brew(sv.spawn(15))
	sv.cauldrons[0].left_ticks /= 2
	al.refresh()
	assert_eq(line._state, "brewing")
	assert_almost_eq(line._progress, 0.5, 0.01, "linia do połowy")
	assert_eq(_slot(al).find_children("*", "Label", true, false).size(), 0, "bez czasu liczbą")


func test_keys_have_no_tooltip() -> void:
	var keys := AlembicDistillKeys.new()
	add_child_autofree(keys)
	for i in AlembicDistillKeys.IDS.size():
		var pad := keys.key(AlembicDistillKeys.IDS[i])
		assert_eq(pad.tooltip_text, "", "bez dymka (autor 30.12.2026)")


func test_drum_is_the_bonus_drum() -> void:
	var drum := AlembicDistillDrum.new()
	drum.crystals = ["quartz", "opal"]
	add_child_autofree(drum)
	var body := drum.get_node(^"StoneDrum") as StoneDrum
	var bonus := StoneDrum.new()
	add_child_autofree(bonus)
	assert_eq(body._mat.shader, bonus._mat.shader, "ten sam walec")
	assert_eq(body._mat.get_shader_parameter(&"tiles"), bonus._mat.get_shader_parameter(&"tiles"), "te same tabliczki")
	var parts := body.front.get_children().map(func(n: Node) -> String: return str(n.name))
	assert_eq(parts, ["Housing", "Pawl"], "bez zębatek i szyby")


func test_first_draw_always_stops_on_the_crystal() -> void:
	var al := _screen(&"amethyst")
	_slot(al).pressed.emit(0)
	var drum := al._flow._drum
	assert_false(Array(drum._seq).has(AlembicDistillDrum.X), "pierwsza taśma bez X")
	assert_false(al._flow.keys().is_open(), "klawisze dopiero po losowaniu")
	_slot(al).pressed.emit(0)
	assert_eq(al.find_children("DistillFlow", "", true, false).size(), 1, "drugi klik nie dubluje maszyny")
	await _keys(al)
	assert_eq(drum.crystals[drum.front_kind() - 1], "amethyst")
	assert_false(Hourglass.is_blocked(), "maszyna nie zatrzymuje czasu")
	assert_eq(Run.crystal_count(&"amethyst"), 0, "nic przed wzięciem")
	for l: Label in al._flow.find_children("*", "Label", true, false):
		assert_false(l.text.contains("%"), "bez szans: %s" % l.text)
	for id: String in AlembicDistillKeys.IDS:
		assert_eq(al._flow.keys().key(id).find_children("*", "Label", true, false).size(), 0, "ikona, nie napis")
	_press(al, "take")
	await wait_seconds(0.3)
	assert_eq(Run.crystal_count(&"amethyst"), 1)
	al.refresh()
	assert_eq(_count_text(al, "amethyst"), "×0", "licznik czeka na przylot")
	await _end(al)
	assert_eq(_count_text(al, "amethyst"), "×1", "ikona doleciała")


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


func test_store_starts_on_the_banner_edge() -> void:
	var al := _screen(&"quartz")
	assert_eq(al._store.position.y, al._banner.position.y + AlembicTabScreen.CLOTH_TOP)
	assert_gte(al._store.position.y, AlembicTabScreen.STORE_M, "od góry co najmniej tyle, co od prawej")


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
	var al := _screen(&"quartz")
	var c := Run.survivors.cauldrons[0]
	c.next_result = &"onyx"
	c.amount = 2
	await _start(al)
	_press(al, "more")
	await wait_seconds(0.3)
	await _keys(al)
	var drum := al._flow._drum
	assert_eq(drum.crystals.size(), 5, "przy Kwarcu cała pula")
	for kind in drum.crystals.size() + 1:
		assert_true(Array(drum._seq).has(kind), "na taśmie rodzaj %d" % kind)
	assert_eq(drum.crystals[drum.front_kind() - 1], "onyx", "staje na wyniku")
	assert_eq(drum._count.text, "×2", "ilość na tabliczce")
	assert_eq(Run.crystals.size(), 0, "dopiero po wzięciu")
	_press(al, "take")
	await _end(al)
	assert_eq(Run.crystal_count(&"onyx"), 2, "ilość z naczynia")
	assert_eq(_count_text(al, "onyx"), "×2")


## Najlepszy kryształ (Opal) nie czeka na wybór: sam leci do magazynu, licznik rośnie dopiero po przylocie.
func test_best_crystal_goes_to_the_store_by_itself() -> void:
	_odds(1.0)
	var al := _screen(&"garnet")
	Run.survivors.cauldrons[0].next_result = &"opal"
	await _start(al)
	var results: Array[String] = []
	al._flow.finished.connect(func(r: String) -> void: results.append(r))
	_press(al, "more")
	await wait_for_signal(EventBus.alembic_distilled, 4.0)
	assert_eq(Run.crystal_count(&"opal"), 1, "od razu w zapasie")
	assert_eq(AlembicDistillFlow.read(0), {}, "naczynie puste")
	al.refresh()
	assert_eq(_count_text(al, "opal"), "×0", "licznik nie zdradza wyniku")
	assert_eq(_slot(al)._state(), "ready", "naczynie na ekranie też nie")
	await _keys(al)
	assert_null(al._flow, "bez klawiszy – od razu koniec")
	assert_eq(results, ["taken"] as Array[String])
	assert_eq(_count_text(al, "opal"), "×1")
	assert_eq(_slot(al)._state(), "empty")
	assert_eq(Run.crystal_count(&"opal"), 1, "bez drugiego odbioru")


func test_pipes_die_on_x_and_stand_still_in_reduced_motion() -> void:
	var p := AlembicDistillPanel.make(["quartz"] as Array[String], ReelBonusFrames.new())
	add_child_autofree(p)
	p.pipes.surge()
	p.flash(Pal.GRACE)
	p.pipes._process(0.1)
	assert_gt(p.pipes._flow, 0.0, "płyn płynie")
	assert_gt(p.pipes._heat, 0.0, "błysk wygranej")
	p.flash(Pal.ALARM)
	for i in 30:
		p.pipes._process(0.1)
	assert_almost_eq(p.pipes._life, AlembicDistillPipes.DEAD, 0.001, "zgasły")
	Settings.reduce_motion = true
	var at := p.pipes._flow
	p.pipes._process(0.5)
	assert_eq(p.pipes._flow, at, "„Ogranicz ruch” – stoi")


## Ruch bez skoków: fala startu biegnie do bębna, fala wygranej od niego, a prędkość rośnie i opada stopniowo.
func test_pipes_push_to_the_drum_and_ease_the_speed() -> void:
	var p := AlembicDistillPanel.make(["quartz"] as Array[String], ReelBonusFrames.new())
	add_child_autofree(p)
	var pipes := p.pipes
	pipes.surge()
	pipes._process(0.1)
	var far := pipes._pulse
	pipes._process(0.2)
	assert_lt(pipes._pulse, far, "do bębna")
	pipes.win()
	pipes._process(0.1)
	var near := pipes._pulse
	pipes._process(0.2)
	assert_gt(pipes._pulse, near, "od bębna")
	var was := AlembicDistillPipes.CALM
	for i in 60:
		var goal := AlembicDistillPipes.RUSH if i < 30 else AlembicDistillPipes.CALM
		var now := AlembicDistillPipes._ease(was, goal, 1.0 / 60.0)
		assert_lt(absf(now - was), 25.0, "bez skoku")
		was = now


# --- panel ----------------------------------------------------------------------------------------------------------

## Prawy panel gry: na czas destylacji zostaje tylko zegar i dwa klawisze, potem wszystko wraca.
func test_panel_keeps_only_the_clock_and_gives_everything_back() -> void:
	Settings.reduce_motion = true
	var side := SidePanelJ4.new()
	side.size = Vector2(519, 1080)
	add_child_autofree(side)
	var al := _screen(&"quartz")
	var niche := side.get_node("HourglassNiche") as HourglassNiche
	var parts: Array[Control] = [side.lever(), side.tabs(), side.get_node("Resources") as Control]
	await _start(al)
	var skin := al._flow.panel()
	assert_eq(skin.get_parent(), side, "maszyna stoi w panelu gry")
	for p in parts:
		assert_false(p.is_visible_in_tree(), "%s znika" % p.name)
	assert_gt(skin.z_index, side.crest().z_index, "skórka nad czaszką")
	assert_eq(skin.mouse_filter, Control.MOUSE_FILTER_STOP, "panel pod spodem nieklikalny")
	assert_true(niche._timer.is_visible_in_tree(), "czas zostaje")
	assert_gt(niche.z_index, skin.z_index - 1, "czas nad skórką")
	assert_eq(_visible_children(niche), ["Timer"], "tylko czas")
	assert_eq(skin.find_children("Key_*", "", true, false).size(), 2, "tylko dwa klawisze")
	_press(al, "take")
	await _end(al)
	await wait_seconds(0.2)
	for p in parts:
		assert_true(p.visible, "%s wraca" % p.name)
	assert_eq(_visible_children(niche), ["Timer"], "tylko czas")
	assert_eq(side.find_children("*", "AlembicDistillPanel", true, false).size(), 0)


func test_closing_the_tab_returns_the_panel() -> void:
	Settings.reduce_motion = true
	var side := SidePanelJ4.new()
	side.size = Vector2(519, 1080)
	add_child_autofree(side)
	var al := _screen(&"garnet")
	await _start(al)
	al._flow.queue_free()
	await wait_seconds(0.8)
	assert_true(side.lever().visible, "wajcha wraca")
	assert_eq(side.find_children("*", "AlembicDistillPanel", true, false).size(), 0)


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


func _visible_children(n: Control) -> Array:
	return n.get_children().filter(func(c: CanvasItem) -> bool: return c.visible).map(
		func(c: Node) -> String: return str(c.name))


## Stopień naczynia (autor 01.01.2027): każda udana ponowna destylacja pokazuje inny wiersz arkusza, od trzeciej
## ostatni.
func test_vessel_look_follows_the_distill_level() -> void:
	var al := _screen(&"quartz")
	var slot := _slot(al)
	for level in [0, 1, 2, 3, 7]:
		Run.survivors.cauldrons[0].level = level
		al.refresh()
		assert_eq(slot._row(), AlembicSlot.ROW_READY + mini(level, AlembicSlot.TIERS - 1), "stopień %d" % level)
	var sheet := UiAssets.texture(&"alembic_still")
	assert_eq(sheet.get_width() % AlembicSlot.FRAMES, 0)
	assert_eq(sheet.get_height() % (AlembicSlot.ROW_READY + AlembicSlot.TIERS), 0)
	GameAPI.decide({"id": "alembic_collect", "params": {"cauldron": 0}})
	al.refresh()
	assert_eq(slot._row(), 0, "odebrane – puste")


func test_won_distillation_raises_vessel_and_key() -> void:
	_odds(1.0)
	var al := _screen(&"quartz")
	await _start(al)
	assert_eq(_slot(al)._tier, 0)
	_press(al, "more")
	await wait_until(func() -> bool: return al._flow == null or _slot(al)._tier == 1, 12.0)
	if al._flow == null:
		pass_test("wypadł najlepszy kryształ – naczynie od razu puste")
		return
	assert_eq(_slot(al)._tier, 1, "naczynie w wyższym stopniu")
	assert_eq(al._flow.keys().key("more").tier, 1, "ikona klawisza też")
