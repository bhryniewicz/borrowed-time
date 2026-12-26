# Umiejetnosc Rozdzielacza klatw: Pieczec zwierciadlana. Rozdzielacz sam dzieli ciosy w sasiadow po rowno.
extends GutTest

const Flow := preload("res://tests/fixtures/ability_flow.gd")
const Phase := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const TRAP := "curse_splitter"
const OTHER := "sin_archive"

var _rec: RefCounted = null


func before_each() -> void:
	Flow.start(TRAP)
	_rec = Recorder.new([&"trap_ability_ready", &"trap_ability_cast", &"trap_ability_ended", &"zone_ended", &"trap_hit"])


func after_each() -> void:
	_rec.call("stop")
	Flow.stop()


func _param(name: String) -> float:
	return float(DB.trap_ability(TRAP)["params"][name])


func _wound(m: MachineSystem.MachineInst, part: float) -> void:
	m.hp = m.hp_max * part


func _need() -> int:
	return int(DB.trap_ability(TRAP)["trigger"]["n"])


## `times` uderzen pulapki m i jeden tick.
func _strikes(m: MachineSystem.MachineInst, times: int) -> void:
	for i in times:
		Run.traps.field.on_strike(m)
	GameAPI.advance(1)


func test_fires_after_n_strikes_of_a_neighbour() -> void:
	var t := Flow.build([TRAP, OTHER])
	var v := Flow.creature()
	GameAPI.advance(1)
	_strikes(t[1], _need() - 1)
	assert_eq(_rec.call("count", "trap_ability_ready"), 0)
	var a: Dictionary = Flow.json(t[0])["ability"]
	assert_eq([a["count"], a["need"]], [_need() - 1, _need()])
	_strikes(t[1], 1)
	var cast: Dictionary = _rec.call("of", "trap_ability_cast")[0]
	assert_eq([cast["machine"], cast["trap"], cast["ability"], cast["targets"], cast["machines"]],
		[t[0].id, TRAP, "mirror_seal", [v.id], [t[0].id]], "wszystkie zdrowe: remis bierze Rozdzielacz")
	var zone: Dictionary = Run.snapshot()["zones"][0]
	assert_eq([zone["kind"], zone["cell"], zone["hp"]], ["mirror", t[0].cells[0], int(_param("hp"))])


func test_low_life_alone_does_not_fire() -> void:
	var t := Flow.build([TRAP, OTHER])
	Flow.creature()
	_wound(t[0], 0.1)
	_wound(t[1], 0.1)
	Flow.seconds(5.0)
	assert_eq(_rec.call("count", "trap_ability_ready"), 0)


func test_shields_the_weakest_neighbour() -> void:
	var t := Flow.build([OTHER, TRAP, OTHER])
	for i in t.size():
		Flow.creature()
	_wound(t[0], 0.95)
	_wound(t[2], 0.9)
	assert_true(Flow.fire(t[1]))
	var cast: Dictionary = _rec.call("of", "trap_ability_cast")[0]
	assert_eq([cast["machine"], cast["machines"], cast["pos"]["cell"]], [t[1].id, [t[2].id], t[2].cells[0]])
	assert_eq(Run.traps.field.zones[0].cells, [t[2].cells[0]] as Array[int])


func test_tie_goes_to_the_first_neighbour() -> void:
	var t := Flow.build([OTHER, TRAP, OTHER])
	Flow.creature()
	_wound(t[0], 0.5)
	_wound(t[2], 0.5)
	assert_true(Flow.fire(t[1]))
	assert_eq(_rec.call("of", "trap_ability_cast")[0]["machines"], [t[0].id])


func test_ignores_a_trap_out_of_reach() -> void:
	var t := Flow.build([TRAP, OTHER, OTHER])
	Flow.creature()
	_wound(t[2], 0.2)
	GameAPI.advance(1)
	_strikes(t[2], _need() * 2)
	assert_eq(_rec.call("count", "trap_ability_ready"), 0, "jej uderzenia sie nie licza")
	assert_true(Flow.fire(t[0]))
	assert_eq(_rec.call("of", "trap_ability_cast")[0]["machines"], [t[0].id], "i lustra nie dostaje")


func test_waits_loaded_for_an_empty_hall_only() -> void:
	var t := Flow.build([TRAP, OTHER])
	_wound(t[1], 0.3)
	assert_false(Flow.fire(t[0]), "pusta sala")
	assert_eq(Flow.json(t[0])["ability"]["ready_in_s"], 0.0)
	Flow.creature()
	GameAPI.advance(1)
	var cast: Dictionary = _rec.call("of", "trap_ability_cast")[0]
	assert_eq([cast["machines"], cast["targets"]], [[t[1].id], []], "stwor stoi przy zdrowej, lustro ma najslabsza")


func test_strikes_do_not_count_while_broken_or_active() -> void:
	var t := Flow.build([TRAP, OTHER])
	Flow.creature()
	assert_true(Flow.fire(t[0]))
	_strikes(t[1], _need())
	assert_eq(Flow.ability(t[0]).progress, 0.0, "lustro stoi")
	Run.machines.break_down(t[0])
	GameAPI.advance(1)
	_strikes(t[1], _need())
	assert_eq(Flow.ability(t[0]).progress, 0.0, "zepsuty")


## Najkrotsza zwykla fala (pierwsza na 1. pietrze) bez pomocy testu: prawdziwe zrzuty, zycie, dojscie
## i uderzenia; najwolniejsza pulapka startowa, sama i z Pompa. Przerwa nie moze zjesc jedynego odpalenia.
func test_typical_wave_with_slow_neighbours_still_fires() -> void:
	_waves(["horn_crusher", TRAP])
	_waves(["horn_crusher", TRAP, "salt_pump"])


## Najszybszy sasiad bijacy bez przerwy: lustro stoi najwyzej okolo 1/3 walki.
func test_fast_neighbour_keeps_the_mirror_a_third_of_the_fight() -> void:
	var t := Flow.build([TRAP, "sacred_light"])
	Flow.creature(0.0, 1000000.0)
	Flow.creature(0.0, 1000000.0)
	var up := 0
	var ticks := DB.balance.s_to_ticks(190.0)
	for i in ticks:
		GameAPI.advance(1)
		up += int(Flow.ability(t[0]).is_active())
	var share := float(up) / ticks
	gut.p("lustro stoi %.0f%% walki" % (share * 100.0))
	assert_between(share, 0.2, 0.34)


func test_strikes_do_not_count_during_the_break() -> void:
	var t := Flow.build([TRAP, OTHER])
	Flow.creature()
	assert_true(Flow.fire(t[0]))
	Flow.seconds(float(DB.trap_ability(TRAP)["duration_s"]) + 0.1)
	_strikes(t[1], _need())
	assert_eq(Flow.ability(t[0]).progress, 0.0)
	assert_between(float(Flow.json(t[0])["ability"]["ready_in_s"]), _break_s() - 1.0, _break_s(), "pasek pokazuje przerwe")
	Flow.seconds(_break_s())
	_strikes(t[1], _need())
	assert_eq(_rec.call("count", "trap_ability_cast"), 2)


func _break_s() -> float:
	return float(DB.trap_ability(TRAP)["trigger"]["cooldown_s"])


func _waves(traps: Array) -> void:
	Flow.stop()
	var floors: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/floors.json"))
	var plan: Dictionary = floors["plans"][0][0]
	var limit := DB.balance.s_to_ticks(300.0)
	for life_seed: int in [1, 2, 3, 4, 5]:
		Phase.start({"phase.traps.abilities": true, "phase.traps.abilities_only": [TRAP]},
			[[plan.duplicate(), {"kind": "horde", "count": 1}]], life_seed)
		Flow.build(traps)
		Phase.act(&"start_wave")
		var from := Run.life_time_ticks
		var before: int = _rec.call("count", "trap_ability_cast")
		while Run.is_alive and Run.phase.phase == PhaseSystem.WAVE and Run.life_time_ticks - from < limit:
			GameAPI.advance(1)
		var casts: int = _rec.call("count", "trap_ability_cast") - before
		var took := DB.balance.ticks_to_s(Run.life_time_ticks - from)
		gut.p("seed %d: %d odpalen w %.0f s, faza %s" % [life_seed, casts, took, Run.phase.phase])
		assert_ne(Run.phase.phase, PhaseSystem.WAVE, "fala skonczona")
		assert_gte(casts, 1, "%s seed %d" % [traps, life_seed])
		Phase.stop()


## [zycie stracone przez pulapke, zycie stracone przez stwora] po 5 s bicia 2/s.
func _fight(with_mirror: bool) -> Array[float]:
	Flow.stop()
	Flow.start(TRAP if with_mirror else "brak")
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var v := Flow.creature(2.0)
	_wound(m, 0.5)
	if with_mirror:
		assert_true(Flow.fire(m))
	assert_eq(Run.traps.field.zones.size(), 1 if with_mirror else 0)
	var before := m.hp
	Flow.seconds(5.0)
	return [before - m.hp, Flow.HP - v.hp]


func test_mirror_changes_the_fight() -> void:
	var plain := _fight(false)
	assert_almost_eq(plain[0], 10.0, 0.2, "2 na s × 5 s")
	assert_eq(plain[1], 0.0)
	var mirror := _fight(true)
	assert_almost_eq(mirror[0], 10.0 * (1.0 - _param("absorb")), 0.2)
	# ostatni puls moze jeszcze czekac: najwyzej 1 s kolcow
	assert_between(mirror[1], 4.0 * 2.0 * _param("thorns") - 0.2, 5.0 * 2.0 * _param("thorns") + 0.2)
	assert_eq(_rec.call("of", "trap_hit")[0]["effect"], "ability:thorns")


func test_mirror_can_kill_the_attacker() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var v := Flow.creature(2.0, 5.0)
	assert_true(Flow.fire(m))
	Flow.seconds(4.0)
	assert_eq(Run.chute.ring_of(v.id), -1)


func test_heavy_blows_break_the_mirror() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	Flow.creature(_param("hp"))
	_wound(m, 0.5)
	assert_true(Flow.fire(m))
	Flow.seconds(1.0 / _param("absorb") + 0.2)
	assert_eq(_rec.call("of", "zone_ended")[0]["reason"], "broken")
	assert_eq(_rec.call("of", "trap_ability_ended")[0]["reason"], "zone_gone")
	assert_false(MachineHealth.is_broken(m))


func test_expires_and_returns_after_next_strikes() -> void:
	var t := Flow.build([TRAP, OTHER])
	var v := Flow.creature()
	assert_true(Flow.fire(t[0]))
	Flow.seconds(float(DB.trap_ability(TRAP)["duration_s"]) + 0.1)
	assert_eq(_rec.call("of", "trap_ability_ended")[0]["reason"], "expired")
	assert_true(Run.traps.field.zones.is_empty())
	v.attack = 1.0
	var hp := v.hp
	Flow.seconds(3.0)
	assert_eq(v.hp, hp, "bez lustra nic nie wraca")
	Flow.seconds(_break_s())
	_strikes(t[1], _need())
	assert_eq(_rec.call("count", "trap_ability_cast"), 2)


func test_mirror_goes_with_the_trap_it_guards() -> void:
	var t := Flow.build([TRAP, OTHER])
	Flow.creature()
	Flow.creature()
	_wound(t[1], 0.3)
	assert_true(Flow.fire(t[0]))
	assert_eq(Run.traps.field.zones.size(), 1)
	Run.machines.break_down(t[1])
	GameAPI.advance(2)
	assert_true(Run.traps.field.zones.is_empty())
	assert_eq(_rec.call("of", "trap_ability_ended")[0]["reason"], "target_lost")


func test_description_has_numbers_from_data() -> void:
	var text := TextFmt.text(DB.trap_ability(TRAP))
	assert_false(text.contains("{"), text)
	assert_true(text.contains(str(int(_param("hp")))), text)
	assert_true(text.contains(str(_need())), text)
