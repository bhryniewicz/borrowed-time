# Klikalne umiejętności automatu bojowego: gotowa komora to przycisk (tryb ręczny), bez kompletu części – nie.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const SLOTS := preload("res://scripts/ui/battle_skill_slots.gd")
const POLL := 0.3
const NEED := 9
const ID := "overtime"

var _panel: SidePanelJ4
var _skin: BattleSkin
var _view: SLOTS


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


## Same nadgodziny; próg = `need` symboli (całe okno to 9).
func _fight(parts: int, variant := "old", need := NEED, hp := 9999) -> void:
	FLOW.start({"phase.boss.mini_hp": hp, "ui.battle_panel.variant": variant,
		"battle_reels.symbols": [{"id": ID, "weight": 1, "spell": ID}],
		"battle_reels.spells.overtime.charge_need": need})
	(_panel.get_tree().root.find_child("PhaseHud", true, false) as PhaseHud).sign_view.clear()
	Run.blood = 99999
	Run.souls = 99999
	for id: String in SLOTS.TRIGGER.parts().slice(0, parts):
		assert_true(Run.effects.apply_effect({"type": "battle_manual_part", "part": id}, StringName("test:" + id)))
	assert_true(FLOW.until(PhaseSystem.HORDE))
	await wait_seconds(POLL + ReelModeSwap.fade_s())
	_view = _panel.find_child("SkillSlots", true, false) as SLOTS


func _pull() -> void:
	assert_true(bool(GameAPI.decide({"id": BattleReelSystem.ACTION_PULL})["ok"]))
	await wait_until(func() -> bool: return not _skin.gathering() and not _skin.grid.busy(), 5.0)
	await wait_seconds(POLL)


## Klik prosto w przycisk (nad oknem testów leży okno GUT); mysz przez całą scenę sprawdza sonda.
func _click() -> void:
	assert_eq(_view.slot(ID).mouse_filter, Control.MOUSE_FILTER_STOP)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	_view.slot(ID).gui_input.emit(e)


func test_ready_slot_casts_on_click(p: String = use_parameters(["old", "a", "b"])) -> void:
	await _fight(2, p)
	assert_false(_view.clickable(ID))
	await _pull()
	assert_true(_view.clickable(ID))
	assert_eq(_view.slot(ID).mouse_default_cursor_shape, Control.CURSOR_POINTING_HAND)
	assert_string_contains(_view.slot(ID).tooltip_text, tr("UI_SPELL_OVERTIME_NAME"))
	assert_string_contains(_view.slot(ID).tooltip_text, tr("UI_SKILL_CLICK"))
	watch_signals(EventBus)
	_click()
	assert_signal_emit_count(EventBus, "spell_cast", 1)
	assert_false(_view.clickable(ID))
	assert_true(_skin.niche_lit(ID), "rozbłysk od razu")
	await wait_seconds(POLL)
	assert_eq(_skin.fill_of(ID), 0.0, "komora pusta")
	assert_false(_view.auto_tag(ID))
	_click()
	assert_signal_emit_count(EventBus, "spell_cast", 1, "drugi klik nic nie robi")


func test_charging_slot_ignores_click_and_tells_the_progress() -> void:
	await _fight(2, "old", NEED * 2)
	await _pull()
	assert_false(_view.clickable(ID))
	assert_string_contains(_view.slot(ID).tooltip_text,
		tr("UI_SKILL_CHARGE_FMT").format({"n": NEED, "need": NEED * 2}))
	assert_eq(_view.slot(ID).mouse_default_cursor_shape, Control.CURSOR_ARROW)
	watch_signals(EventBus)
	_click()
	assert_signal_not_emitted(EventBus, "spell_cast")


func test_auto_has_no_buttons(parts: int = use_parameters([0, 1])) -> void:
	await _fight(parts)
	assert_eq(_view.missing_shown(), parts == 1, "blaszka brakującej części tylko przy jednej")
	assert_eq(_view.slot(ID).mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(_view.slot(ID).tooltip_text, "")
	await _pull()
	assert_true(_view.auto_tag(ID), "rzuciło się samo")
	assert_false(_view.clickable(ID))


## Komora czeka, ale walka się skończyła albo akcja jest zablokowana – przycisk gaśnie.
func test_blocked_slot_is_not_a_button() -> void:
	await _fight(2)
	await _pull()
	DB.balance.override("phase.battle_locks", ["battle_cast"])
	await wait_seconds(POLL)
	assert_true(_skin.is_charged(ID))
	assert_false(_view.clickable(ID))
	assert_string_contains(_view.slot(ID).tooltip_text, tr("WHY_BATTLE_MODE"))
	DB.balance.override("phase.battle_locks", [])
	await wait_seconds(POLL)
	assert_true(_view.clickable(ID))
	Run.phase.phase = PhaseSystem.REWARD
	assert_false(_view.clickable(ID), "koniec walki – od razu")
