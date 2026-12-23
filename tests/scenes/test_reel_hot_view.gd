extends GutTest
# „Gorąca seria” na automacie (ReelHotView, 23.12.2026): wskaźnik tylko u postaci z tą cechą, stan zmienia się dopiero po
# pokazie zakręcenia, żarniki → stopnie → koniec z premią, dopisek „×N” w polu wygranych.

const STEP := 0.05
const LIMIT := 1200
const BLOOD := [{"id": "blood", "weight": 1, "res": "blood", "amount": 6, "grade": 1}]
const DUD := [{"id": "dud", "weight": 1}]

var _panel: SidePanelJ4
var _board: ReelWinBoard
var _rm := false


func before_each() -> void:
	Save.enabled = false
	_rm = Settings.reduce_motion
	Settings.reduce_motion = false
	GameAPI.allow_locked = true
	DB.balance.override("reels.bonus.spins", 0)
	_start(&"gambler")
	_panel = SidePanelJ4.new()
	_panel.size = Vector2(SidePanelJ4.frame_width(), 1080)
	add_child_autofree(_panel)
	_panel.process_mode = Node.PROCESS_MODE_DISABLED
	_board = ReelWinBoard.new()
	_board.panel = _panel
	add_child_autofree(_board)
	_board.set_process(false)


func after_each() -> void:
	Settings.reduce_motion = _rm
	GameAPI.end_life(&"test")
	GameAPI.allow_locked = false
	DB.reset_overrides()


func _start(id: StringName) -> void:
	GameAPI.start_life({"seed": 11, "character": id})
	Run.sand_ticks = DB.balance.s_to_ticks(100000.0)


func _hot() -> ReelHotView:
	return _panel.hot_view()


func _pull(bag: Array) -> void:
	DB.balance.override("reels.symbols", bag)
	assert_true(bool(GameAPI.decide({"id": "pull_lever"})["ok"]))


## Pociągnięcie do końca pokazu; w trakcie wygląd wskaźnika stoi. Zwraca, czy widać było dopisek w polu wygranych.
func _play(bag: Array) -> bool:
	simulate(_panel, 1, STEP)
	var before := _hot().shown.duplicate(true)
	_pull(bag)
	var tag := false
	var n := 0
	while _panel.reels().busy() and n < LIMIT:
		assert_eq(_hot().shown, before, "stan wskaźnika do końca pokazu")
		simulate(_panel, 1, STEP)
		simulate(_board, 1, STEP)
		tag = tag or _board._hot_tag.visible
		n += 1
	simulate(_panel, 1, STEP)
	return tag


func test_only_with_the_trait() -> void:
	simulate(_panel, 1, STEP)
	assert_true(_hot().visible)
	_start(&"butcher")
	simulate(_panel, 1, STEP)
	assert_false(_hot().visible)


func test_lamps_series_and_end() -> void:
	var need := ReelHotStreak.wins_needed()
	for i in need - 1:
		assert_false(_play(BLOOD), "bez premii bez dopisku")
		assert_eq(int(_hot().shown["wins"]), i + 1)
		assert_eq(_hot()._heat, 0)
	_play(BLOOD)
	assert_eq(_hot()._fx, ReelHotView.Fx.START)
	assert_eq(_hot()._heat, 1)
	for lvl in range(2, ReelHotStreak.max_level() + 1):
		assert_true(_play(BLOOD), "dopisek z mnożnikiem")
		assert_eq(int(_hot().shown["level"]), lvl)
	assert_eq(_hot()._heat, ReelHotView.HEATS)
	assert_eq(_hot()._parts()[1]["t"], ReelHotView.mult_text(ReelHotStreak.mult_at(ReelHotStreak.max_level())))
	var sum := int(Run.reels.hot.series_extra["blood"])
	_play(DUD)
	assert_eq(_hot()._fx, ReelHotView.Fx.END)
	assert_eq(_hot()._parts()[1]["t"], "+" + UiBits.short_num(sum))
	simulate(_panel, ceili(ReelHotView.END_S / STEP) + 1, STEP)
	assert_eq(_hot()._heat, 0)
	assert_false(bool(_hot().shown["active"]))


func test_reduce_motion_shows_state_at_once() -> void:
	Settings.reduce_motion = true
	for _i in ReelHotStreak.wins_needed():
		_pull(BLOOD)
		simulate(_panel, 1, STEP)
		_panel.reels().skip_play()
	assert_eq(_hot()._heat, 1)


func test_end_of_life_clears_the_view() -> void:
	for _i in ReelHotStreak.wins_needed():
		_play(BLOOD)
	GameAPI.end_life(&"test")
	simulate(_panel, 1, STEP)
	assert_false(_hot().visible)
	_start(&"gambler")
	simulate(_panel, 1, STEP)
	assert_eq(_hot()._heat, 0)
	assert_eq(_hot()._fx, ReelHotView.Fx.NONE)
