# Wygląd umiejętności bossa 2 (scripts/ui/boss_fx/iron_stoker.gd): klatki taśmy rusztu, taśmy w manifeście, poza figury
# i napisy przy pasku ze stanu umiejętności.
extends GutTest

const FX := preload("res://scripts/ui/boss_fx/iron_stoker.gd")
const ART := &"boss_fig_iron_stoker"


func test_vent_frames() -> void:
	assert_eq(FX.vent_frame(0.0, 6.0), 0, "otwarcie od pierwszej klatki")
	assert_eq(FX.vent_frame(0.45, 5.55), FX.OPENING, "po otwarciu pętla")
	assert_eq(FX.vent_frame(0.45 + FX.LOOP_N / FX.FPS, 4.75), FX.OPENING, "pętla wraca na początek")
	assert_eq(FX.vent_frame(5.95, 0.05), FX.OPENING + FX.LOOP_N + FX.CLOSING - 1, "na końcu ruszt się zamyka")


func test_vent_and_charge_match_tapes() -> void:
	assert_eq(FX.OPENING + FX.LOOP_N + FX.CLOSING, int(UiAssets.entry("%s_vent" % ART)["frames"]))
	assert_eq(FX.CHARGE_N, int(UiAssets.entry("%s_charge" % ART)["frames"]))
	assert_eq(FX.FPS, float(UiAssets.entry("%s_vent" % ART)["fps"]))


func test_figure_plays_ability_pose() -> void:
	var fig := BossFigure.new()
	add_child_autofree(fig)
	fig.enter({"id": "iron_stoker", "figure": String(ART), "kind": "mini"})
	assert_true(fig._tape.has(&"charge") and fig._tape.has(&"vent"), "taśmy umiejętności w manifeście")
	fig.act = &"vent"
	fig.act_frame = 6
	fig._process(0.05)
	assert_eq([fig._tape.state, fig._tape.frame], [&"vent", 6], "poza z zewnątrz")
	fig.strike(10)
	assert_eq(fig._tape.state, &"vent", "cios nie zamyka rusztu")
	fig.act = &""
	fig._process(0.05)
	assert_ne(fig._tape.state, &"vent", "po umiejętności wraca do chodu i stania")


## Próbne mroczne wyglądy (1.01.2027): te same taśmy co zwykły; zmienia je tylko pole `figure` w data/bosses.json.
func test_dark_looks_match_the_usual_tapes() -> void:
	for look: String in ["%s_dark1" % ART, "%s_dark2" % ART]:
		assert_eq(BossFigure.art_of({"id": "iron_stoker", "figure": look, "kind": "mini"}), StringName(look))
		for s: String in ["idle", "walk", "attack", "hit", "charge", "vent", "die"]:
			var usual := UiAssets.entry("%s_%s" % [ART, s])
			var dark := UiAssets.entry("%s_%s" % [look, s])
			for key: String in ["size", "frames", "fps", "anchor", "figure_h", "hit_frame", "display_scale"]:
				assert_eq(dark[key], usual[key], "%s %s %s" % [look, s, key])
			var fr := UiAssets.sprite_frames(dark["id"])
			assert_eq(fr.get_frame_count(UiAssets.anim_name(dark["id"])), int(usual["frames"]), "%s %s" % [look, s])


func test_slow_matches_ability_data() -> void:
	var cfg := DB.boss_ability("iron_stoker")
	assert_almost_eq(FX.slow_for(1), float(cfg["steam_slow_pct"]), 0.001)
	assert_almost_eq(FX.slow_for(20), float(cfg["steam_slow_max"]), 0.001, "nie więcej niż limit")


func test_hud_texts() -> void:
	var fx := FX.new()
	fx._s = {"taken_mult": 0.7, "next_in_s": 8.2, "waiting": false, "targets": [], "slow_pct": 0.0}
	assert_eq(fx.grate_text(), tr("BOSS_IRON_STOKER_HUD_SHUT").format({"pct": 30}))
	assert_eq(fx.steam_text(), tr("BOSS_IRON_STOKER_HUD_NEXT").format({"s": 9}))
	fx._phase = "open"
	fx._s = {"taken_mult": 2.5, "next_in_s": 3.0, "waiting": false, "targets": [1, 2], "slow_pct": 0.5}
	assert_string_contains(fx.grate_text(), "×2.5")
	assert_eq(fx.steam_text(), tr("BOSS_IRON_STOKER_HUD_IN").format({"count": 2, "slow": 50}))
	fx._ground.free()
	fx._light.free()
	fx._hud.free()
	fx.free()
