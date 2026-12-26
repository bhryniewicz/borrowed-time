# Dyspozytor efektów zaklęć (spell_fx/_hub.gd): skrypt po nazwie zaklęcia, cele i wnęka w kontekście, sprzątanie po
# pokazie; bez skryptu nic nie rusza. Zabity zaklęciem stoi do uderzenia.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const DEMO := "res://tests/scenes/spell_fx_demo/"

var _hub: Control
var _wall: WallView


func before_each() -> void:
	Settings.persist = false
	var cellar: Control = CELLAR.instantiate()
	add_child_autofree(cellar)
	_hub = cellar.find_child("SpellFxHub", true, false) as Control
	_wall = cellar.find_child("Wall", true, false) as WallView
	_hub.script_dir = DEMO
	_hub.data_dir = DEMO
	FLOW.start({"phase.boss.mini_hp": 4})
	assert_true(FLOW.until(PhaseSystem.HORDE))


func after_each() -> void:
	FLOW.stop()
	Settings.reduce_motion = false


func _cast(id: String) -> void:
	EventBus.emit(&"spell_cast", {"id": id, "count": 2, "overload": true, "applied": true, "duration_s": 0.0})


func test_script_runs_by_name_and_cleans_up() -> void:
	await wait_process_frames(3)
	_cast("demo")
	await wait_process_frames(3)
	assert_eq(_hub.running(), ["demo"] as Array[String])
	var ctx: RefCounted = _hub._runs[0]["ctx"]
	assert_eq(ctx.count, 2)
	assert_true(ctx.overload)
	assert_true(ctx.panel_rect.has_point(ctx.chamber), "wnęka na automacie")
	assert_true(ctx.field.encloses(ctx.ground), "stwory w polu gry")
	assert_eq(ctx.traps.size(), Run.machines.instances.size())
	await wait_until(func() -> bool: return _hub.running().is_empty(), 12.0)
	await wait_process_frames(2)
	assert_eq(_hub.running().size(), 0)
	assert_eq(_hub._board.get_child_count() + _hub._panel.get_child_count() + _hub._sky.get_child_count(), 0)


func test_no_script_keeps_the_old_show() -> void:
	_cast("unknown_spell")
	await wait_process_frames(3)
	assert_eq(_hub.running().size(), 0)
	assert_true(_hub._wait.is_empty())


func test_reduced_motion_finishes() -> void:
	Settings.reduce_motion = true
	_cast("demo")
	await wait_until(func() -> bool: return _hub._wait.is_empty() and _hub.running().is_empty(), 12.0)
	assert_eq(_hub.running().size(), 0)


func test_killed_figure_waits_for_the_impact() -> void:
	_wall.set_process(false)
	var ring := {"id": 900, "weight": "light", "look": "plain"}
	_wall._reset()
	_wall.sync({"rings": [ring]}, 0.0)
	_wall.keep[900] = true
	_wall.sync({"rings": [ring.merged({"id": 901}, true)]}, 0.0)
	assert_true(_wall._victims.has(900))
	assert_false((_wall._victims[901] as Damned).visible, "następca czeka")
	_wall.keep.erase(900)
	_wall.sync({"rings": [ring.merged({"id": 901}, true)]}, 0.0)
	assert_false(_wall._victims.has(900))
	assert_true((_wall._victims[901] as Damned).visible)


func test_sand_spell_pays_the_clock_at_the_impact() -> void:
	var view: BattleReelView = _hub.skin.battle
	_hub.script_dir = "res://scripts/ui/j4/spell_fx/"
	_hub.data_dir = "res://data/spell_fx/"
	_cast("bolt")
	assert_false(view.late_sand, "Piorun nie dolewa czasu")
	_cast("overtime")
	assert_true(view.late_sand)
	view._held = {&"sand": 300}
	view._release()
	assert_eq(view._late, 300, "koniec bębnów jeszcze nie dolicza")
	assert_gte(view.niche._held_ticks, 300)
	await wait_until(func() -> bool: return view._late == 0, 12.0)
	assert_eq(view._late, 0)
	assert_false(view.late_sand)
	assert_eq(view.niche._held_ticks, 0)
