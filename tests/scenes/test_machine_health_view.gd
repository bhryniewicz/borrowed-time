# Widok walki z 25.12.2026 w Piwnicy (pętla piętra): pasek życia i zepsuta Maszyna, przycisk naprawy, przełącznik
# stawek, brak liczb łupu, karteczka zapłaty za falę, panel Maszyny zamknięty w walce, powód przegranej na raporcie.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const POLL := 0.3

var _cellar: Control
var _hud: PhaseHud


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = true
	TranslationServer.set_locale("pl")
	_cellar = CELLAR.instantiate()
	add_child_autofree(_cellar)
	_hud = _cellar.find_child("PhaseHud", true, false) as PhaseHud


func after_each() -> void:
	FLOW.stop()
	Settings.reduce_motion = false
	TranslationServer.set_locale("en")


func _start(over: Dictionary = {}) -> void:
	FLOW.start(over)
	_hud.sign_view.clear()
	Run.earn(&"blood", 500, &"test")
	Run.earn(&"scrap", 50, &"test")
	await wait_seconds(POLL)


func _inst() -> MachineSystem.MachineInst:
	return Run.machines.instances[0]


func _health() -> MachineHealthView:
	return _cellar._floor.view(_inst().id).health


func _stakes() -> BattleStakes:
	return _cellar.find_child("Stakes", true, false) as BattleStakes


func _click(c: Control, double := false) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.double_click = double
	c.gui_input.emit(e)


func test_bar_shows_only_when_hurt_and_above() -> void:
	await _start()
	assert_false(_health().bar_visible(), "przygotowanie, pełne życie")
	assert_true(FLOW.act(PhaseSystem.ACTION_START_WAVE))
	await wait_process_frames(2)
	assert_false(_health().bar_visible(), "fala, ale nic jeszcze nie ubyło")
	Run.phase.health._hurt(_inst(), 1.0)
	await wait_process_frames(2)
	assert_true(_health().bar_visible(), "obita")
	assert_lt(_health().bar_rect().end.y, 0.0, "nad bryłą")
	Run.phase.health.repair_all()
	await wait_process_frames(2)
	assert_false(_health().bar_visible(), "naprawiona do pełna")
	assert_false(_health().button().visible, "w walce się nie naprawia")


## 25.12: pod ciągłymi ciosami smuga utraconego życia nie może wyglądać jak pełny pasek.
func test_lost_part_stays_short_under_constant_hits() -> void:
	await _start()
	var h := _health()
	for i in 8:
		h.sync({"id": _inst().id, "hp": 90 - i * 10, "hp_max": 100}, h._art, 0.0)
		h._process(0.1)
	assert_eq(h.hp, 20)
	assert_lte(h._lag, 0.2 + MachineHealthView.LAG_MAX + 0.001)


func test_repair_button_pays_scrap_and_heals() -> void:
	await _start()
	Run.phase.health._hurt(_inst(), _inst().hp_max * 0.5)
	await wait_seconds(POLL)
	assert_true(_health().bar_visible(), "uszkodzona")
	assert_true(_health().button().visible)
	var price := int(MachineHealth.repair_cost(_inst())["scrap"])
	assert_eq(_health()._price(), str(price))
	assert_eq(_health().button().size.y, MachineHealthView.TAG_H)
	assert_true(UiAssets.has_file(MachineHealthView.TAG) and UiAssets.has_file(MachineHealthView.TAG_HOT), "kamień")
	var scrap := Run.scrap
	_click(_health().button())
	await wait_seconds(POLL)
	assert_eq(Run.scrap, scrap - price)
	assert_eq(MachineHealth.points(_inst()), _inst().hp_max)
	assert_false(_health().button().visible)


## Cena naprawy tylko w przygotowaniu; w walce i na nagrodzie zostaje sam znak na wraku.
func test_repair_price_shows_only_in_prep() -> void:
	await _start()
	Run.machines.build(_inst().def_id, true)
	Run.phase.health._hurt(_inst(), _inst().hp_max)
	await wait_seconds(POLL)
	var tag := _health().button()
	var fx: Control = _cellar._floor.view(_inst().id).damage_fx
	assert_true(tag.is_visible_in_tree(), "przygotowanie: cena")
	assert_true(fx._sign.visible, "przygotowanie: znak")
	assert_almost_eq(tag.position.x + tag.size.x * 0.5, MachineView.SIZE.x * 0.5, 0.51, "na osi Maszyny")
	assert_true(FLOW.act(PhaseSystem.ACTION_START_WAVE))
	await wait_process_frames(2)
	assert_false(tag.visible, "fala: cena znika od razu, bez czekania na odświeżenie")
	await wait_seconds(POLL)
	assert_false(tag.visible, "fala")
	assert_true(fx._sign.visible, "fala: znak zostaje")
	assert_true(FLOW.until(PhaseSystem.HORDE))
	await wait_seconds(POLL)
	assert_false(_health().button().visible, "automat bojowy")
	for phase: StringName in [PhaseSystem.REWARD, PhaseSystem.SHOP, PhaseSystem.CHOICE]:
		Run.phase.phase = phase
		_cellar._floor.sync_repairs()
		assert_false(_health().button().visible, String(phase))


func test_repair_button_says_why_not() -> void:
	await _start()
	Run.phase.health._hurt(_inst(), _inst().hp_max * 0.5)
	Run.spend(&"scrap", Run.scrap, &"test")
	await wait_seconds(POLL)
	assert_true(_health().button().visible)
	assert_string_contains(_health().button().tooltip_text, tr("WHY_NO_SCRAP"))
	_click(_health().button())
	assert_lt(MachineHealth.points(_inst()), _inst().hp_max)


func test_broken_machine_looks_dead_until_repaired() -> void:
	await _start()
	Run.phase.health._hurt(_inst(), _inst().hp_max)
	await wait_seconds(POLL)
	var art: TextureRect = _cellar._floor.view(_inst().id).art_node()
	assert_true(_health().broken)
	var fx: Control = _cellar._floor.view(_inst().id).damage_fx
	assert_true(fx._sign.visible, "trójkątny znak")
	assert_false(_health().bar_visible(), "zniszczona bez paska")
	assert_eq(art.material, _health()._mat)
	assert_ne(art.rotation_degrees, 0.0)
	Run.phase.health.repair_all()
	await wait_seconds(POLL)
	assert_false(_health().broken)
	assert_false(fx._sign.visible, "znak znika")
	assert_null(art.material)
	assert_eq(art.rotation_degrees, 0.0)


## Naprawa z karty: karta zasłania salę, więc błysk rusza dopiero po jej zamknięciu.
func test_repair_flash_waits_for_the_closed_card() -> void:
	Settings.reduce_motion = false
	await _start()
	Run.phase.health._hurt(_inst(), _inst().hp_max)
	var tabs := (_cellar.find_child("SidePanel", true, false) as SidePanelJ4).tabs()
	await wait_until(func() -> bool: return PanelTabs.blocked() == "", 5.0)
	_cellar._open_detail(_inst().id)
	await wait_process_frames(2)
	assert_true(PanelTabs.is_open(), "karta")
	Run.phase.health.repair_all()
	await wait_seconds(MachineHealthView.FIX_S)
	assert_eq(_health()._fix_t, -MachineHealthView.FIX_WAIT_S, "czeka")
	tabs.close()
	await wait_until(func() -> bool: return _health()._fix_t > MachineHealthView.FIX_S, 3.0)
	assert_gt(_health()._fix_t, MachineHealthView.FIX_S)


func test_three_stakes_switch_by_click_and_key() -> void:
	await _start({"phase.boss.mini_hp": 40, "battle_reels.storage.max_charges": 2, BattleStakes.VISIBLE_KEY: true})
	assert_false(_stakes().visible, "przygotowanie")
	assert_true(FLOW.until(PhaseSystem.HORDE))
	await wait_seconds(POLL)
	var st := _stakes()
	assert_true(st.is_visible_in_tree())
	assert_eq(st._plates.size(), BattleReelSystem.stakes_json().size())
	_click(st._plates[1])
	assert_eq(Run.battle.stake, 2)
	assert_eq(st.level, 2)
	assert_eq(st.effect_text(), "×2,5")
	var k := InputEventKey.new()
	k.keycode = KEY_3
	k.pressed = true
	st._unhandled_input(k)
	assert_eq(Run.battle.stake, 3)
	assert_true(st.overloads())
	assert_eq(st.effect_text(), "×6 + PRZEŁADOWANIE")
	assert_true(st.can_pay(2))
	Run.spend(&"blood", Run.currency_value(&"blood"), &"test")
	assert_false(st.can_pay(0))


## Od 26.12.2026 siódma komora to „Czyszczenie ogólne”; Naprawa stoi tuż przed nią.
func test_repair_chamber_is_before_cleanup() -> void:
	await _start()
	assert_true(FLOW.until(PhaseSystem.HORDE))
	await wait_seconds(POLL)
	var skin := _cellar.find_child("BattleSkin", true, false) as BattleSkin
	assert_eq(skin._spells[-2]["id"], "repair")
	assert_eq(skin._spells.back()["id"], "cleanup")
	assert_true(UiAssets.has_file(&"reel_sym_repair"))


func test_overloaded_spell_marks_its_chamber() -> void:
	await _start({"phase.boss.mini_hp": 40})
	assert_true(FLOW.until(PhaseSystem.HORDE))
	await wait_seconds(POLL)
	Run.battle._cast("bolt", 2, true)
	await wait_seconds(0.1)
	var skin := _cellar.find_child("BattleSkin", true, false) as BattleSkin
	assert_true(skin._over["bolt"])
	assert_eq(skin._plaque_text(), "Piorun ×2")


func test_wave_payment_slip() -> void:
	await _start()
	var slip := _cellar.find_child("PaySlip", true, false) as PhasePaySlip
	EventBus.emit(&"wave_paid", {"kind": "wave", "boss": "", "pay": {"blood": 50, "scrap": 1}, "depth": 1, "wave": 1})
	await wait_process_frames(3)
	assert_eq(slip.texts(), ["ZAPŁATA ZA FALĘ", "+50", "+1"] as Array[String])
	await wait_seconds(PhasePaySlip.STAY_S + 0.2)
	assert_false(slip.busy())
	EventBus.emit(&"wave_paid", {"kind": "wave", "boss": "", "pay": {"blood": 50}, "depth": 1, "wave": 1})
	await wait_process_frames(3)
	assert_true(slip.pending())
	EventBus.emit(&"wave_started", {"depth": 1, "wave": 2, "kind": "wave", "boss": "", "count": 1})
	assert_false(slip.pending(), "następna fala zdejmuje kwit")


## Łup z zabójstw wchodzi z zapłatą: kartka rozpisuje stawkę, łup i sumę.
func test_payment_lists_the_wave_loot() -> void:
	await _start()
	var slip := _cellar.find_child("PaySlip", true, false) as PhasePaySlip
	EventBus.emit(&"wave_paid", {"kind": "wave", "boss": "", "pay": {"blood": 60, "scrap": 1, "souls": 8},
		"base": {"blood": 50, "scrap": 1}, "loot": {"blood": 10, "souls": 8}, "depth": 1, "wave": 1})
	await wait_process_frames(3)
	assert_eq(slip.texts(), ["ZAPŁATA ZA FALĘ", tr("UI_PAY_BASE"), "+50", "+1", tr("UI_PAY_LOOT"), "+10", "+8",
		tr("UI_PAY_TOTAL"), "+60", "+1", "+8"] as Array[String])


func test_payment_flies_and_the_counter_waits() -> void:
	Settings.reduce_motion = false
	await _start()
	var slip := _cellar.find_child("PaySlip", true, false) as PhasePaySlip
	var before := slip.res.shown(&"blood")
	Run.earn(&"blood", 50, &"test")
	EventBus.emit(&"wave_paid", {"kind": "wave", "boss": "", "pay": {"blood": 50}, "depth": 1, "wave": 1})
	assert_eq(slip.res.shown(&"blood"), before)
	await wait_until(func() -> bool: return slip.res.shown(&"blood") == before + 50, 4.0)
	assert_eq(slip.res.shown(&"blood"), before + 50)


func test_machine_panel_stays_shut_in_battle() -> void:
	await _start({"phase.boss.mini_hp": 40})
	assert_true(FLOW.until(PhaseSystem.HORDE))
	await wait_seconds(POLL)
	var tabs := (_cellar.find_child("SidePanel", true, false) as SidePanelJ4).tabs()
	_cellar._open_detail(_inst().id)
	assert_eq(tabs.open_tab, &"")


func test_report_names_the_reason() -> void:
	var s := (load("res://scenes/screens/life_summary/life_summary.tscn") as PackedScene).instantiate() \
		as LifeSummaryScreen
	s.setup({"won": false, "reason": "machines_destroyed", "scar_rows": []})
	add_child_autofree(s)
	var texts: Array = s.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)
	assert_has(texts, "Powód: Maszyny zniszczone")
