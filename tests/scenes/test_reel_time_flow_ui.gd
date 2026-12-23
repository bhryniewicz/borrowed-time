extends GutTest
# Decyzja autora 23.12.2026: z prawdziwym panelem automatu piasek leci od pociagniecia do konca pokazu – tak samo przy
# pudle i trafieniu; staje dopiero, gdy druki losu Ocalonego sa na ekranie.

const STEP := 0.05
const LIMIT := 1200
const MISS := [{"id": "blood", "weight": 1}]
const SURVIVOR := [{"id": "survivor", "weight": 1, "res": "survivor", "amount": 1, "grade": 3}]
const SKULL := [{"id": "skull", "weight": 1, "res": "blood", "amount": 9, "grade": 2}]

var _panel: SidePanelJ4


func before_each() -> void:
	Save.enabled = false
	GameAPI.start_life({"seed": 11})
	Run.sand_ticks = DB.balance.s_to_ticks(1000.0)
	_panel = SidePanelJ4.new()
	_panel.size = Vector2(SidePanelJ4.frame_width(), 1080)
	add_child_autofree(_panel)
	_panel.process_mode = Node.PROCESS_MODE_DISABLED  # klatki tylko z _frame()


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _pull(bag: Array) -> void:
	DB.balance.override("reels.symbols", bag)
	assert_true(bool(GameAPI.decide({"id": "pull_lever"})["ok"]))


## Klatka UI + jeden tick logiki; piasek musi ubyc o 1.
func _frame() -> bool:
	var s := Run.sand_ticks
	GameAPI.advance(1)
	var flowed := Run.sand_ticks == s - 1
	simulate(_panel, 1, STEP)
	return flowed


func _bonus() -> ReelBonus:
	return _panel.find_child("ReelBonus", true, false) as ReelBonus


func test_whole_bonus_costs_time() -> void:
	DB.balance.override("reels.bonus.symbols", [{"id": "big_blood", "weight": 1, "res": "blood", "amount": 40}])
	_pull(SKULL)
	var b := _bonus()
	assert_eq(b.state, ReelBonus.St.PENDING, "warunek testu: UI wchodzi w bonus")
	var n := 0
	var stalls := 0
	while b.state != ReelBonus.St.WAIT and n < LIMIT:
		stalls += 0 if _frame() else 1
		n += 1
	assert_eq(b.state, ReelBonus.St.WAIT)
	assert_true(bool(GameAPI.decide({"id": "pull_lever"})["ok"]))
	while b.state != ReelBonus.St.IDLE and n < LIMIT:
		stalls += 0 if _frame() else 1
		n += 1
	assert_eq(b.state, ReelBonus.St.IDLE)
	assert_eq(stalls, 0, "piasek lecial w kazdym ticku bonusu (%d)" % n)
	assert_false(Hourglass.anim_running(Hourglass.PAUSE_REELS_BONUS_ANIM))


func test_miss_costs_time() -> void:
	_pull(MISS)
	var n := 0
	while _panel.reels().busy() and n < LIMIT:
		assert_true(_frame())
		n += 1
	assert_gt(n, 1)
	assert_false(Hourglass.is_paused())


func test_survivor_choice_pauses_only_when_forms_are_open() -> void:
	_pull(SURVIVOR)
	var ch := _panel.survivor_choice()
	var n := 0
	var early := 0
	while ch.state == ReelSurvivorChoice.St.HIDDEN and n < LIMIT:
		early += 1 if Hourglass.is_paused() else 0
		_frame()
		n += 1
	assert_ne(ch.state, ReelSurvivorChoice.St.HIDDEN, "druki otwarte")
	assert_eq(early, 0, "bez pauzy przed otwarciem drukow")
	assert_gt(n, DB.balance.s_to_ticks(ReelPlay.STOPS_S[2]), "dopiero po zatrzymaniu bebnow")
	assert_true(Hourglass.is_paused(), "wybor gracza – piasek stoi")
	var s := Run.sand_ticks
	GameAPI.advance(20)
	assert_eq(Run.sand_ticks, s)
