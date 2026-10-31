# AC M6: przy pelnej automatyzacji gra toczy sie bez klikniec, a gracz decyduje tylko o Probach, hazardzie
# i kopertach. Symulacja 600 s czasu gry z pomocnikami i etapami 2–7: test po jednorazowej konfiguracji
# (cele Konstruktora) NIE wola zadnej intencji gracza – caly postep robia systemy.
extends GutTest

const World := preload("res://tests/fixtures/m2_world.gd")
const W6 := preload("res://tests/fixtures/m6_world.gd")
const SIM_SECONDS := 600.0
const STEP := 0.1

var hs: Node
var au: Node


func before_each() -> void:
	W6.reset()
	var h := W6.helpers()
	hs = h[0]
	if h[1]:
		autofree(hs)
	var a := W6.automation()
	au = a[0]
	if a[1]:
		autofree(au)
	# Etapy 4–7 (perki) + 3 gniazda; pomocnicy etapow 2–3 (2 Katow, 1 Spowiednik).
	W6.unlock_all_stages(2)
	W6.add_helper(&"executioner")
	W6.add_helper(&"executioner")
	W6.add_helper(&"confessor")
	hs.reset()
	au.reset()
	# Zapasy na 10 minut (sprzedaz Dusz to decyzja gracza – poza AC, patrz docs/mechaniki/automation.md).
	Hourglass.add_sand(3000.0, &"test")
	Run.blood = 30
	VictimSystem.start_life()
	watch_signals(Events)


func after_each() -> void:
	W6.restore()


func _simulate(seconds: float) -> int:
	var paused_frames := 0
	var t := 0.0
	while t < seconds and not Hourglass.is_life_over():
		Hourglass._process(STEP)
		VictimSystem.tick(STEP)
		TrapSystem.tick(STEP)
		au.tick(STEP)
		hs.tick(STEP)
		if Hourglass.is_paused():
			paused_frames += 1
		t += STEP
	return paused_frames


func test_full_automation_runs_without_clicks() -> void:
	# Jedyna konfiguracja gracza (raz, zapisana w Meta): co Konstruktor ma budowac.
	assert_true(au.set_auto_build(0, World.PENDULUM))
	assert_true(au.set_auto_build(1, World.PENDULUM))
	assert_true(au.set_auto_build(2, World.SCALE))
	for s in range(au.STAGE_MANUAL, au.STAGE_COUNT + 1):
		assert_true(au.is_stage_unlocked(s), "etap %d" % s)

	var paused := _simulate(SIM_SECONDS)

	assert_false(Hourglass.is_life_over(), "zycie trwa przez cala symulacje")
	assert_eq(paused, 0, "automatyzacja nie otwiera okien – piasek nie stoi")
	assert_gte(get_signal_emit_count(Events, "trap_built"), 3, "Konstruktor zbudowal pulapki")
	assert_gt(get_signal_emit_count(Events, "victim_died"), 10, "Katowie odpalaja Wyroki")
	assert_gt(get_signal_emit_count(Events, "trap_broken"), 0)
	assert_gt(get_signal_emit_count(Events, "trap_repaired") + get_signal_emit_count(Events, "trap_dismantled"), 0,
		"Mechanik/Konstruktor przywraca zepsute pulapki")
	assert_gt(get_signal_emit_count(Events, "part_crafted"), 0, "Warsztat wyrabia czesci")
	assert_gt(get_signal_emit_count(Events, "chute_dropped"), 0, "zsyp dziala")
	assert_gt(get_signal_emit_count(Events, "helper_acted"), 10)
	assert_gt(get_signal_emit_count(Events, "upkeep_paid"), 0)
	assert_gt(Run.souls, 0, "lupy zebrane (Dusze czekaja na decyzje gracza)")
	# Decyzja o Probie zostaje graczowi: Spowiednik doprowadzil ofiare, nikt jej nie rozstrzygnal.
	assert_signal_not_emitted(Events, "trial_resolved")
	assert_true(ResolveSystem.is_trial_led(2), "Proba czeka na gracza, prowadzona przez Spowiednika")
	assert_true(ResolveSystem.can_pull_trial(2))
	# Nikt nie otworzyl okien decyzji (Proba, Budowa, Koperta, wybor klasy).
	assert_signal_not_emitted(Events, "trial_opened")
	assert_signal_not_emitted(Events, "build_opened")
	assert_signal_not_emitted(Events, "envelope_opened")
	assert_signal_not_emitted(Events, "class_choice_opened")


func test_player_decides_led_trial_while_sand_flows() -> void:
	assert_true(au.set_auto_build(0, World.PENDULUM))
	assert_true(au.set_auto_build(1, World.PENDULUM))
	assert_true(au.set_auto_build(2, World.SCALE))
	_simulate(60.0)
	assert_true(ResolveSystem.is_trial_led(2))
	# Decyzja gracza: okno Proby (bez pauzy, D-051), automatyzacja dalej pracuje.
	assert_true(ResolveSystem.open_trial(2))
	var kills: int = get_signal_emit_count(Events, "victim_died")
	var sand := Hourglass.sand
	_simulate(30.0)
	assert_lt(Hourglass.sand, sand, "piasek leci w trakcie decyzji")
	assert_gt(get_signal_emit_count(Events, "victim_died"), kills, "Katowie pracuja w trakcie Proby")
	assert_true(ResolveSystem.pull_lever(2))
	assert_signal_emit_count(Events, "trial_resolved", 1)
	ResolveSystem.close_trial()
	assert_false(Hourglass.is_paused())
