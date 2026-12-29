# Skóra bojowa prawego panelu (BattleSkin): bez flagi nic nie buduje; w hordzie ołtarz przykrywa zakładki i znika po
# niej; krąg run pokazuje życie bossa; wnęka zaklęcia świeci; „Ogranicz ruch” podmienia od razu.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const POLL := 0.2

var _panel: SidePanelJ4
var _skin: BattleSkin


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = true
	var cellar: Control = CELLAR.instantiate()
	add_child_autofree(cellar)
	_panel = cellar.find_child("SidePanel", true, false) as SidePanelJ4
	_skin = _panel.find_child("BattleSkin", true, false) as BattleSkin


func after_each() -> void:
	FLOW.stop()
	Settings.reduce_motion = false


func _altar() -> Control:
	return _panel.find_child("BattleAltar", true, false) as Control


func test_nothing_before_the_fight() -> void:
	GameAPI.start_life({"seed": 3})
	await wait_seconds(POLL)
	assert_false(_skin.shown())
	assert_null(_altar(), "węzły powstają dopiero przy pierwszej walce")
	assert_true(_panel.tabs().visible)


func test_reduced_motion_swaps_at_once_and_back() -> void:
	FLOW.start({"phase.boss.mini_hp": 4})
	(_panel.get_tree().root.find_child("PhaseHud", true, false) as PhaseHud).sign_view.clear()
	await wait_seconds(POLL)
	assert_false(_skin.shown(), "przygotowanie – zwykły panel")
	assert_true(FLOW.until(PhaseSystem.HORDE))
	await wait_seconds(POLL + ReelModeSwap.fade_s())
	assert_true(_skin.shown())
	assert_false(_skin.morphing())
	assert_true(_altar().visible)
	assert_eq(_altar().mouse_filter, Control.MOUSE_FILTER_STOP, "ołtarz łapie kliknięcia")
	assert_false(_panel.tabs().visible, "zakładki niedostępne")
	assert_eq(_panel.tabs().open_tab, &"")
	assert_true(FLOW.until(PhaseSystem.REWARD))
	await wait_seconds(POLL + ReelModeSwap.fade_s())
	assert_false(_skin.shown())
	assert_false(_altar().visible)
	assert_true(_panel.tabs().visible)


func test_ring_shows_the_boss_life() -> void:
	FLOW.start({"phase.boss.mini_hp": 4})
	assert_true(FLOW.until(PhaseSystem.HORDE))
	await wait_seconds(POLL)
	var full := _skin.runes()
	assert_eq(full.y, 0, "pełne życie – same czerwone")
	Run.phase.boss_hp = 1
	await wait_seconds(POLL)
	assert_eq(_skin.runes().x, ceili(full.x / 4.0))


func test_niche_lights_up_for_a_running_spell() -> void:
	FLOW.start()
	assert_true(FLOW.until(PhaseSystem.HORDE))
	await wait_seconds(POLL)
	Run.battle._cast("blood_rain", 1)
	await wait_seconds(POLL)
	assert_true(_skin.niche_lit("blood_rain"))
	assert_false(_skin.niche_lit("bolt"))


func test_morph_plays_and_ends() -> void:
	Settings.reduce_motion = false
	FLOW.start({"phase.boss.mini_hp": 40})
	assert_true(FLOW.until(PhaseSystem.HORDE))
	await wait_seconds(POLL)
	assert_true(_skin.morphing())
	await wait_seconds(ReelModeSwap.at(true, "end") + POLL)
	assert_true(_skin.shown())
	assert_false(_skin.morphing())
	assert_false(_panel.tabs().visible)


func test_return_waits_for_the_reward_choice() -> void:
	FLOW.start()
	(_panel.get_tree().root.find_child("PhaseHud", true, false) as PhaseHud).sign_view.clear()
	assert_true(FLOW.until(PhaseSystem.HORDE))
	await wait_seconds(POLL)
	assert_true(FLOW.until(PhaseSystem.REWARD))
	Settings.reduce_motion = false
	_skin._snap(true)
	await wait_seconds(POLL)
	assert_true(_skin.shown(), "nagroda zasłania ekran – ołtarz czeka")
	assert_false(_skin.morphing())
	Run.phase.phase = PhaseSystem.BREAK
	await wait_seconds(POLL)
	assert_true(_skin.morphing(), "po decyzji powrót")


## Zbieranie do komór: pasek z danych, a bez pól `meters` pusty i bez błędów.
func test_meters_fill_the_bars() -> void:
	FLOW.start({"phase.boss.mini_hp": 40})
	assert_true(FLOW.until(PhaseSystem.HORDE))
	await wait_seconds(POLL)
	_skin._data = {"mode": "collect", "meters": []}
	_skin._read_meters()
	var had := _skin.fill_of("bolt")
	_skin._data = {"mode": "collect", "pay": "blood", "cost": {"blood": 5},
		"meters": [{"id": "bolt", "have": 3, "need": 12}]}
	_skin._read_meters()
	assert_between(had, 0.0, 1.0)
	assert_almost_eq(_skin.fill_of("bolt"), 0.25, 0.001)
	assert_eq(_skin.gain_shown("bolt"), 0)


## Deszcz monet: komora świeci, dopóki działa premia za zabicia, i pokazuje mnożnik zamiast czasu.
func test_kill_bounty_lights_its_chamber() -> void:
	FLOW.start()
	assert_true(FLOW.until(PhaseSystem.HORDE))
	await wait_seconds(POLL)
	assert_false(_skin.niche_lit("blood_rain"))
	assert_true(Run.battle.bounty.start({"currency": "blood", "base": 5, "value": 3}, &"spell:blood_rain"))
	await wait_seconds(POLL)
	assert_true(_skin.niche_lit("blood_rain"))
	assert_eq(PhaseSpellRow.mult_text(_skin._mult["blood_rain"]), "×3")
	Run.battle.bounty.stop()
	await wait_seconds(POLL)
	assert_false(_skin.niche_lit("blood_rain"))


## Zabity stwór płaci: nad nim wyskakuje „+N” z monetą; bez premii – nic.
## Dymek zyje dluzej niz caly test: na obciazonej maszynie znikal przed ostatnim sprawdzeniem.
func test_kill_bounty_pops_over_the_creature() -> void:
	FLOW.start({"phase.boss.mini_hp": 40, "ui.loot_pop_s": 600.0})
	(_panel.get_tree().root.find_child("PhaseHud", true, false) as PhaseHud).sign_view.clear()
	assert_true(FLOW.until(PhaseSystem.HORDE))
	await wait_seconds(POLL)
	for i in 400:
		if not Run.chute.waiting().is_empty():
			break
		GameAPI.advance(1)
	await wait_seconds(POLL)
	var v: Dictionary = (Run.snapshot()["chute"]["rings"] as Array).filter(func(r: Variant) -> bool: return r != null)[0]
	EventBus.emit(&"enemy_killed", {"victim": int(v["id"]), "weight": str(v["weight"]), "cause": "trap", "bounty": 0})
	await wait_process_frames(2)
	assert_eq(_panel.owner.find_children("BountyPop*", "", true, false).size(), 0)
	EventBus.emit(&"enemy_killed", {"victim": int(v["id"]), "weight": str(v["weight"]), "cause": "trap", "bounty": 7})
	await wait_process_frames(2)
	var pops := _panel.owner.find_children("BountyPop*", "", true, false)
	assert_eq(pops.size(), 1)
	var l := (pops[0] as Node).find_children("*", "Label", true, false)[0] as Label
	assert_eq(l.text, "+7")
	var at := (pops[0] as Control).position
	await wait_seconds(0.7)
	assert_eq((pops[0] as Control).position, at, "dymek stoi: licznik rośnie dopiero po fali")
