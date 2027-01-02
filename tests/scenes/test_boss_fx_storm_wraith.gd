# Wygląd wyładowania bossa 9 (scripts/ui/boss_fx/storm_wraith.gd): przewodnik ma miejsce na każdej klatce taśm,
# taśmy umiejętności grają z zewnątrz, piorun zaczyna się i kończy tam, gdzie powinien.
extends GutTest

const FX := preload("res://scripts/ui/boss_fx/storm_wraith.gd")
const DATA := "res://data/boss_fx/storm_wraith.json"
const ART := &"boss_fig_storm_wraith"


func test_conductor_has_a_spot_on_every_frame() -> void:
	var spots: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))["conductor"]
	for s: String in ["idle", "walk", "attack", "hit", "die", "charge", "vent"]:
		var e := UiAssets.entry(StringName("%s_%s" % [ART, s]))
		assert_eq((spots[s] as Array).size(), int(e["frames"]), s)
		assert_eq(UiAssets.sprite_frames(StringName(e["id"])).get_frame_count(e["id"]), int(e["frames"]), s)
	assert_gt(float((spots["die"] as Array).back()[1]), -60.0, "po śmierci przewodnik leży na posadzce")


func test_ability_tapes_run_at_the_speed_of_the_script() -> void:
	for s: String in ["charge", "vent"]:
		assert_eq(FX.TAPE_FPS, float(UiAssets.entry(StringName("%s_%s" % [ART, s]))["fps"]), s)


func test_pose_follows_the_ability_state() -> void:
	var fig := BossFigure.new()
	add_child_autofree(fig)
	fig.enter({"id": "storm_wraith", "figure": String(ART), "kind": "mini"})
	var fx := FX.new()
	fx._cfg = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	fx._s = {"phase": "charge", "phase_s": 3.0, "next_in_s": 2.5, "since_s": -1.0}
	fx._pose(fig)
	assert_eq([fig.act, fig.act_frame], [&"charge", 8])
	fx._s = {"phase": "wait", "phase_s": 12.0, "next_in_s": 11.5, "since_s": 0.5}
	fx._pose(fig)
	assert_eq([fig.act, fig.act_frame], [&"vent", 8])
	fx._s["since_s"] = 3.0
	fx._pose(fig)
	assert_eq(fig.act, &"", "po rozładowaniu wraca do marszu")
	fx._ground.free()
	fx.free()


func test_bolt_joins_its_ends() -> void:
	var fx := FX.new()
	var pts := fx._jag(Vector2(10, 20), Vector2(300, 240), 7, 0.16)
	assert_eq([pts[0], pts[pts.size() - 1]], [Vector2(10, 20), Vector2(300, 240)])
	assert_eq(pts, fx._jag(Vector2(10, 20), Vector2(300, 240), 7, 0.16), "ten sam numer = ten sam rysunek")
	fx._ground.free()
	fx.free()
