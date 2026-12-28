# Oznaki na karcie postaci (CharDoneBadge, char_class_marks.gd): tylko zdobyte i linia tylko z nimi, komplet tekstur,
# poziom z Meta, ton, brak dymków, jednorazowa animacja nowej oznaki i „Ogranicz ruch”, miejsce na druku.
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


func test_levels_have_textures() -> void:
	for lvl: int in [1, 2]:
		for tone in [1, 0]:
			DB.balance.override("ui.char_marks.tone", tone)
			var id := CharDoneBadge.tex_id(lvl)
			assert_true(UiAssets.has_file(id), String(id))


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
	assert_true(b.animating(), "nowe oznaki – animacja")
	assert_eq(b._shown, 0, "przed przybiciem widać dotychczasowy stan")
	var steps := CharDoneBadge.PRESS_AT + 2.0 * CharDoneBadge.PRESS_S + CharDoneBadge.NEXT_AT
	await wait_seconds(steps + 1.0)
	assert_false(b.animating())
	assert_eq([b._shown, b._k], [2, 1.0])
	assert_eq(CharDoneBadge.seen_level(&"penitent"), 2)
	var again := _badge(&"penitent")
	assert_false(again.animating(), "drugi raz bez animacji")
	assert_eq(again._shown, 2)


## Początek gry: dół druku czysty – bez oznak i bez linii nad nimi.
func test_nothing_earned_leaves_print_clean() -> void:
	var chars := CharBits.characters(GameAPI.snapshot())
	var body := Control.new()
	add_child_autofree(body)
	CharInfoBody.fill(body, chars[CharBits.find(chars, "condemned")])
	for what: String in ["Done", "ClassMarks", "MarksRule"]:
		assert_null(body.get_node_or_null(what), what)


## Sam znak klasy (bez ukończenia) też stawia linię.
func test_single_mark_brings_the_rule() -> void:
	Meta.character_goals = {CharacterSystem.KEY_MARKS_BY: {"condemned": ["sulphur"]}}
	var chars := CharBits.characters(GameAPI.snapshot())
	var body := Control.new()
	add_child_autofree(body)
	CharInfoBody.fill(body, chars[CharBits.find(chars, "condemned")])
	assert_null(body.get_node_or_null("Done"))
	assert_not_null(body.get_node_or_null("MarksRule"))
	var marks := body.get_node("ClassMarks") as Control
	assert_eq(marks.get_child_count(), 1)
	assert_almost_eq(marks.get_rect().get_center().x, CharInfoBody.HEAD.get_center().x, 1.0)


func test_reduce_motion_shows_final_state() -> void:
	Settings.reduce_motion = true
	var b := _badge(&"penitent")
	assert_false(b.animating())
	assert_eq(b._shown, 2)
	assert_eq(CharDoneBadge.seen_level(&"penitent"), 2, "zapamiętany bez animacji")


func test_lower_level_resets_seen() -> void:
	CharDoneBadge.mark_seen(&"butcher", 2)
	_badge(&"butcher")
	assert_eq(CharDoneBadge.seen_level(&"butcher"), 1, "nowe konto – niższy poziom zapamiętany")
	Meta.boss_stamps = {}
	var body := Control.new()
	add_child_autofree(body)
	CharInfoBody.fill(body, {"id": "butcher"})
	assert_eq(CharDoneBadge.seen_level(&"butcher"), 0, "bez ukończenia – też")


## Osiągnięć nic nie tłumaczy: bez dymków i reakcji na kursor.
func test_no_tooltips() -> void:
	Meta.character_goals = {CharacterSystem.KEY_MARKS_BY: {"butcher": ["clean", "nimbus"]}}
	var chars := CharBits.characters(GameAPI.snapshot())
	var body := Control.new()
	add_child_autofree(body)
	CharInfoBody.fill(body, chars[CharBits.find(chars, "butcher")])
	for n: Control in [body.get_node("Done"), body.get_node("ClassMarks")] + body.get_node("ClassMarks").get_children():
		assert_eq(n.tooltip_text, "", String(n.name))
		assert_eq(n.mouse_filter, Control.MOUSE_FILTER_IGNORE, String(n.name))


func test_ink_by_default_color_by_tone() -> void:
	assert_eq(CharDoneBadge.tone(), 0)
	assert_eq(CharDoneBadge.tex_id(1), &"mark_done_ink")
	assert_eq(CharDoneBadge.tex_id(2), &"done_ink_a_2_ink_s")
	var got := {"id": "nimbus", "got": true}
	assert_eq(CharInfoBody.ClassMarks.tex_id(got), &"mark_nimbus_ink")
	assert_eq(CharInfoBody.ClassMarks.tex_id({"id": "nimbus", "got": true, "tone": 1}), &"mark_nimbus")
	DB.balance.override("ui.char_marks.tone", 1)
	assert_eq(CharDoneBadge.tex_id(2), &"done_ink_a_2_s")
	assert_eq(CharDoneBadge.tex_id(1), &"mark_done")
	assert_eq(CharInfoBody.ClassMarks.tex_id(got), &"mark_nimbus")
	DB.balance.override("ui.char_marks.tone", 0)


func test_class_marks_beside_badge() -> void:
	Meta.character_goals = {CharacterSystem.KEY_MARKS_BY: {"butcher": ["nimbus"]}}
	var chars := CharBits.characters(GameAPI.snapshot())
	var body := Control.new()
	add_child_autofree(body)
	CharInfoBody.fill(body, chars[CharBits.find(chars, "butcher")])
	var marks := body.get_node("ClassMarks") as Control
	assert_eq(marks.get_child_count(), 1, "tylko zdobyte")
	for id: String in ["clean", "nimbus", "sulphur"]:
		for state: String in ["", "_ink"]:
			assert_true(UiAssets.has_file(StringName("mark_%s%s" % [id, state])))
	assert_eq((marks.get_node("Mark_nimbus") as TextureRect).texture,
		LevelPaper.scaled(&"mark_nimbus_ink", Vector2i(CharInfoBody.ClassMarks.CELL)))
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
