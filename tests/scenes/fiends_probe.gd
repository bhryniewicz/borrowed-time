# Zrzut kontrolny nowych postaci (Grafik, 20.12.2026): Sukkub + 4 demony (art/v3/cut_fiends_20_12.py) na posadzce
# Piwnicy obok istniejących ofiar (Ksiądz, Heretyk, Medium) – ta sama wysokość ekranowa co w grze (Damned.fig_h:
# obrys × display_scale × skala 3 × FIG_ZOOM), stopy na wspólnej linii. Same sprite'y z manifestu, bez logiki gry.
# Użycie: godot --path . res://tests/scenes/fiends_probe.tscn --write-movie <out>.png --fixed-fps 5 --quit-after 3
extends Control

const IDS: Array[StringName] = [&"victim_priest", &"victim_heretic", &"victim_medium", &"victim_succubus",
	&"fiend_whelp", &"fiend_stalker", &"fiend_brute", &"fiend_matron"]
const FEET_Y := 760.0
const GAP := 40.0


func _ready() -> void:
	size = Vector2(1920, 1080)
	var bg := ColorRect.new()
	bg.color = Pal.VOID_DEEP
	bg.size = size
	add_child(bg)
	var floor_tex := TextureRect.new()
	floor_tex.texture = UiAssets.texture(&"cellar_floor_v4")
	floor_tex.position = Vector2(0, 0)
	UiAssets.apply_filter(floor_tex, &"cellar_floor_v4")
	add_child(floor_tex)
	var x := 40.0
	for id in IDS:
		var tex := UiAssets.texture(id)
		var fig_h := CellarArt.figure_h(id, Damned.SCALE) * Damned.FIG_ZOOM
		var box := CellarArt.bbox(tex, String(id))
		var w := box.size.x * fig_h / maxf(1.0, box.size.y)
		var anchor := Control.new()
		anchor.position = Vector2(roundf(x + w * 0.5), FEET_Y)
		add_child(anchor)
		if UiAssets.has(StringName("%s_glow_1" % id)):
			var g := TextureRect.new()
			g.texture = UiAssets.texture(StringName("%s_glow_1" % id))
			anchor.add_child(g)
			CellarArt.place_figure(g, g.texture, String(id), fig_h)
		var r := TextureRect.new()
		r.texture = tex
		anchor.add_child(r)
		CellarArt.place_figure(r, tex, String(id), fig_h)
		var lbl := Label.new()
		lbl.text = String(id).trim_prefix("victim_").trim_prefix("fiend_")
		lbl.add_theme_color_override(&"font_color", Pal.BONE)
		lbl.position = Vector2(-w * 0.5, 12)
		anchor.add_child(lbl)
		x += w + GAP
