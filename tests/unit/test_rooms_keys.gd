extends GutTest
# AC M8 #1: kazdy klucz cos realnie odblokowuje – bez klucza funkcja zablokowana, po Meta.add_key dziala,
# klucz przezywa LifeSystem.start_new_life i zapis (Save.save_game / load_game). docs/mechaniki/rooms.md.

const M5 := preload("res://tests/fixtures/m5_world.gd")


func before_each() -> void:
	M5.reset()
	watch_signals(Events)


func after_each() -> void:
	SacrificeSystem.close_room()
	M5.restore()


# Funkcja pomieszczenia (jedna realna) – true = dziala.
func _works(room: StringName) -> bool:
	match room:
		Rooms.WORKSHOP:
			return AutomationSystem.is_stage_unlocked(AutomationSystem.STAGE_WORKSHOP)
		Rooms.CHAPEL:
			return SacrificeSystem.can_sacrifice(&"finger") and SacrificeSystem.open_room()
		Rooms.TRIAL_ROOM:
			return not Rooms.trial_room_rows().is_empty()
		Rooms.ARCHIVE:
			return Rooms.is_unlocked(Rooms.ARCHIVE)
	return false


func _survives_life_and_save(room: StringName) -> void:
	LifeSystem.start_new_life()
	assert_true(_works(room), "%s po start_new_life" % room)
	SacrificeSystem.close_room()
	assert_true(Save.save_game())
	Meta.reset()
	assert_false(_works(room), "%s: czysta Meta = zamkniete" % room)
	assert_true(Save.load_game())
	assert_true(Meta.has_key(room))
	assert_true(_works(room), "%s po wczytaniu zapisu" % room)


func test_each_key_unlocks_its_room() -> void:
	for room in Rooms.ROOMS:
		M5.reset()
		assert_false(_works(room), "%s bez klucza zablokowane" % room)
		assert_true(Meta.add_key(room))
		assert_signal_emitted_with_parameters(Events, "key_unlocked", [room])
		assert_true(_works(room), "%s z kluczem dziala" % room)
		SacrificeSystem.close_room()
		_survives_life_and_save(room)
		SacrificeSystem.close_room()


func test_workshop_stage_ignores_old_stat() -> void:
	assert_false(Run.has_stat(&"automation_workshop"), "M8: stat usuniety – etap 5 tylko z klucza")
	assert_false(AutomationSystem.STAGE_STATS.has(AutomationSystem.STAGE_WORKSHOP))
	assert_false(AutomationSystem.is_stage_unlocked(AutomationSystem.STAGE_WORKSHOP))


func test_chapel_locked_changes_nothing() -> void:
	var sand := Hourglass.sand
	assert_eq(SacrificeSystem.block_reason(&"finger"), SacrificeSystem.BLOCK_LOCKED)
	assert_false(SacrificeSystem.sacrifice(&"finger"))
	assert_false(SacrificeSystem.open_room())
	assert_false(Hourglass.has_pause(SacrificeSystem.PAUSE))
	assert_eq(Hourglass.sand, sand)
	assert_true(Run.sacrificed.is_empty())


func test_trial_room_rows_match_resolve_chance() -> void:
	assert_true(Rooms.trial_room_rows().is_empty())
	assert_true(Rooms.queue_trial_preview().is_empty())
	Meta.add_key(Rooms.TRIAL_ROOM)
	DB.register(&"traps", load("res://tests/fixtures/trap_test_trial_survival.tres"))  # Proba z SIN MATCH przezycia
	var rows := Rooms.trial_room_rows()
	assert_false(rows.is_empty())
	var matches := 0
	for r in rows:
		var t := DB.trap(r.trap_id)
		assert_eq(t.kind, TrapDef.Kind.TRIAL)
		var expected := t.base_survival + (Run.stat(&"sin_match_survival") if r.sin_match else 0.0)
		expected = clampf(expected, Run.stat(&"trial_chance_min"), Run.stat(&"trial_chance_max"))
		assert_almost_eq(float(r.chance), expected, 0.0001, "%s x %s" % [r.trap_id, r.sin_id])
		if r.sin_match:
			matches += 1
	assert_gt(matches, 0, "tablica pokazuje SIN MATCH")


func test_queue_preview_equals_trial_chance_in_nest() -> void:
	const World := preload("res://tests/fixtures/m2_world.gd")
	Meta.add_key(Rooms.TRIAL_ROOM)
	const W6 := preload("res://tests/fixtures/m6_world.gd")
	Hourglass.add_sand(1000.0, &"test")
	assert_true(W6.build(0, World.TRIAL_SURVIVAL))
	Run.queue.clear()
	Run.queue.append({"id": &"v_test", "look": 0, "def": &"mask", "sin": &"gluttony"})
	var prev := Rooms.queue_trial_preview()
	assert_eq(prev.size(), 1)
	assert_eq(prev[0].trap_id, Run.nest(0).trap().id)
	World.admit_with_sin(0, prev[0].sin_id)
	assert_almost_eq(float(prev[0].chance), ResolveSystem.trial_chance(0), 0.0001, "podglad = szansa Proby (bez HELP/HINDER)")


func test_key_sources_list_perks_and_cards() -> void:
	var p := M5.perk(&"test_key_src", &"")
	p.grants_keys = [Rooms.CHAPEL]
	var src := Rooms.key_sources(Rooms.CHAPEL)
	var ids := src.map(func(d: Dictionary) -> StringName: return d.id)
	assert_true(ids.has(&"test_key_src"))
	var cards := Rooms.key_sources(Rooms.ARCHIVE).filter(func(d: Dictionary) -> bool: return d.kind == &"card")
	assert_false(cards.is_empty(), "karta key_archive w danych")
