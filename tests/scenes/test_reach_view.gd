# Skutki dojścia stwora do Maszyny na ekranie: znak i liczba na Maszynie, zgaszenie, gest stwora, lot zabranego czasu,
# obrys Maszyn w zasięgu wspierającej, fala soli w kole zasięgu.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const VIEW := preload("res://scenes/ui/components/machine_view.tscn")
const DAMNED := preload("res://scenes/ui/components/damned.tscn")
const SALT := preload("res://scripts/ui/trap_abilities/salt_pump.gd")
const LOSS := preload("res://scripts/ui/time_loss_fx.gd")


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = false


func after_each() -> void:
	if Run.is_alive:
		FLOW.stop()


func _view(extra: Dictionary) -> MachineView:
	var d := DB.machine(&"salt_pump") as MachineDef
	var m := {"id": 1, "def": "salt_pump", "state": "idle", "working": false, "speed": 1.0, "hp": 10, "hp_max": 10}
	var v := VIEW.instantiate() as MachineView
	add_child_autofree(v)
	v.setup(m.merged(TrapSystem.def_json(d)).merged(extra, true))
	return v


func test_disabled_machine_goes_dark_with_seconds() -> void:
	var v := _view({"disabled_s": 2.4})
	assert_eq(v.state_tag.texts(), [tr("UI_MACHINE_OFF_FMT").format({"n": 3})])
	assert_true(v._anim.paused)
	v.health._process(1.0)
	assert_eq(v.health.off, 1.0)
	v.sync(v.machine.merged({"disabled_s": 0.0}, true))
	v.health._process(1.0)
	assert_false(v.state_tag.visible)
	assert_false(v._anim.paused)
	assert_eq(v.health.off, 0.0)


func test_slowed_machine_shows_percent_and_works_slower() -> void:
	var v := _view({"slowed_s": 3.0, "slow_pct": 0.4})
	assert_eq(v.state_tag.texts(), [tr("UI_MACHINE_SLOW_FMT").format({"n": 40})])
	assert_almost_eq(v._anim.speed_scale, 0.6, 0.001)
	v.sync(v.machine.merged({"disabled_s": 1.0}, true))
	assert_eq(v.state_tag.texts().size(), 2, "oba stany naraz")
	v.sync(v.machine.merged({"broken": true}, true))
	assert_false(v.state_tag.visible, "zepsuta ma swój znak")


func test_machine_held_by_the_boss_shows_no_seconds() -> void:
	var v := _view({"disabled_s": 0.1, "disabled_held": true, "slowed_s": 0.1, "slowed_held": true, "slow_pct": 0.3})
	assert_eq(v.state_tag.texts(), ["", tr("UI_MACHINE_SLOW_FMT").format({"n": 30})], "bez „1 s”")
	assert_true(v.state_tag._rows.all(func(r: Dictionary) -> bool: return r["held"] and r["left"] == 0.0))


func test_every_effect_has_its_own_gesture() -> void:
	for effect: StringName in VictimDef.REACH_EFFECTS:
		if effect == &"break":
			continue
		var d := DAMNED.instantiate() as Damned
		d.set_victim({"id": 1, "weight": "light"})
		add_child_autofree(d)
		d.gesture(effect, 1.0)
		assert_eq(d._act, effect)
		assert_true(UiAssets.has(Damned.SIGNS[effect]), String(effect))
		d._process(0.2)
		assert_gt(d._figure.position.x, 0.0, "sięga do Maszyny")
		for i in 40:
			d._process(0.05)
		assert_eq(d._act, &"", "gest się kończy")


func test_stolen_time_flies_to_the_clock() -> void:
	FLOW.start({"phase.paths.enabled": true}, [[{"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}]])
	var cellar := CELLAR.instantiate()
	add_child_autofree(cellar)
	assert_true(FLOW.act(&"start_wave"))
	GameAPI.advance(DB.balance.s_to_ticks(3.0))
	await wait_process_frames(3)
	var fx := cellar.find_child("TimeLossFx", true, false) as LOSS
	var v: VictimSystem.VictimInst = Run.chute.waiting()[0]
	var p := {"victim": v.id, "machine": Run.machines.instances[0].id, "lost_s": 0.0}
	EventBus.time_stolen.emit(p)
	assert_eq(fx.count(), 0, "nic nie zabrał")
	EventBus.time_stolen.emit(p.merged({"lost_s": 2.0}, true))
	assert_eq(fx.count(), 1)
	fx._process(2.0)
	assert_eq(fx.count(), 0)
	assert_true(fx._niche._drop_lit(), "licznik czerwony")


func test_supporting_trap_outlines_machines_in_range() -> void:
	FLOW.start({"phase.paths.enabled": true}, [[{"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}]])
	Run.schematics.grant(&"relic_mill", &"debug")
	Run.earn(&"blood", 1000, &"test")
	var cellar := CELLAR.instantiate()
	add_child_autofree(cellar)
	await wait_process_frames(2)
	var mode: Control = cellar.get_node(^"Nests").mode
	var v := (cellar.get_node(^"%Floor") as FloorView).view(Run.machines.instances[0].id)
	mode.build(&"relic_mill")
	mode._point(1)
	assert_true(v.aided)
	mode._point(7)
	assert_false(v.aided)
	mode._point(1)
	mode.cancel()
	assert_false(v.aided)


func test_salt_wave_stays_in_the_range_circle() -> void:
	var w := SALT.Wave.new()
	autofree(w)
	var ctx := load("res://scripts/ui/trap_abilities/_ctx.gd").new() as RefCounted
	ctx.set(&"cfg", JSON.parse_string(FileAccess.get_file_as_string("res://data/trap_ability_fx/salt_pump.json")))
	w.setup(ctx, 420.0, Vector2(700, 700))
	assert_eq(w.get_rect(), Rect2(280, 280, 840, 840))
	w._t = 0.5
	w._apply()
	assert_lte(float(w._mat.get_shader_parameter(&"front")), 420.0)
