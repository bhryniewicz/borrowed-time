# Film kontrolny pętli stania (Animator, 20.12.2026): postacie z manifestu na posadzce Piwnicy, każda gra
# `<id>_idle` przez UiAnim (jak Damned), poświata `_glow_1` pod spodem. Wysokość jak w grze (Damned.fig_h) × ZOOM
# dopasowany do szerokości ekranu (zbliżenie). Bez logiki gry.
# Użycie: godot --path . res://tests/scenes/fiends_idle_probe.tscn --write-movie <out>.avi --fixed-fps 60
#   --quit-after 600 [-- --ranks]   (domyślnie: Kapłan + Sukkub + 4 demony; --ranks: 17 rang w 2 rzędach)
extends Control

const MAIN_ROWS: Array = [[&"victim_priest", &"victim_succubus", &"fiend_whelp", &"fiend_stalker", &"fiend_brute",
	&"fiend_matron"]]
const RANK_ROWS: Array = [
	[&"victim_priest", &"fiend_imp_1", &"fiend_imp_2", &"fiend_imp_3", &"fiend_imp_4", &"fiend_demon_1",
		&"fiend_demon_2", &"fiend_demon_3", &"fiend_devil_1", &"fiend_devil_2", &"fiend_devil_3"],
	[&"fiend_archdevil_1", &"fiend_archdevil_2", &"fiend_archdevil_3", &"fiend_prince_1", &"fiend_prince_2",
		&"fiend_prince_3", &"fiend_lucifer"],
]
const GAP := 18.0


func _ready() -> void:
	size = Vector2(1920, 1080)
	var bg := ColorRect.new()
	bg.color = Pal.VOID_DEEP
	bg.size = size
	add_child(bg)
	var floor_tex := TextureRect.new()
	floor_tex.texture = UiAssets.texture(&"cellar_floor_v4")
	UiAssets.apply_filter(floor_tex, &"cellar_floor_v4")
	add_child(floor_tex)
	var ranks := OS.get_cmdline_user_args().has("--ranks")
	var rows: Array = RANK_ROWS if ranks else MAIN_ROWS
	var feet: Array = [500.0, 1010.0] if ranks else [930.0]
	for i in rows.size():
		_row(rows[i], feet[i])


func _base_h(id: StringName) -> float:
	return CellarArt.figure_h(id, Damned.SCALE) * Damned.FIG_ZOOM


func _width(id: StringName, h: float) -> float:
	var box := CellarArt.bbox(UiAssets.texture(id), String(id))
	return box.size.x * h / maxf(1.0, box.size.y)


func _row(ids: Array, feet_y: float) -> void:
	var total := 0.0
	for id: StringName in ids:
		total += _width(id, _base_h(id)) + GAP
	var zoom := minf(4.0, (1880.0 - GAP * ids.size()) / maxf(1.0, total - GAP * ids.size()))
	var x := 20.0
	var n := 0
	for id: StringName in ids:
		var h := _base_h(id) * zoom
		var w := _width(id, h)
		var anchor := Control.new()
		anchor.position = Vector2(roundf(x + w * 0.5), feet_y)
		add_child(anchor)
		var glow_id := StringName("%s_glow_1" % id)
		if UiAssets.has(glow_id):
			var g := TextureRect.new()
			g.texture = UiAssets.texture(glow_id)
			anchor.add_child(g)
			CellarArt.place_figure(g, g.texture, String(id), h)
		var r := TextureRect.new()
		r.texture = UiAssets.texture(id)
		anchor.add_child(r)
		CellarArt.place_figure(r, r.texture, String(id), h)
		var anim := UiAnim.new(r)
		anchor.add_child(anim)
		if anim.play(StringName("%s_idle" % id)):
			anim.show_frame((n * 5) % anim.frame_count())
		var lbl := Label.new()
		lbl.text = String(id).trim_prefix("victim_").trim_prefix("fiend_")
		lbl.add_theme_color_override(&"font_color", Pal.BONE)
		lbl.position = Vector2(-w * 0.5, 6)
		anchor.add_child(lbl)
		x += w + GAP
		n += 1
