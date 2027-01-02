# Wygląd Kapelana (scripts/ui/boss_fx/censer_priest.gd): własna figura z kompletem taśm, klatki umiejętności i miejsca
# kadzielnicy zgodne z manifestem, znaki leczenia po wybiciu.
extends GutTest

const FX := preload("res://scripts/ui/boss_fx/censer_priest.gd")
const ID := "censer_priest"
const ART := "boss_fig_censer_priest"


func _frames(tape: String) -> int:
	return int(UiAssets.entry("%s_%s" % [ART, tape])["frames"])


func test_boss_has_its_own_figure() -> void:
	var fig := BossFigure.new()
	add_child_autofree(fig)
	for b: Dictionary in DB.bosses:
		if b["id"] == ID:
			assert_eq(BossFigure.art_of(b), StringName(ART))
	fig.enter({"id": ID, "figure": ART, "kind": "mini"})
	for s: StringName in fig._tape.STATES + fig._tape.ACTS:
		assert_true(fig._tape.has(s), "taśma %s" % s)
		var rect: Rect2 = fig._tape._sets[s]["rect"]
		var e := UiAssets.entry("%s_%s" % [ART, s])
		assert_almost_eq(rect.size.y * float(e["figure_h"]) / float(e["size"][1]), fig._px.y, 2.0, "skala %s" % s)


func test_ability_frames_match_tapes() -> void:
	assert_eq(FX.CHARGE_N, _frames("charge"))
	assert_eq(FX.VENT_N, _frames("vent"))
	assert_eq(FX.VENT_FPS, float(UiAssets.entry("%s_vent" % ART)["fps"]))
	assert_eq([FX.charge_frame(0.0), FX.charge_frame(0.5), FX.charge_frame(1.0)], [0, 12, 23])


func test_censer_place_on_every_frame() -> void:
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FX.DATA))
	for tape: String in ["idle", "walk", "attack", "hit", "charge", "vent"]:
		assert_eq((cfg["censer"][tape] as Array).size(), _frames(tape), tape)


func test_smoke_fills_the_circle() -> void:
	for i in FX.PUFFS:
		assert_lt(FX.spread(i, FX.PUFFS).length(), 1.0)
	assert_gt(FX.spread(FX.PUFFS - 1, FX.PUFFS).length(), 0.95)


func test_swing_leaves_signs() -> void:
	var fx := FX.new()
	fx._feet = Vector2(600, 500)
	fx._on_fired({"boss": "overtime", "creatures": [1]})
	assert_eq(fx._signs.size(), 0, "cudza umiejętność")
	fx._on_fired({"boss": ID, "creatures": [3, 5], "boss_healed": 12.0, "smoke_px": 300})
	assert_eq(fx._signs.map(func(r: Dictionary) -> int: return r["id"]), [3, 5, -1])
	assert_eq(fx._signs[0]["text"], "+%d%%" % int(DB.boss_ability(ID)["heal_pct"]))
	assert_eq(fx._signs[2]["text"], "+12")
	assert_eq(fx._wave_t, 0.0)
	fx._on_fired({"boss": ID, "creatures": [], "boss_healed": 0.0, "smoke_px": 300})
	assert_eq(fx._signs.size(), 3, "pusty dym niczego nie leczy")
	fx._ground.free()
	fx.free()
