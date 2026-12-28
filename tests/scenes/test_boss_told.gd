# Zdanie zapowiedzi bossa (boss_fx/_told.gd) nie wchodzi na jego głowę, a kartka przed PLAY (boss_fx/_preview.gd) leży
# poza salą i nad przyciskiem startu.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const LONG := "DZWON 1 UDERZY ZA 3 S: 2 × LEKKI. WEJŚCIE: LEWE GÓRNE."
const HEAD := Vector2(330, 400)
const FREE_TOP := 170.0  # boss nisko: głowa pod zdaniem

var _hub: Control


func before_each() -> void:
	Settings.persist = false
	var cellar: Control = CELLAR.instantiate()
	add_child_autofree(cellar)
	_hub = cellar.find_child("BossFx", true, false) as Control
	FLOW.start({"phase.boss.mini_hp": 4})
	await wait_process_frames(2)


func after_each() -> void:
	FLOW.stop()


func test_sentence_steps_aside_from_the_head() -> void:
	var told: Control = _hub.told
	var wide: float = _hub.hud.size.x
	for x: float in [250.0, 447.0, 703.0, 960.0, 1150.0]:
		told._aside = false
		told.say(LONG, Pal.ALARM)
		var head := Rect2(Vector2(x - HEAD.x * 0.5, 90), HEAD)
		told.place(head)
		assert_false(told._box.intersects(head), "głowa odkryta przy x=%d" % int(x))
		assert_true(Rect2(0, 0, wide, 1080).encloses(told._box), "w sali przy x=%d" % int(x))
		assert_eq(" ".join(told.lines()), LONG, "całe zdanie")


## Zaklęcia automatu wiszą na lewo od paska bossa: zdanie po tej stronie głowy staje pod nimi.
func test_sentence_steps_below_the_spells() -> void:
	var told: Control = _hub.told
	var hud: PhaseHud = _hub.hud
	hud.set_process(false)
	hud.spells.visible = true
	hud.spells.position = Vector2(28, 16)
	hud.spells.size = PhaseSpellRow.CHIP * Vector2(3, 2)
	told.say(LONG, Pal.ALARM)
	told.place(Rect2(Vector2(900, 90), HEAD))
	assert_false(told._box.intersects(hud.aside_box()))
	assert_eq(" ".join(told.lines()), LONG, "całe zdanie")


func test_sentence_stays_centered_over_a_low_boss() -> void:
	var told: Control = _hub.told
	told.say(LONG, Pal.ALARM)
	told.place(Rect2(Vector2(535, FREE_TOP), HEAD))
	assert_almost_eq(told._box.get_center().x, _hub.hud.size.x * 0.5, 1.0)
	assert_eq(told.lines().size(), 1)


func test_preview_sheet_lies_outside_the_hall() -> void:
	var sheet: Control = _hub._preview
	for boss: Dictionary in DB.bosses.filter(func(b: Dictionary) -> bool: return b["pool"] == "random"):
		var rows: Array = []
		for i in 5:
			rows.append({"icon": "icon_state_off", "text_key": LONG, "args": {}})
		sheet._build(str(boss["id"]), rows)
		sheet._sheet.visible = true
		sheet._place_sheet()
		await wait_process_frames(1)
		var box: Rect2 = sheet.sheet_rect()
		assert_gt(box.position.x, float(_hub.hud.size.x), "%s: sala odkryta" % boss["id"])
		assert_lte(box.end.y, sheet.SHEET_END, "%s: PLAY odkryty" % boss["id"])
