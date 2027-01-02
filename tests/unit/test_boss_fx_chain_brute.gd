extends GutTest
# Wygląd walnięcia pięścią (scripts/ui/boss_fx/chain_brute.gd): klatki zamachu, komplet taśm i teksty przy pasku.

const Fx := preload("res://scripts/ui/boss_fx/chain_brute.gd")
const ART := "boss_fig_chain_brute"


func test_fist_rises_trembles_and_lands_on_time() -> void:
	var lead := float(DB.boss_ability("chain_brute")["lead_s"])
	assert_eq(Fx.charge_frame(0.0, lead), 0)
	var n := Fx.RAISE_N + Fx.TREMBLE_N
	assert_between(Fx.charge_frame(lead * 0.5, lead * 0.5), Fx.RAISE_N, n - 1, "drży z uniesioną pięścią")
	var last := n + Fx.DOWN_N - 1
	assert_eq(Fx.charge_frame(lead, 0.0), last, "w chwili ciosu pięść jest na dole")
	assert_eq(int(UiAssets.entry(StringName(ART + "_charge"))["frames"]), last + 1)


func test_boss_uses_his_own_figure_with_ability_tapes() -> void:
	var b: Dictionary = DB.bosses.filter(func(d: Dictionary) -> bool: return d["id"] == "chain_brute")[0]
	assert_eq(str(b["figure"]), ART)
	var fig := BossFigure.new()
	add_child_autofree(fig)
	fig.enter(b.merged({"kind": "mini"}))
	for s: StringName in fig._tape.STATES + fig._tape.ACTS:
		assert_true(fig._tape.has(s), "taśma %s" % s)
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/boss_fx/chain_brute.json"))
	assert_eq(int(cfg["vent"]["frames"]), int(UiAssets.entry(StringName(ART + "_vent"))["frames"]))


func test_bar_rows_have_numbers() -> void:
	var fx: Control = autofree(Fx.new())
	autofree(fx._ground)
	autofree(fx._hud)
	fx._s = {"waiting": false, "next_in_s": 8.2, "since_s": 1.5, "rush_s": 5.0}
	assert_string_contains(fx.next_text(), "9")
	assert_string_contains(fx.rush_text(), "35")
	assert_string_contains(fx.rush_text(), "4")
	fx._s["waiting"] = true
	assert_ne(fx.next_text(), "BOSS_CHAIN_BRUTE_HUD_WAIT")
