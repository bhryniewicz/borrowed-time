# Zaklęcia do odblokowania na sali (spell_fx/_hall_bonds.gd): łańcuchy Wspólnej winy czekają na uderzenie pieczęci,
# leżą pod stworami i znikają z końcem zaklęcia; szarpanina wychodzi w chwili ciosu; taśmy i liczby są na miejscu.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const SPELLS: Array[String] = ["rat_race", "shared_blame", "brainstorm", "time_bomb"]

var _hub: Control


func before_each() -> void:
	Settings.persist = false
	var cellar: Control = CELLAR.instantiate()
	add_child_autofree(cellar)
	_hub = cellar.find_child("SpellFxHub", true, false) as Control
	FLOW.start({"phase.boss.mini_hp": 5000})
	assert_true(FLOW.until(PhaseSystem.HORDE))
	for i in 2:
		var v := Run.victims.make_victim(&"medium", &"plain")
		assert_true(Run.chute.land_victim(v))
		v.dist = 160.0 + 90.0 * i


func after_each() -> void:
	FLOW.stop()
	Settings.reduce_motion = false


func _start(id: String) -> void:
	var effect: Dictionary = DB.balance.get_value("battle_reels.spells.%s.effect" % id)
	var timer: RefCounted = Run.battle.blame if id == "shared_blame" else Run.battle.brawl
	assert_true(timer.start(effect, StringName("spell:" + id)))


func test_tapes_exist_and_are_in_the_manifest() -> void:
	for id in SPELLS:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/spell_fx/%s.json" % id))
		assert_true(_hub.has_fx(id), id)
		for phase: String in d["tapes"]:
			var t: Dictionary = d["tapes"][phase]
			var tex := load(t["file"]) as Texture2D
			assert_eq(tex.get_width(), int(t["frame_w"]) * int(t["cols"]), phase)
			assert_gte(tex.get_height(), int(t["frame_h"]) * ceili(float(t["frames"]) / float(t["cols"])), phase)
			assert_true(UiAssets.has(StringName(str(t["file"]).get_file().get_basename())), phase)
		assert_string_contains(str(UiAssets.entry(StringName("reel_sym_" + id))["file"]), id)


func test_chains_wait_for_the_seal_and_leave_with_the_spell() -> void:
	await wait_process_frames(3)
	_start("shared_blame")
	await wait_process_frames(3)
	assert_false(_hub.bonds.shown(), "czeka na bębny")
	_hub.bonds.release("shared_blame")
	await wait_process_frames(3)
	assert_true(_hub.bonds.shown())
	assert_eq(_hub.bonds._web.get_parent(), _hub._low, "pod stworami i pułapkami")
	Run.battle.blame.stop()
	await wait_until(func() -> bool: return not _hub.bonds.shown(), 3.0)
	assert_false(_hub.bonds.shown())


func test_reduced_motion_shows_still_chains_without_jolts() -> void:
	Settings.reduce_motion = true
	await wait_process_frames(3)
	_start("shared_blame")
	await wait_process_frames(3)
	assert_true(_hub.bonds.shown())
	var before: int = _hub._board.get_child_count()
	EventBus.emit(&"shared_blame_paid", {"victims": _ids(), "source": "spell:shared_blame"})
	EventBus.emit(&"hall_brawl_hit", {"pairs": [_ids()], "source": "spell:rat_race"})
	assert_eq(_hub._board.get_child_count(), before)


func test_blow_draws_a_scuffle_between_the_pair() -> void:
	await wait_process_frames(4)
	var ids := _ids()
	assert_gte(ids.size(), 2)
	var before: int = _hub._board.get_child_count()
	EventBus.emit(&"hall_brawl_hit", {"pairs": [[ids[0], ids[1]], [ids[1], ids[0]]], "source": "spell:rat_race"})
	assert_gte(_hub._board.get_child_count(), before + 2, "szramy na obu")


# --- Bomba zegarowa (_hall_bomb.gd) -----------------------------------------------------------------------------

func _plant() -> void:
	assert_true(Run.battle.bomb.start(DB.balance.get_value("battle_reels.spells.time_bomb.effect"), &"spell:time_bomb"))


func _explode() -> Dictionary:
	Run.battle.bomb.bombs[0]["left"] = 1
	var got := {}
	EventBus.hall_bomb_exploded.connect(func(p: Dictionary) -> void: got.merge(p), CONNECT_ONE_SHOT)
	GameAPI.advance(1)
	return got


func test_bomb_falls_ticks_and_blows_up_with_the_logic() -> void:
	await wait_process_frames(3)
	_plant()
	assert_true(_hub.bomb.ticking())
	var b: Dictionary = _hub.bomb._bombs.values()[0]
	assert_lt(float(b["t"]), 0.0, "najpierw spada")
	assert_eq(_hub.bomb._low.get_parent(), _hub._low, "tarcza pod stworami i pułapkami")
	await wait_until(func() -> bool: return float(b["t"]) > 0.0, 3.0)
	watch_signals(_hub.bomb)
	var board: int = _hub._board.get_child_count()
	var hit := _explode()
	assert_signal_emitted_with_parameters(_hub.bomb, "burst", [true])
	assert_false(_hub.bomb.ticking())
	var hurt: int = (hit["victims"] as Array).size() + (hit["outside"] as Array).size()
	assert_gt(hurt, 0)
	assert_gte(_hub._board.get_child_count(), board + hurt, "błysk na każdym trafionym")


func test_bomb_dial_lies_at_the_place_from_the_logic() -> void:
	await wait_process_frames(3)
	EventBus.emit(&"hall_bomb_placed", {"id": 77, "left_s": 3.0, "x": 900.0, "y": 600.0, "radius_px": 240.0, "damage": 1.0,
		"outside_pct": 0.4, "every_s": 1.0, "source": "spell:time_bomb"})
	var b: Dictionary = _hub.bomb._bombs[77]
	assert_almost_eq(b["at"], _hub._point(_hub.wall, Vector2(900, 600)), Vector2(2, 2))
	assert_eq(float(b["radius"]), 240.0, "tarcza = zasięg")


func test_bomb_leaves_without_a_blast_when_the_fight_ends() -> void:
	await wait_process_frames(3)
	_plant()
	watch_signals(_hub.bomb)
	var low: int = _hub._low.get_child_count()
	Run.battle.bomb.stop()
	assert_signal_emitted_with_parameters(_hub.bomb, "burst", [false])
	assert_false(_hub.bomb.ticking())
	assert_eq(_hub._low.get_child_count(), low, "nic nie osmaliło posadzki")


func test_bomb_from_a_saved_game_stands_at_once() -> void:
	await wait_process_frames(3)
	_plant()
	_hub.bomb.clear()
	await wait_process_frames(2)
	assert_true(_hub.bomb.ticking())
	assert_gte(float(_hub.bomb._bombs.values()[0]["t"]), 0.0)


func test_bomb_with_reduced_motion_is_calm() -> void:
	Settings.reduce_motion = true
	await wait_process_frames(3)
	_plant()
	assert_gte(float(_hub.bomb._bombs.values()[0]["t"]), 0.0, "stoi od razu")
	var board: int = _hub._board.get_child_count()
	_explode()
	assert_eq(_hub._board.get_child_count(), board + 1, "sam nieruchomy dym: bez błysków i odłamków")
	await wait_process_frames(2)
	assert_false(_hub.bomb.ticking())


func _ids() -> Array:
	return _hub._targets().map(func(d: Dictionary) -> int: return int(d["id"]))
