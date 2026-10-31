# AC M2: "da sie przezyc dluzej niz 3:00, sprzedajac Dusze".
# Symulacja: stale tiki Hourglass/TrapSystem/VictimSystem, gracz-bot uzywa tych samych metod co UI.
extends GutTest

const World := preload("res://tests/fixtures/m2_world.gd")
const DT := 0.25
const TARGET_S := 180.0
const MAX_S := 1200.0


func before_each() -> void:
	World.reset_world()
	VictimSystem.start_life()
	watch_signals(Events)


func after_each() -> void:
	World.restore_world()


# Jeden "ruch" gracza: rozbierz zepsuta, zbuduj co sie da, wprowadz ofiare, pociagnij, sprzedaj Dusze.
func _player_step() -> void:
	var n := Run.nest(0)
	if n.broken:
		TrapSystem.dismantle(0)
	if not n.has_trap():
		for id in [World.PENDULUM, World.TRAPDOOR]:
			if TrapSystem.can_build(0, id):
				TrapSystem.open_build(0)
				TrapSystem.request_build(0, id)
				TrapSystem.close_build()
				break
	VictimSystem.admit(0)
	ResolveSystem.pull_lever(0)
	while DemonShop.sell_soul():
		pass


func _simulate() -> float:
	var t := 0.0
	while t < MAX_S and not Hourglass.is_life_over():
		_player_step()
		Hourglass._process(DT)
		TrapSystem._process(DT)
		VictimSystem._process(DT)
		t += DT
	return t


func test_survive_over_3_minutes_selling_souls() -> void:
	var t := _simulate()
	gut.p("przezyte: %.1f s, zabite: %d" % [t, Run.victim_counter])
	assert_gt(t, TARGET_S)
	assert_true(get_signal_emit_count(Events, "soul_sold") > 0)
	assert_false(Hourglass.is_paused(), "okno Budowy zamkniete")


func test_without_selling_life_ends_at_start_sand() -> void:
	# kontrola: bez dzialan gracza zycie trwa start_sand / sand_rate
	var t := 0.0
	while t < MAX_S and not Hourglass.is_life_over():
		Hourglass._process(DT)
		VictimSystem._process(DT)
		t += DT
	assert_almost_eq(t, Run.stat(&"start_sand") / Run.stat(&"sand_rate"), DT)
	assert_signal_emitted(Events, "life_ended")
