# Odznaka ukończenia na karcie postaci (CharDoneBadge): komplet tekstur pary, poziom z Meta, dymek, jednorazowa
# animacja nowego poziomu i „Ogranicz ruch”, miejsce na druku.
extends GutTest


func before_each() -> void:
	Meta.reset()
	CharDoneBadge.forget_seen()
	Settings.reduce_motion = false
	var at := PhaseSystem.Depth.boss_floors()
	Meta.boss_stamps = {"butcher": {str(at[0]): 1}, "penitent": {str(at[0]): 4, str(at[1]): 1}}


func after_each() -> void:
	Meta.reset()
	CharDoneBadge.forget_seen()
	Settings.reduce_motion = false


func _badge(id: StringName) -> CharDoneBadge:
	var b := CharDoneBadge.new()
	b.show_for(id)
	add_child_autofree(b)
	return b


func test_pair_has_all_textures() -> void:
	for lvl in CharDoneBadge.MAX_LEVEL + 1:
		for small: bool in [true, false]:
			var id := CharDoneBadge.tex_id(lvl, small)
			assert_true(UiAssets.has_file(id), String(id))
	if CharDoneBadge.has_gain():  # taśma zdobycia nieobowiązkowa
		assert_true(UiAssets.has_file(CharDoneBadge.gain_id()))
		assert_gt(CharDoneBadge.frames(), 1)


func test_level_from_meta() -> void:
	assert_eq(CharDoneBadge.level_of(&"condemned"), 0)
	assert_eq(CharDoneBadge.level_of(&"butcher"), 1)
	assert_eq(CharDoneBadge.level_of(&"penitent"), 2)


func test_level_survives_save_roundtrip() -> void:
	var d: Dictionary = JSON.parse_string(JSON.stringify(Meta.to_dict()))
	Meta.reset()
	Meta.load_from_dict(d)
	assert_eq(CharDoneBadge.level_of(&"penitent"), 2)


func test_new_level_plays_once() -> void:
	var b := _badge(&"penitent")
	assert_true(b.animating(), "nowy poziom – animacja")
	assert_eq(b._shown, 0, "przed przybiciem widać dotychczasowy stan")
	await wait_seconds(CharDoneBadge.PRESS_AT + CharDoneBadge.PRESS_S + CharDoneBadge.GAIN_AT + 1.0)
	assert_false(b.animating())
	assert_eq([b._shown, b._frame, b.scale], [2, -1, Vector2.ONE])
	assert_eq(CharDoneBadge.seen_level(&"penitent"), 2)
	var again := _badge(&"penitent")
	assert_false(again.animating(), "drugi raz bez animacji")
	assert_eq(again._shown, 2)


func test_empty_has_no_animation() -> void:
	assert_false(_badge(&"condemned").animating())


func test_reduce_motion_shows_final_state() -> void:
	Settings.reduce_motion = true
	var b := _badge(&"penitent")
	assert_false(b.animating())
	assert_eq([b._shown, b._frame], [2, -1])
	assert_eq(CharDoneBadge.seen_level(&"penitent"), 2, "zapamiętany bez animacji")


func test_lower_level_resets_seen() -> void:
	CharDoneBadge.mark_seen(&"butcher", 2)
	_badge(&"butcher")
	assert_eq(CharDoneBadge.seen_level(&"butcher"), 1, "nowe konto – niższy poziom zapamiętany")


func test_tooltip_explains_level() -> void:
	for id: StringName in [&"condemned", &"butcher", &"penitent"]:
		var b := _badge(id)
		var key := "UI_CHAR_DONE_%d" % b.level
		assert_ne(tr(key), key)
		assert_ne(tr(key + "_DESC"), key + "_DESC")
		assert_eq(b.tooltip_text, tr(key))
		var tip := b._make_custom_tooltip(b.tooltip_text) as Control
		autofree(tip)
		var texts := tip.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
		assert_has(texts, tr(key + "_DESC"))


func test_class_marks_beside_badge() -> void:
	Meta.character_goals = {CharacterSystem.KEY_MARKS_BY: {"butcher": ["nimbus"]}}
	var chars := CharBits.characters(GameAPI.snapshot())
	var body := Control.new()
	add_child_autofree(body)
	CharInfoBody.fill(body, chars[CharBits.find(chars, "butcher")])
	var marks := body.get_node("ClassMarks") as Control
	assert_eq(marks.get_child_count(), 3)
	for id: String in ["clean", "nimbus", "sulphur"]:
		for off: String in ["", "_off"]:
			assert_true(UiAssets.has_file(StringName("mark_%s%s" % [id, off])))
		var m := marks.get_node("Mark_" + id) as TextureRect
		assert_eq(m.get(&"art"), StringName("mark_%s%s" % [id, "" if id == "nimbus" else "_off"]))
		var tip := m._make_custom_tooltip("") as Control
		autofree(tip)
		var texts := tip.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
		assert_has(texts, tr("CHAR_MARK_%s_DESC" % id.to_upper()))
	var badge := body.get_node("Done") as Control
	assert_almost_eq((badge.position.x + marks.position.x + marks.size.x) * 0.5, CharInfoBody.HEAD.get_center().x, 1.0)
	assert_lte(marks.position.y + marks.size.y, CharInfoBody.H - 28.0)


func test_centered_on_print() -> void:
	var body := Control.new()
	add_child_autofree(body)
	CharInfoBody.fill(body, {"id": "butcher"})
	var b := body.get_node("Done") as CharDoneBadge
	assert_eq(b.level, 1)
	assert_almost_eq(b.position.x + b.size.x * 0.5, CharInfoBody.HEAD.get_center().x, 0.5)
	assert_lte(b.position.y + b.size.y, CharInfoBody.H - 28.0, "nad oderwanym brzegiem")
