# Panel bojowy b „generator”: buduje się z przełącznika, ma własne grafiki, a słup ektoplazmy idzie za ładunkiem.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const VIEW := preload("res://scripts/ui/battle_panel_b.gd")
const POLL := 0.8  # „Ogranicz ruch” przenika panele przez 0,3 s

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


func _fight() -> VIEW:
	FLOW.start({"phase.boss.mini_hp": 40, "ui.battle_panel.variant": "b"})
	(_panel.get_tree().root.find_child("PhaseHud", true, false) as PhaseHud).sign_view.clear()
	assert_true(FLOW.until(PhaseSystem.HORDE))
	await wait_seconds(POLL)
	return _skin.get_node_or_null(^"PanelB") as VIEW


func test_switch_builds_the_generator() -> void:
	var view := await _fight()
	assert_not_null(view)
	assert_eq((_skin.get_node(^"Frame") as TextureRect).texture, UiAssets.texture(&"battle_b_frame"))
	assert_eq(_skin.runes(), Vector2i(view.ring_count(), 0), "pełne życie – same czerwone bezpieczniki")
	assert_false(_panel.tabs().visible, "zakładki pod generatorem")


func test_tank_follows_the_charge() -> void:
	var view := await _fight()
	_skin._poll = 99.0  # dane tylko z testu
	_skin._data = {"fuel": {"charge": 0.5}}
	await wait_seconds(POLL)
	assert_almost_eq(view.charge(), 0.5, 0.001)
	_skin._data = {"fuel": {"charge": 0.0}}
	await wait_seconds(POLL)
	assert_eq(view.charge(), 0.0)
	assert_eq((_skin.get_node(^"Light") as CanvasItem).modulate.a, 0.0, "bez Dusz generator gaśnie")
