# Komornik z dzwonami: trzy dzwony na piersi mają miejsce na każdej klatce każdej taśmy figury,
# a śmierć kończy się na posadzce.
extends GutTest

const FIG := "boss_fig_bell_bailiff"
const DATA := "res://data/boss_fx/bell_bailiff.json"


func test_bells_have_a_spot_on_every_frame() -> void:
	var spots: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))["bells"]
	for s: String in ["idle", "walk", "attack", "hit", "die"]:
		var rows: Array = spots[s]
		assert_eq(rows.size(), int(UiAssets.entry(StringName("%s_%s" % [FIG, s]))["frames"]), s)
		for row: Array in rows:
			assert_eq(row.size(), 9, s)
	var last: Array = (spots["die"] as Array).back()
	for i in 3:
		assert_between(float(last[i * 3 + 1]), -40.0, 0.0, "urwany dzwon %d leży" % i)
	assert_eq(int(UiAssets.entry(StringName(FIG + "_bell"))["frames"]), 2, "nakładka: bije, pęknięty")
