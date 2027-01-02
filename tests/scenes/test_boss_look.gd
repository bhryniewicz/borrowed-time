# Wspólny wygląd losowych bossów (28.12.2026): własny medalion na pasku życia, postać z cyframi bez odbijania,
# jaśniejsze ciemne postacie i zwinięta tabliczka zapowiedzi, która rozwija się po kliknięciu.
extends GutTest

const PREVIEW := preload("res://scripts/ui/boss_fx/_preview.gd")
const HUB := preload("res://scripts/ui/boss_fx/_hub.gd")
const DARK: Array[StringName] = [&"boss_fig_turned_back"]


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = false


func test_every_random_boss_has_its_own_medal() -> void:
	for b: Dictionary in DB.bosses:
		var id := str(b["id"])
		assert_eq(PhaseBossBar.medal_of({"id": id, "kind": "mini"}), StringName("boss_bar_medal_%s" % id), id)
	assert_eq(PhaseBossBar.medal_of({"id": "nie_ma", "kind": "main"}), &"boss_bar_medal_main", "zapas po rodzaju")


func test_figure_with_digits_never_flips() -> void:
	for row: Array in [["boss_fig_triple_seven", 1.0], ["boss_fig_overtime", -1.0]]:
		var fig := BossFigure.new()
		add_child_autofree(fig)
		fig.enter({"figure": row[0], "kind": "mini"})
		fig.walk_to(Vector2(600, 500), 5.0, -1.0)
		fig._process(0.1)
		assert_eq(fig._body.scale.x, float(row[1]), row[0])
		assert_eq(fig.face, float(row[1]), "efekty umiejętności patrzą tak samo")


func test_chest_has_a_spot_on_every_frame() -> void:
	for id: String in ["overtime", "triple_seven"]:
		var spots: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/boss_fx/%s.json" % id))["chest"]
		for s: String in ["idle", "walk", "attack", "hit"]:
			var e := UiAssets.entry(StringName("boss_fig_%s_%s" % [id, s]))
			assert_eq((spots[s] as Array).size(), int(e["frames"]), "%s %s" % [id, s])


func test_clog_effects_have_a_spot_on_every_frame() -> void:
	var spots: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/boss_fx/the_clog.json"))
	for key: String in ["shoulder", "belly"]:
		for s: String in ["idle", "walk", "attack", "hit"]:
			assert_eq((spots[key][s] as Array).size(),
				int(UiAssets.entry(StringName("boss_fig_the_clog_%s" % s))["frames"]), "%s %s" % [key, s])


func test_dark_figures_are_brighter_and_die_without_outline() -> void:
	for id in DARK:
		var fig := BossFigure.new()
		add_child_autofree(fig)
		fig.enter({"figure": String(id), "kind": "mini"})
		var common := float(DB.balance.get_value("ui.creature_look.boss_gain", 0.0))
		assert_gt(float(fig._mat.get_shader_parameter(&"gain")), common, String(id))
		assert_true(fig._mat.get_shader_parameter(&"outline"), String(id))
		fig.die()
		assert_false(fig._mat.get_shader_parameter(&"outline"), "rozpad bez konturu")


## Próbne przyciemnione figury (2.01.2027, art/v3/three/boss_figures/_mat/ciemniej.py): chód i postój jak w zwykłych.
func test_darker_figures_match_the_usual_tapes() -> void:
	for b: Dictionary in DB.bosses:
		var usual := String(BossFigure.art_of(b))
		var dark := usual + "_ciemny"
		if usual == "boss_fig_iron_stoker":  # ma własny wariant: bordo
			continue
		assert_eq(BossFigure.art_of({"figure": dark}), StringName(dark), dark)
		for s: String in ["idle", "walk"]:
			var e := UiAssets.entry("%s_%s" % [dark, s])
			for key: String in ["size", "frames", "fps", "anchor", "figure_h"]:
				assert_eq(e[key], UiAssets.entry("%s_%s" % [usual, s])[key], "%s %s %s" % [dark, s, key])
			assert_eq(UiAssets.sprite_frames(e["id"]).get_frame_count(UiAssets.anim_name(e["id"])), int(e["frames"]), dark)


## Bez bossa albo umiejętności dyspozytor nic nie otwiera i nie zgłasza błędów.
func test_hub_without_a_boss_stays_quiet() -> void:
	var hub: Control = autofree(HUB.new())
	autofree(hub.under)
	autofree(hub.told)
	for boss: Dictionary in [{}, {"ability": {}}, {"ability": ""}, {"ability": null}]:
		hub.sync({"phase": {"boss": boss}}, 0.1)
		assert_null(hub._fx, str(boss))


func test_preview_is_one_line_until_clicked() -> void:
	var hud := PhaseHud.new()
	hud.size = Vector2(1401, 1080)
	add_child_autofree(hud)
	var hub: Control = autofree(Hub.new())
	hub.hud = hud
	add_child(hub)
	var sheet := PREVIEW.new()
	hud.add_child(sheet)
	sheet.setup(hub)
	var row := {"icon": "icon_kill", "text_key": "BOSS_OVERTIME_HELD", "args": {}}
	var ability := {"id": "overtime", "preview": [row, row, row]}
	var snap := {"phase": {"phase": "horde_ready", "boss": {"ability": ability}}}
	sheet.update(snap)
	assert_true(sheet.visible)
	assert_false(sheet.is_open())
	assert_lt(sheet.size.y, 60.0, "jedna linia")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	sheet._gui_input(click)
	sheet.update(snap)
	assert_true(sheet.is_open())
	snap["phase"]["phase"] = "horde"
	sheet.update(snap)
	assert_false(sheet.visible, "w walce znika")


class Hub:
	extends Control
	var hud: PhaseHud
