extends GutTest
## Z19 (plan §3): Drzewo Blizn – korytarze krwi, przepływ po zakupie, tabliczki HUD, tooltip bez zbędnych wymagań.

const SCENE := preload("res://scenes/screens/scar_tree/scar_tree.tscn")

var screen: ScarTreeScreen
var _flags: Dictionary
var _save_enabled := true
var _persist := true


func before_each() -> void:
	EventBus.disable_log()
	# Izolacja (także przy uruchomieniu samego pliku – gut_cmdln bez tests/run.gd): zapis gracza wyłączony, bo
	# zapisane życie w user:// (`Save.has_run()`) przełącza Drzewo w podgląd `run_in_progress` i blokuje buy_perk;
	# ustawienia domyślne bez zapisu pliku (np. reduce_motion z ustawień autora).
	_save_enabled = Save.enabled
	_persist = Settings.persist
	Save.enabled = false
	Settings.persist = false
	Settings.reset()
	GameAPI.end_life(&"test")
	Meta.reset()
	Settings.reset()
	_flags = Meta.tutorial_flags.duplicate()
	Meta.tutorial_flags = {"FIRST_SCAR_TREE": true, "FIRST_PERK": true}
	Meta.scars = 100
	screen = SCENE.instantiate() as ScarTreeScreen
	add_child_autofree(screen)
	await wait_process_frames(2)
	screen.set_process(false)


func after_each() -> void:
	Meta.reset()
	Settings.reset()
	Meta.tutorial_flags = _flags
	Save.enabled = _save_enabled
	Settings.persist = _persist


func _open_node() -> String:
	for id: String in screen._nodes:
		if id != "root" and screen._nodes[id]["state"] == &"open":
			return id
	return ""


func test_hud_uses_plaques() -> void:
	assert_true(screen.get_node_or_null(^"Back") is PlaqueButton, "< MENU – tabliczka")
	var reset := screen._reset_btn
	assert_true(reset is PlaqueButton, "RESET TREE – tabliczka")


func test_buy_starts_single_flow_then_ends() -> void:
	var id := _open_node()
	assert_ne(id, "")
	GameAPI.decide({"id": "buy_perk", "params": {"perk": id}})
	assert_eq(str(screen._flow.get("id", "")), id, "po zakupie krew płynie od kupionego perka")
	screen._process(ScarTreeScreen.FLOW_S + 0.05)
	assert_true(screen._flow.is_empty(), "przepływ jednorazowy (ok. 0,8 s)")
	var into_owned := false
	for i in screen._lines.size():
		if screen._line_dst[i] == id and screen._lines[i].state == ScarLine.OWNED:
			into_owned = true
	assert_true(into_owned, "korytarz do kupionego perka jest czerwony (wyryty)")


func test_reduce_motion_no_flow() -> void:
	Settings.reduce_motion = true
	var id := _open_node()
	GameAPI.decide({"id": "buy_perk", "params": {"perk": id}})
	assert_true(screen._flow.is_empty(), "„Ogranicz ruch” – bez przepływu, od razu stan końcowy")


func test_tooltip_hides_met_requirements() -> void:
	var met := {"requires": [{"perk": "a", "carved": true}]}
	var missing := {"requires": [{"perk": "a", "carved": false}]}
	assert_true(PerkTooltip._requires_met(met, met["requires"]), "1 / 1 – bez sekcji wymagań")
	assert_false(PerkTooltip._requires_met(missing, missing["requires"]))
	var any := {"requires_any": 1, "requires": [{"perk": "a", "carved": false}, {"perk": "b", "carved": true}]}
	assert_true(PerkTooltip._requires_met(any, any["requires"]))
