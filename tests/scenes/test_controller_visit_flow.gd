# Wizyta kontrolera w UI (ControllerVisitFlow): zdarzenie → znacznik animacji → oferta → kartki na cały ekran
# → pieczątka po kliknięciu → `pick_shackle`; dwie i trzy kartki, pusta pula, koniec życia.
# Headless: wejście = same sygnały.
extends GutTest

const VISIT := {"id": "controller", "weight": 1, "visit": true}

var flow: ControllerVisitFlow


func before_each() -> void:
	EventBus.disable_log()
	Meta.reset()
	DB.balance.override("reels.visit.first_floor_min_spins", 0)  # bez bezpiecznikow wizyty
	DB.balance.override("reels.visit.min_spins_between", 0)
	DB.balance.override("reels.visit.max_per_floor", 100)
	DB.balance.override("years.shackles_offered", true)  # ekran na dawnych Kajdanach (dzis poza pula)
	DB.balance.override("reels.fuel", "time")  # bez monet na start – inaczej w ofercie jest kara w monetach
	GameAPI.start_life({"seed": 100})
	DB.balance.override("reels.bonus.spins", 0)
	Settings.reduce_motion = true
	flow = ControllerVisitFlow.new()
	add_child_autofree(flow)


func after_each() -> void:
	Settings.reduce_motion = false
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func _visit(cards: int) -> void:
	DB.balance.override("reels.visit.choices", [cards])
	DB.balance.override("reels.symbols", [VISIT])
	GameAPI.decide({"id": "pull_lever"})
	assert_true(Hourglass.anim_running(Hourglass.PAUSE_CONTROLLER_ANIM), "oferta czeka na wejście")
	GameAPI.advance(1)  # piasek leci w czasie wejścia
	await wait_until(func() -> bool: return not Hourglass.anim_running(Hourglass.PAUSE_CONTROLLER_ANIM), 2.0)
	GameAPI.advance(3)


func test_cards_and_pick() -> void:
	for n: int in [2, 3]:
		var before := Run.years_sys.shackles.size()
		await _visit(n)
		assert_true(ControllerVisitFlow.owns_offer())
		flow.open_cards()
		var c := flow.choice()
		assert_eq(c.forms().size(), n, "%d kart z oferty" % n)
		assert_eq(c._title.text, tr("UI_VISIT_TITLE"), "nagłówek jak przy każdym wyborze")
		assert_ne(c._line.text, "", "i jedno zdanie opisu")
		assert_gte(c.forms()[0].position.x, 0.0)
		assert_lte(c.forms()[n - 1].position.x + ChoiceSheet.SIZE.x, 1920.0, "%d kart mieści się na ekranie" % n)
		var id: Variant = Run.years_sys.offer["cards"][1]
		c.pick(1)
		assert_eq(Run.years_sys.shackles.size(), before, "decyzja dopiero po zgaszeniu kartek")
		await wait_until(func() -> bool: return Run.years_sys.shackles.size() > before, 3.0)
		assert_true(Run.years_sys.shackles.has(StringName(str(id))))
		assert_null(flow.choice())
		assert_false(Hourglass.is_blocked())


func test_empty_pool_has_no_cards() -> void:
	(DB.defs[&"decrees"] as Dictionary).clear()  # ani Kajdan, ani Rozporzadzen; wraca z DB.reset_overrides
	for d in YearsSystem.all_shackles():
		Run.years_sys.shackles.append(d.id)
	DB.balance.override("reels.symbols", [VISIT])
	watch_signals(flow.fx)
	GameAPI.decide({"id": "pull_lever"})
	assert_false(Hourglass.anim_running(Hourglass.PAUSE_CONTROLLER_ANIM))
	await wait_process_frames(3)
	assert_signal_emitted(flow.fx, "forms_due")
	assert_false(ControllerVisitFlow.owns_offer())
	assert_null(flow.choice())


## Wczytane życie z otwartą ofertą: logika nie ogłasza ekranu drugi raz, kartki stoją od razu.
func test_loaded_offer_shows_the_cards() -> void:
	await _visit(2)
	assert_null(flow.choice())
	EventBus.emit(&"run_loaded", {})
	assert_eq(flow.choice().forms().size(), 2)


func test_wave_offer_is_not_ours() -> void:
	Run.years_sys.pending.append({"stage": 1, "n": 1, "of": 1})
	Run.years_sys._maybe_open()
	assert_false(ControllerVisitFlow.owns_offer())


func test_life_end_clears() -> void:
	await _visit(2)
	flow.open_cards()
	GameAPI.end_life(&"test")
	assert_null(flow.choice())
	assert_false(Hourglass.anim_running(Hourglass.PAUSE_CONTROLLER_ANIM))
	GameAPI.start_life({"seed": 5})
