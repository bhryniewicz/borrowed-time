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


## Autor 29.12.2026: kamienie na dole, treść trochę niżej niż na innych ekranach – bliżej kamieni niż dotąd.
func test_stones_below_content_below_banner() -> void:
	await _open()
	var stones := screen._stones
	assert_almost_eq(stones.position.x + stones.size.x * 0.5, screen._field.size.x * 0.5, 1.0)
	assert_almost_eq(stones.position.y + stones.row_height(), screen._field.size.y - screen.STONES_BOTTOM, 1.0)
	for c: Control in [screen._machines, screen._spells, screen._wall]:
		assert_eq(c.position.y, JOURNAL.CONTENT_Y)
		assert_gt(c.position.y, ScreenBanner.CONTENT_Y)
		assert_lte(c.position.y + c.size.y, stones.position.y)


## Autor 29.12.2026: kamienie bez podpisow i bez znacznika nowosci.
func test_stones_are_bare() -> void:
	await _open()
	assert_true(screen._stones.find_children("*", "Label", true, false).is_empty())
	assert_eq(screen._stones.size.y, screen._stones.row_height(), "pod kamieniem nic nie ma")
	for t: Control in screen._stones._tiles:
		assert_eq(t.tooltip_text, "")
		assert_ne(t.accessibility_name, "", "nazwa dla czytnika ekranu")


func test_rows_fit_the_sheet() -> void:
	await _open()
	var many: Array[Dictionary] = []
	for i in 15:
		many.append({"name": "x", "icon": "", "value": i, "text": str(i)})
	screen._machines.show_rows(many)
	assert_lte(screen._machines.TOP + screen._machines.row_height() * 15, screen._machines.END)
