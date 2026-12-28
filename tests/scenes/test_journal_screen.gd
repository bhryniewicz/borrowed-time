extends GutTest
# Dziennik (scripts/ui/journal/): kategorie, ranking obrazen, spotkane i zakryte stwory, gaszenie zlotej ikony.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const SCREEN := preload("res://scenes/screens/journal/journal_screen.tscn")
const JOURNAL := preload("res://scripts/ui/journal/journal_screen.gd")

var screen: JOURNAL


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = true
	Flow.start()
	JOURNAL.last = JOURNAL.STATS


func after_each() -> void:
	Flow.stop()
	Settings.reduce_motion = false


func _open() -> void:
	screen = SCREEN.instantiate()
	add_child_autofree(screen)
	await wait_process_frames(2)


func _card(id: String) -> Control:
	return screen._wall._box.get_node(NodePath(id)) as Control


func test_statistics_from_the_state() -> void:
	Run.journal.machines[901] = {"def": "salt_pump", "damage": 50, "kills": 1}
	Run.journal.machines[902] = {"def": "horn_crusher", "damage": 1200, "kills": 2}
	Run.journal.spells["repair"] = {"damage": 0, "kills": 0, "casts": 3}
	await _open()
	assert_eq(screen.tab, JOURNAL.STATS)
	assert_true(screen._stats.visible and not screen._wall.visible)
	var rows: Array[Dictionary] = screen._machines.rows
	assert_eq(rows[0]["value"], 1200, "najlepsza na gorze")
	assert_eq(rows[0]["text"], "1.2k")
	assert_eq(screen._spells.rows[0]["text"], tr("UI_JOURNAL_CASTS_FMT").format({"n": 3}), "bez obrazen – ile razy")


func test_news_open_creatures_and_put_the_light_out() -> void:
	Meta.bestiary["medium"] = 4
	Meta.bestiary_new.append("medium")
	await _open()
	assert_eq(screen.tab, JOURNAL.CREATURES)
	assert_true(Meta.bestiary_new.is_empty(), "journal_seen")
	var met := _card("Card_creature_medium")
	assert_true(met.known() and met.fresh)
	var locked := _card("Card_creature_light")
	assert_false(locked.known() or locked.fresh)
	assert_eq(locked.title(), "???", "nazwa zakryta")
	screen.pick(JOURNAL.STATS)
	assert_eq(screen._stones.fresh, 1, "romb na STWORACH do konca wizyty")


func test_no_tooltips_and_escape() -> void:
	await _open()
	screen.pick(JOURNAL.CREATURES)
	for c: Control in screen.find_children("*", "Control", true, false):
		assert_eq(c.tooltip_text, "")
	watch_signals(screen)
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	screen._input(esc)
	assert_signal_emitted(screen, "close_requested")


func test_rows_fit_the_sheet() -> void:
	await _open()
	var many: Array[Dictionary] = []
	for i in 15:
		many.append({"name": "x", "icon": "", "value": i, "text": str(i)})
	screen._machines.show_rows(many)
	assert_lte(screen._machines.TOP + screen._machines.row_height() * 15, screen._machines.END)
