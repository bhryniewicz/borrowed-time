# Sonda karty pracownika: 5 postaci obok siebie w ×1 (CharInfoBody). Wypisuje
# etykiety wychodzące poza swoje pole albo papier i nachodzące na siebie.
# Użycie: xvfb-run … godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/char_note_probe.tscn -- --locale=pl|en --out=<plik.png> [--charges=<n>] \
#   [--marks=1]
extends Node

const GAP := 24
const EDGE := 36.0  # oderwany dolny brzeg papieru


func _ready() -> void:
	var out := ""
	var full := false
	var charges := 0  # próba innej liczby ładunków
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--locale="):
			TranslationServer.set_locale(v)
		elif a.begins_with("--out="):
			out = v
		elif a.begins_with("--charges="):
			charges = int(v)
		elif a == "--marks=1":  # najwyższa karta: komplet oznak
			full = true
	Settings.persist = false
	Save.enabled = false
	if full:
		for id in ["condemned", "butcher", "penitent", "gambler", "clockmaker"]:
			Meta.boss_stamps[id] = {}
			for at in PhaseSystem.Depth.boss_floors():
				Meta.boss_stamps[id][str(at)] = 1
			CharDoneBadge.mark_seen(StringName(id), CharDoneBadge.MAX_LEVEL)
			Meta.character_goals.get_or_add(CharacterSystem.KEY_MARKS_BY, {})[id] = ["clean", "nimbus", "sulphur"]
	var chars := CharBits.characters(GameAPI.snapshot())
	var step := int(CharInfoBody.W) + GAP
	var vp := SubViewport.new()
	vp.size = Vector2i(step * chars.size() + GAP, int(CharInfoBody.paper_size().y) + 2 * GAP)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var bg := ColorRect.new()
	bg.color = Pal.VOID_2
	bg.size = vp.size
	vp.add_child(bg)
	for i in chars.size():
		var card := CharInfoBody.card()
		card.position = Vector2(GAP + step * i, GAP)
		vp.add_child(card)
		if charges > 0:
			chars[i] = (chars[i] as Dictionary).duplicate(true)
			chars[i]["class_power"]["max"] = charges
		CharInfoBody.fill(CharInfoBody.body_of(card), chars[i])
	for i in 6:
		await get_tree().process_frame
	for i in chars.size():
		var body := CharInfoBody.body_of(vp.get_child(i + 1) as Control)
		print(chars[i]["id"], ": papier ", body.size)
		for l: Label in body.find_children("*", "Label", true, false):
			_check(l, body.size.y - EDGE)
	for l: Label in vp.find_children("*", "Label", true, false):
		for o: Label in l.get_parent().find_children("*", "Label", false, false):
			if o != l and _ink_rect(o).intersects(_ink_rect(l)):
				print("NACHODZI: ", l.text, " / ", o.text)
	vp.get_texture().get_image().save_png(out)
	print("probe char_note: ", out)
	get_tree().quit()


## Szerokość samego napisu (wysokość – tylko środek pola, bez pustych marginesów kroju).
func _ink_rect(l: Label) -> Rect2:
	var r := l.get_global_rect()
	if l.autowrap_mode != TextServer.AUTOWRAP_OFF:
		return r
	var w := l.get_theme_font(&"font").get_string_size(l.text.to_upper() if l.uppercase else l.text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size(&"font_size")).x
	var x: float = r.position.x + (r.size.x - w) * [0.0, 0.5, 1.0, 0.0][l.horizontal_alignment]
	return Rect2(x, r.get_center().y - 8, w, 16)


func _check(l: Label, bottom: float) -> void:
	var f := l.get_theme_font(&"font")
	var px := l.get_theme_font_size(&"font_size")
	var t := l.text.to_upper() if l.uppercase else l.text
	if l.autowrap_mode != TextServer.AUTOWRAP_OFF:
		print("  dół akapitu y=", roundi(l.get_global_rect().position.y - GAP + l.get_line_count()
			* (l.get_line_height() + l.get_theme_constant(&"line_spacing"))), "  ", t.left(24))
	var wrap := l.autowrap_mode != TextServer.AUTOWRAP_OFF
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if (not wrap and w > l.size.x + 0.5) or (wrap and l.get_line_count() * l.get_line_height() > l.size.y) \
			or l.get_global_rect().end.y > bottom + GAP:
		print("NIE MIEŚCI SIĘ: ", t, " ", px, " w=", w, " pole=", l.size, " wierszy=", l.get_line_count())
