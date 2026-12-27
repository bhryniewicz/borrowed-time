# Piwnica v4 (przegląd 13.11 – Z06, Z07-UI, Z09-UI, Z10, Z14, Z22): komponenty UI bez pełnej gry.
# - PerkStrip (17.12 – zamiast wachlarza Ręki): płytki przy dole, najechanie unosi (bez – przy „Ogranicz ruch”), dip,
# - Damned: sam sprite – bez liczb, podpowiedzi i klikania,
# - ResourceRowJ4 v5: 3 kolumny (Krew, Dusze, Gniazda), podpowiedź zaczyna się od nazwy,
# - SidePanelJ4 v6 (automat, 14.12): szerokość ramy z v6/side-panel-slots.json (`_width`), rama `side_panel_v6_*`,
#   bębny i wajcha w slotach; karty wnęk usunięte 22.12.2026 (ostatnia: BACKROOM).
extends GutTest

const DAMNED := preload("res://scenes/ui/components/damned.tscn")
const CELLAR := "res://scenes/cellar/cellar.tscn"


func before_all() -> void:
	Settings.set(&"persist", false)


func after_each() -> void:
	Settings.set_value(&"reduce_motion", false)
	DB.reset_overrides()


func test_perk_strip_tiles_hover_and_reduce_motion() -> void:
	var host := Control.new()
	host.size = Vector2(1920, 1080)
	add_child_autofree(host)
	var strip := PerkStrip.new()
	host.add_child(strip)
	strip.place(1920 - SidePanelJ4.frame_width())
	var demo := PerkStrip.demo_items(8)
	assert_eq(demo.size(), 8, "zestaw demonstracyjny ma zadaną liczbę płytek")
	for it: Dictionary in demo:
		assert_true(UiAssets.has(StringName(str(it["icon_id"]))), "ikona z manifestu: %s" % it["icon_id"])
	Settings.set_value(&"reduce_motion", true)
	strip.set_items(demo)
	assert_eq(strip.tiles().size(), 8)
	var t0 := strip.tiles()[0]
	var y := t0.position.y
	assert_true(t0.position.y + t0.size.y <= 1080.0, "płytka przy dolnej krawędzi, w ekranie")
	strip.hover_tile(0)
	assert_eq(strip.hovered(), 0)
	assert_eq(t0.position.y, y, "Ogranicz ruch – bez uniesienia")
	Settings.set_value(&"reduce_motion", false)
	strip.hover_tile(1)
	assert_eq(strip.hovered(), 1, "najechanie przechodzi na drugą płytkę")
	assert_lt(strip.tiles()[1].position.y, y, "uniesienie płytki")


func test_perk_strip_side_layout_and_levels() -> void:
	var host := Control.new()
	host.size = Vector2(1920, 1080)
	add_child_autofree(host)
	var strip := PerkStrip.new()
	strip.layout = &"side"
	host.add_child(strip)
	var fw := 1920.0 - SidePanelJ4.frame_width()
	strip.place(fw)
	var demo := PerkStrip.demo_items(10)
	var lv: Array[int] = []
	for it: Dictionary in demo:
		lv.append(int(it["level"]))
	assert_true(lv.has(1) and lv.has(2) and lv.has(3), "zestaw demonstracyjny ma poziomy 1, 2 i 3")
	Settings.set_value(&"reduce_motion", true)
	strip.set_items(demo)
	var t0 := strip.tiles()[0]
	assert_lt(t0.position.x + t0.size.x, fw + 1.0, "kolumna w polu gry, przy prawej krawędzi")
	assert_gt(t0.position.x, fw - 200.0)
	assert_eq(strip.tiles()[1].position.x, t0.position.x, "kolejna płytka pod spodem")
	assert_gt(strip.tiles()[1].position.y, t0.position.y)
	assert_lt(strip.tiles()[9].position.x, t0.position.x, "za długa kolumna zawija się w lewo")
	var i1 := -1
	var one := -1
	for k in demo.size():
		var mx := PerkStrip.max_level(demo[k])
		assert_eq(strip.dot_count(demo[k]), mx if mx > 1 else 0, "tyle kropek, ile poziomów")
		if lv[k] == 1 and mx == 3 and i1 < 0:
			i1 = k
		if mx == 1 and one < 0:
			one = k
	assert_true(i1 >= 0 and one >= 0, "zestaw ma perki o 1 i 3 poziomach")
	strip.set_level(one, 2)
	assert_eq(strip.level(one), 1, "perk jednopoziomowy nie rośnie")
	strip.set_level(i1, 2)
	assert_eq(strip.level(i1), 2)
	assert_false(strip.upgrading(i1), "Ogranicz ruch – ulepszenie bez animacji")
	Settings.set_value(&"reduce_motion", false)
	strip.set_level(i1, 3)
	assert_true(strip.upgrading(i1), "animacja ulepszenia")
	strip.set_level(i1, 9)
	assert_eq(strip.level(i1), 3, "poziom ograniczony do 3")
	strip.set_layout(&"bottom")
	assert_eq(strip.tiles()[1].position.y, strip.tiles()[0].position.y, "przełączenie na rząd")


func test_damned_is_only_a_figure() -> void:
	var d := DAMNED.instantiate() as Damned
	d.set_victim({"id": 2, "weight": "hardened"})
	add_child_autofree(d)
	assert_eq(d.find_children("*", "Label", true, false).size(), 0, "bez liczb nad stworem")
	for c: Control in d.find_children("*", "Control", true, false):
		assert_eq(c.tooltip_text, "", "bez podpowiedzi (15.11)")
		assert_eq(c.mouse_filter, Control.MOUSE_FILTER_IGNORE, "stwora się nie klika")


func test_currencies_three_columns_tooltip_starts_with_name() -> void:
	var r := ResourceRowJ4.new()
	add_child_autofree(r)
	var cols := [["cur_blood", "HUD_BLOOD"], ["cur_souls", "HUD_SOULS"], ["cur_slots", "HUD_SLOTS_NAME"],
		["cur_slots", "HUD_SCRAP"]]
	var boxes := r.find_children("Cur_*", "Control", false, false)
	assert_eq(boxes.size(), cols.size(), "Krew · Dusze · Gniazda albo Zawory")
	var i := 0
	for c: Array in cols:
		var slot: String = c[0]
		var box := boxes[i] as Control
		# 18.12: kolumna = slot liczby poszerzony w górę o ikonę (ikony rysuje gra, nie rama)
		var sr := SidePanelSlots.rect(slot)
		assert_eq(Rect2(box.position + r.position, box.size).end, sr.end, "%s – dół i boki w slocie" % slot)
		assert_eq(box.position.x + r.position.x, sr.position.x, "%s w slocie (x)" % slot)
		assert_true(box.tooltip_text.begins_with(tr(c[1])), "podpowiedź zaczyna się od nazwy")
		i += 1


## Autor 24.12.2026: limit Gniazd wyłączony w danych – licznik i dopisek znikają z layoutu, z flagą wracają.
func test_slots_counter_follows_limit_flag() -> void:
	var r := ResourceRowJ4.new()
	add_child_autofree(r)
	var node := {"family": "mech", "tier": 1, "slot_size": 1}
	for on: bool in [true, false]:
		DB.balance.override("floor.slots_block", on)
		r.refresh()
		assert_eq((r.get_node(^"Cur_scrap") as Control).visible, not on, "bez limitu – w tym miejscu Zawory")
		assert_eq((r.get_node(^"Cur_slots") as Control).visible, on, "kolumna Gniazd")
		assert_true((r.get_node(^"Cur_blood") as Control).visible)
		assert_eq(SchemBits.line_text(node).contains(SchemBits.slots_text(1)), on, "dopisek w opisie schematu")
	Run.earn(&"scrap", 7, &"test")
	r._process(0.0)
	var l := (r._cols[&"scrap"] as Dictionary)["label"] as Label
	assert_eq(l.text, str(Run.scrap), "licznik Złomu idzie za stanem")
	assert_eq((r.get_node(^"Cur_scrap") as Control).tooltip_text, "%s %d" % [tr("HUD_SCRAP"), Run.scrap])
	assert_true(r._bump.has(&"scrap"), "podskakuje przy przychodzie")


func test_side_panel_frame_and_slots() -> void:
	var p := SidePanelJ4.new()
	p.size = Vector2(SidePanelJ4.frame_width(), 1080)
	add_child_autofree(p)
	assert_eq(SidePanelJ4.frame_width(), int(SidePanelSlots.meta("_width", 0)), "szerokość ramy z JSON slotów")
	assert_eq(p.panel_w, SidePanelJ4.frame_width())
	var frame := p.get_node(^"Frame") as TextureRect
	assert_eq(frame.texture, UiAssets.texture(SidePanelJ4.FRAME_TOP), "v6: góra ramy z manifestu")
	assert_eq(frame.stretch_mode, TextureRect.STRETCH_KEEP, "bez skalowania")
	assert_eq(frame.texture_filter, UiAssets.texture_filter(SidePanelJ4.FRAME_TOP), "filtr z manifestu")
	# 21.12.2026: wnęka SCHEMATICS usunięta razem ze Stołem kreślarskim (schematy tylko z bonusu automatu)
	assert_null(p.find_child("Card_schematics", true, false), "bez wnęki SCHEMATICS")
	# 22.12.2026 (autor): lista kategorii i stary Warsztat usunięte – do Maszyn tylko zębatką (PanelTabs)
	for id: StringName in [&"build", &"helpers", &"demon", &"envelopes"]:
		assert_null(p.find_child("Card_%s" % String(id), true, false), "bez karty kategorii %s" % id)
	assert_null(p.find_child("Card_perk_tree", true, false), "22.12.2026: bez karty PERK TREE (drzewko usunięte)")
	assert_null(p.find_child("Card_backroom", true, false), "22.12.2026: bez wnęki BACKROOM (Zaplecze usunięte)")
	assert_not_null(p.reels(), "v6: bębny automatu w panelu")
	assert_not_null(p.lever(), "v6: wajcha na ramie")
	for i in 9:
		assert_true(SidePanelSlots.rect("reel_%d" % i).has_area(), "slot pola bębna %d" % i)
	var bottom := p.get_node(^"Bottom") as TextureRect
	var fill := p.get_node(^"Fill") as TextureRect
	assert_eq(frame.size.y + bottom.size.y, 1080.0, "przy 1080: góra + dół, bez pasa")
	assert_false(fill.visible)
	# okno wyższe (aspect expand): dół przy dolnej krawędzi, pas pomiędzy
	p.size = Vector2(SidePanelJ4.frame_width(), 1440)
	assert_eq(bottom.position.y + bottom.size.y, 1440.0, "dół przypięty do dołu")
	assert_true(fill.visible)
	assert_eq(fill.position.y, frame.size.y)
	assert_eq(fill.size.y, 1440.0 - frame.size.y - bottom.size.y, "pas wypełnia różnicę")


# --- fala 3: Z08-UI, Z11-UI, Z12 -----------------------------------------------------------------------------------

func test_machine_bar_is_low() -> void:
	assert_eq(MachineView.BAR, Vector2(64, 3), "D239: pasek pracy 3 px")


func test_ring_forge_fx_drops_ring_and_respects_reduce_motion() -> void:
	var ring := Control.new()
	ring.position = Vector2(10, 100)
	add_child_autofree(ring)
	var fx := RingForgeFx.new()
	add_child_autofree(fx)
	assert_true(fx.start(Vector2(20, 120), ring))
	assert_eq(ring.position.y, 100.0 + RingForgeFx.DROP[0], "pierścień opada skokami")
	Settings.set_value(&"reduce_motion", true)
	var fx2 := RingForgeFx.new()
	add_child(fx2)
	assert_false(fx2.start(Vector2.ZERO, null), "Ogranicz ruch – bez efektu")


func test_chute_tip_has_no_buy_button() -> void:
	var t := ChuteTip.new()
	add_child_autofree(t)
	assert_eq(t.find_children("*", "Button", true, false).size(), 0, "Z08: zakup tylko w Ladzie")


# --- 23.12.2026: bez demona i dymków w Piwnicy ---------------------------------------------------------------------

func test_cellar_has_no_demon_and_no_stats_tip() -> void:
	Save.enabled = false
	GameAPI.start_life({"seed": 3})
	var cellar := (load(CELLAR) as PackedScene).instantiate() as Control
	add_child_autofree(cellar)
	await get_tree().process_frame
	assert_null(cellar.find_child("DemonBar", true, false))
	var niche := cellar.find_children("*", "HourglassNiche", true, false)[0] as Control
	assert_eq(niche.tooltip_text, "", "bez dymka ze statystykami przy bębnach")


## Autor 24.12.2026: bieg bez perków = pusty dół ekranu; zostaje sama teczka przedmiotów.
func test_cellar_start_without_perks_shows_no_tiles() -> void:
	Save.enabled = false
	GameAPI.start_life({"seed": 3})
	var cellar := (load(CELLAR) as PackedScene).instantiate() as Control
	add_child_autofree(cellar)
	await wait_process_frames(3)
	var strip := cellar.find_children("*", "PerkStrip", true, false)[0] as PerkStrip
	assert_eq(Run.perks.size(), 0)
	assert_eq(strip.tiles().size(), 0, "0 kamieni perków")
	assert_true((cellar.find_children("*", "GearFolder", true, false)[0] as Control).visible, "teczka zostaje")


func test_panel_tabs_three_stone_buttons() -> void:
	Save.enabled = false
	GameAPI.start_life({"seed": 3})
	var p := SidePanelJ4.new()
	p.size = Vector2(SidePanelJ4.frame_width(), 1080)
	add_child_autofree(p)
	var tabs := p.tabs()
	assert_not_null(tabs, "zakładki pod licznikami (sloty tab_*)")
	for t: Array in PanelTabs.TABS:
		var id: StringName = t[0]
		var b := tabs.button(id)
		assert_not_null(b, "przycisk %s" % id)
		assert_ne(b.text, "", "napis z tr()")
		var arch := SidePanelSlots.rect(str(t[3]))
		assert_true(Rect2(b.position, b.size).encloses(arch), "przycisk obejmuje tabliczkę %s" % id)
		assert_true(b.position.x >= 0.0 and b.position.x + b.size.x <= p.panel_w, "w ramie panelu")
		assert_eq(b.icon_id(false), StringName("panel_tab_%s_stone" % id), "spoczynek – jaśniejsza szara ikona")
		assert_true(UiAssets.has(b.icon_id(false)), "ikona spoczynku w manifeście (%s)" % id)
		assert_true(b.arch.has_point(b.icon_center()), "ikona na tabliczce")
	assert_not_null(tabs.get_node_or_null(^"Bay"), "wnęka z kolumnami za tabliczkami")
	tabs.refresh()
	assert_false(tabs.button(&"machines").disabled, "w życiu zakładka MASZYNY dostępna")
	tabs.button(&"machines").pressed.emit()
	assert_eq(tabs.open_tab, &"machines", "MACHINES otwiera ekran zakładki (MachinesScreen, nie open_build)")
	var ms := tabs.find_child("MachinesScreen", true, false) as MachinesScreen
	assert_not_null(ms, "MachinesScreen w warstwie zakładek")
	ms.refresh()
	assert_eq(ms.find_children("Hit_*", "", true, false).size(), MachinesScreen.MAX_SLOTS, "Maszyny wybranej kategorii")
	# 21.12.2026 (autor): schematów się nie kupuje – Maszyna bez schematu zablokowana, bez odesłania do sklepu
	var locked := &""
	for f: StringName in MachinesScreen.FAMS:
		for d: MachineDef in DB.machines_by_family(f):
			if locked == &"" and not ms._acts.has(d.id):
				locked = d.id
	assert_ne(locked, &"", "jest Maszyna bez schematu")
	ms.pick((DB.machine(locked) as MachineDef).family)
	ms.press(locked)
	assert_null(ms.panel(), "bez schematu nie ma wejścia w kartę (26.12.2026)")
	assert_false(ms.can_build(locked), "bez schematu – nie da się zbudować")
	assert_eq(ms.slot(locked).state, &"locked", "kłódka")
	assert_true(ms.slot(locked).costs.is_empty(), "bez ceny")
	assert_eq(tabs.open_tab, &"machines", "żadnego przejścia do sklepu")
	tabs.close()
	assert_not_null(tabs.button(&"alembic"), "trzecia zakładka = ALEMBIK")
	tabs.open(&"alembic")
	assert_eq(tabs.open_tab, &"alembic", "ALEMBIC otwiera ekran zakładki")
	var al := tabs.find_child("AlembicTabScreen", true, false) as AlembicTabScreen
	assert_not_null(al, "AlembicTabScreen w warstwie zakładek")
	al.refresh()
	assert_eq(al.find_children("Chamber_*", "", true, false).size(), AlembicTabScreen.CHAMBERS, "3 komory")
	assert_null(al.find_child("Back", true, false), "Alembik bez przycisku WRÓĆ (21.12.2026)")
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	al._input(esc)
	assert_eq(tabs.open_tab, &"", "Esc zamyka zakładkę")
	tabs.open(&"alembic")
	tabs.button(&"alembic").pressed.emit()
	assert_eq(tabs.open_tab, &"", "drugi klik ikony zakładki zamyka ekran")
	GameAPI.decide({"id": "debug_end_life"})


## 18.12.2026 (przegląd zakładek): zakładka nie otwiera się w trakcie wyboru w automacie (papirusy Ocalonego) i
## zamyka się sama na `close_requested` (jeden kontrakt; ekran nie zwalnia się sam).
func test_panel_tabs_blocked_by_reel_choice() -> void:
	Save.enabled = false
	GameAPI.start_life({"seed": 3})
	var p := SidePanelJ4.new()
	p.size = Vector2(SidePanelJ4.frame_width(), 1080)
	add_child_autofree(p)
	var tabs := p.tabs()
	assert_eq(PanelTabs.blocked(), "", "w zwykłej grze zakładki dostępne")
	Run.reels.survivor_pending = 1
	assert_eq(PanelTabs.blocked(), "reels", "wybór Ocalonego w automacie blokuje zakładki")
	tabs.open(&"shop")
	assert_eq(tabs.open_tab, &"", "SKLEP nie otwiera się pod wyborem")
	Run.reels.survivor_pending = 0
	tabs.open(&"shop")
	assert_eq(tabs.open_tab, &"shop", "po wyborze – otwiera się")
	var shop := tabs.find_child("ShopScreen", true, false) as ShopScreen
	assert_not_null(shop, "ShopScreen w warstwie zakładek")
	assert_false(shop.has_signal(&"closed"), "jeden kontrakt zamykania: close_requested")
	shop.close()
	assert_eq(tabs.open_tab, &"", "close_requested zamyka zakładkę w hoście")
	GameAPI.decide({"id": "debug_end_life"})


## 18.12.2026: zaległy Ocalony bez żadnej dostępnej opcji (pomocnicy pełni, brak wolnego kotła) – papirusy się nie
## otwierają z samymi wygaszonymi opcjami i nie blokują wajchy (logika odsyła go domyślną trasą przy spinie).
func test_survivor_choice_without_options_keeps_lever_free() -> void:
	Save.enabled = false
	GameAPI.start_life({"seed": 3, "overrides": {"helpers.slots_block": true,
		"survivors.alembic_cauldrons_start": 0}})
	for i in Run.helpers.slots():  # miejsca pomocników zajęte (slots_block) – Kat i Spowiednik niedostępni
		var h := HelperSystem.HelperInst.new()
		h.def_id = &"executioner"
		Run.helpers.list.append(h)
	var p := SidePanelJ4.new()
	p.size = Vector2(SidePanelJ4.frame_width(), 1080)
	add_child_autofree(p)
	var ch := p.survivor_choice()
	assert_not_null(ch, "wybór Ocalonego w panelu")
	Run.reels.survivor_pending = 1
	var picks := GameAPI.available_actions().filter(func(a: Dictionary) -> bool:
		return str(a.get("id", "")) == ReelSurvivorChoice.ACTION)
	assert_eq(picks.size(), 3, "trzy opcje z akcji reels_survivor_pick")
	assert_true(picks.all(func(a: Dictionary) -> bool: return not bool(a.get("enabled", true))),
		"żadna opcja niedostępna (warunek testu)")
	ch._refresh()
	for i in 3:
		ch._process(ReelSurvivorChoice.REOPEN_S)
	assert_eq(ch.state, ReelSurvivorChoice.St.HIDDEN, "papirusy się nie otwierają")
	assert_true(ch.stuck(), "stan: zaległy bez opcji")
	assert_false(p.lever().busy, "wajcha czynna")
	assert_false(Hourglass.is_paused_by(Hourglass.PAUSE_REELS_SURVIVOR_ANIM), "bez pauzy animacji wyboru")
	Run.reels.survivor_pending = 0
	ch._refresh()
	ch._process(0.1)
	assert_false(ch.stuck(), "po odesłaniu Ocalonego stan czysty")
	GameAPI.decide({"id": "debug_end_life"})


## Przemiana w maszynę bonusową i powrót: kaptur widać dokładnie tam, gdzie stoi zwykła rama (bez pustego łuku).
func test_hood_follows_bonus_curtain() -> void:
	Save.enabled = false
	GameAPI.start_life({"seed": 3})
	var p := SidePanelJ4.new()
	p.size = Vector2(SidePanelJ4.frame_width(), 1080)
	add_child_autofree(p)
	var c := p.crest()
	var b := p.get_node(^"ReelBonus") as ReelBonus
	var h := ReelBonusMorph.PANEL_H
	assert_eq(c.open_band(), Vector2(0, h), "zwykła maszyna – cały kaptur")
	b.state = ReelBonus.St.BACK
	b.morph.t_out = 0.0
	assert_true(b.volt(), "domyślna skórka bonusu – elektryczna (powrót od dołu)")
	while b.morph.band().y >= h:
		b.morph.t_out += 0.02
	assert_eq(c.open_band(), Vector2(b.morph.band().y, h), "powrót elektryczny: kaptur pod czołem łuku")
	b.morph.volt = null  # dawna krwawa skórka: kurtyna zabiera ramę od góry
	b.morph.t_out = 0.0
	while b.morph.band().x <= 0.0:
		b.morph.t_out += 0.02
	assert_eq(c.open_band(), Vector2(0, b.morph.band().x), "powrót: kaptur od pierwszego odsłoniętego piksela ramy")
	b.morph.t_out = -1.0
	b.state = ReelBonus.St.WAIT
	assert_eq(c.open_band().y - c.open_band().x, 0.0, "bonus stoi – kaptur zakryty")
	GameAPI.decide({"id": "debug_end_life"})


func test_class_power_crest_pips_click_and_power_fx() -> void:
	Save.enabled = false
	GameAPI.start_life({"seed": 3, "character": "gambler", "overrides": {"reels.class_power.gambler.max": 1}})
	var p := SidePanelJ4.new()
	p.size = Vector2(SidePanelJ4.frame_width(), 1080)
	add_child_autofree(p)
	var c := p.crest()
	assert_not_null(c.hood(), "kaptur w łuku")
	for n: Node in [c, p.power_fx()] + c.find_children("*", "", true, false) + p.power_fx().get_children():
		if n is CanvasItem:
			assert_eq((n as CanvasItem).z_index, 0, "%s: z_index wychodzi nad menu i druki" % n.name)
	c._sync_run()
	var cp: Dictionary = (Run.snapshot()["reels"] as Dictionary)["class_power"]
	assert_eq(c.segments, int(cp["max"]), "lampek = max ze snapshotu")
	assert_eq(c.pip_centers().size(), int(cp["max"]))
	assert_eq(c.mouse_default_cursor_shape, Control.CURSOR_POINTING_HAND, "kaptur klikalny z postacią")
	assert_ne(c.tooltip_text, "", "podpowiedź z nazwą mocy")
	c.press()  # nienaładowana – odmowa, bez decyzji
	assert_eq(int(Run.snapshot()["reels"]["class_power"]["charge"]), 0)
	assert_not_null(p.power_fx(), "efekty mocy na maszynie")
	var guard := 0
	var ready := false
	while not ready and guard < 300:
		guard += 1
		for a: Dictionary in GameAPI.available_actions():
			if a["id"] == &"pull_lever" and bool(a.get("enabled", false)):
				GameAPI.decide({"id": "pull_lever", "params": {}})
				break
		ready = bool(GameAPI.available_actions().any(func(a: Dictionary) -> bool:
			return a["id"] == &"reels_class_power" and bool(a.get("enabled", false))))
	assert_true(ready, "kaptur naładowany spinami")
	watch_signals(EventBus)
	c._sync_run()
	c.press()
	assert_signal_emitted(EventBus, "reels_class_power_used", "klik w gotowy kaptur = reels_class_power")
	GameAPI.decide({"id": "debug_end_life"})


## 18.12.2026 (prośba autora): zakup Maszyny w zakładce MASZYNY zamyka zakładkę, na ekranie głównym startuje promień
## przywołania (MachineSummonFx – materiał na grafice Maszyny); Maszyna startowa (darmowa) bez efektu.
func test_machine_buy_closes_tab_and_starts_summon_fx() -> void:
	Save.enabled = false
	GameAPI.start_life({"seed": 3})
	Run.earn(&"blood", 2000, &"test")
	Run.earn(&"souls", 2000, &"test")
	Run.scrap = 60
	Run.schematics.grant(&"exorcism_bell", &"debug")
	var cellar := (load(CELLAR) as PackedScene).instantiate() as Control
	add_child_autofree(cellar)
	await get_tree().process_frame
	await get_tree().process_frame
	var host := cellar.find_child("SummonFx", true, false)
	assert_not_null(host, "warstwa przywołań w świecie Piwnicy")
	assert_null(host.call(&"fx_for", Run.machines.instances[0].id), "Maszyna startowa – bez promienia")
	var tabs := cellar.find_children("*", "PanelTabs", true, false)[0] as PanelTabs
	tabs.open(&"machines")
	assert_eq(tabs.open_tab, &"machines")
	var ms := tabs.find_child("MachinesScreen", true, false) as MachinesScreen
	ms.refresh()
	# 27.12.2026: klik w druk, stempel, potem gniazdo wskazane w sali
	assert_true(ms.can_build(&"exorcism_bell"), "Maszyna do kupienia")
	var n := Run.machines.instances.size()
	ms.slot(&"exorcism_bell").build_pressed.emit(&"exorcism_bell")
	ms.finish_stamp()
	assert_eq(Run.machines.instances.size(), n, "sam druk nie buduje")
	assert_eq(tabs.open_tab, &"", "po pieczątce zakładka się zamyka – ekran główny")
	var place: Control = cellar.get_node(^"Nests").mode
	assert_true(place.active(), "wskazywanie gniazda")
	place._point(3)
	place.confirm()
	assert_false(place.active())
	assert_eq(Run.machines.instances.size(), n + 1, "Maszyna zbudowana (GameAPI.decide)")
	assert_eq(Run.machines.instances[-1].cells, [3] as Array[int], "we wskazanym gnieździe")
	var mid: int = Run.machines.instances[-1].id
	await get_tree().process_frame
	await get_tree().process_frame
	var fx := host.call(&"fx_for", mid) as MachineSummonFx
	assert_not_null(fx, "promień przywołania dla kupionej Maszyny")
	var v := (cellar.find_child("Floor", true, false) as FloorView).view(mid)
	assert_true(v.art_node().material is ShaderMaterial, "grafika Maszyny w materiale rozpuszczania")
	EventBus.emit(&"trap_effect", {"machine": mid})  # uderzyła w trakcie → od razu wygaszenie
	assert_true(fx.elapsed() >= MachineSummonFx.THREAD_S)
	fx._process(MachineSummonFx.END_S)
	assert_null(v.art_node().material, "po efekcie grafika bez materiału")
	# Ogranicz ruch: sam zanik Maszyny – bez kolumny, znaku, iskier
	Settings.set_value(&"reduce_motion", true)
	var rm := MachineSummonFx.new()
	host.add_child(rm)
	rm.start(v, &"seal", 0.0)
	assert_true(rm.reduced)
	assert_eq(rm.get_child_count(), 0, "bez promienia, błysku i iskier")
	rm.queue_free()
	GameAPI.decide({"id": "debug_end_life"})


## 25.12.2026: przywołanie w barwie rodziny pułapki – każda inna, nic ze złota.
func test_summon_colors_per_trap_family() -> void:
	var seen: Array[Color] = []
	for f: StringName in MachinesScreen.FAMS:
		var c := MachineSummonFx.colors_for(f)
		assert_false(c["mantle"] in seen, "%s – własna barwa" % f)
		seen.append(c["mantle"])
		for k: String in ["mantle", "deep", "core", "edge", "light"]:
			assert_false(c[k] in [Pal.GOLD, Pal.GOLD_DARK], "%s.%s bez złota" % [f, k])


## 18.12.2026 (autor: „usuńmy animację wielkiego strzału”): wielka wygrana (tier 3) bez pełnego ekranu i bez mocnego
## wariantu pola – linie po kolei, każda z mocnym pokazem; blokada wajchy krótsza niż z pokazem.
func test_huge_win_plays_lines_without_big_shot() -> void:
	var w := {"sym": "blood", "res": "blood", "amount": 10.0, "grade": 1, "cells": [0, 1, 2]}
	var w2 := w.duplicate()
	w2["line"] = 1
	w2["cells"] = [3, 4, 5]
	w["line"] = 0
	var p := {"grid": [], "wins": [w, w2], "total": {"blood": 20.0}, "tier": 3, "mode": "normal",
		"shout_tier": 0, "bonus_triggered": false}
	assert_false(ReelBigShot._wants(p), "pełnoekranowy Wielki Strzał wyłączony")
	var r := ReelPlay.from_payload(p)
	assert_false(r.big_shot, "bez pokazu Wielkiego Strzału")
	assert_false(r.board_big, "bez mocnego wariantu w polu wygranych")
	assert_eq(r.shows.size(), 2, "dwie linie – dwa pokazy po kolei")
	assert_lt(r.end_s, 4.8, "blokada wajchy krótsza niż z mocnym wariantem 2 linii (4,8 s)")
	for k in 2:
		assert_true(ReelWinFx.strong_show(p, k), "wielka wygrana – mocny pokaz linii %d" % k)
	p["bonus_triggered"] = true
	assert_false(ReelWinFx.strong_show(p, 0), "wejście w bonus – bez mocnego pokazu linii")
	# autor 18.12.2026: „jest wygrany bonus” – spin wyzwalający bonus dostaje pełny dawny pokaz (także przy 2 liniach)
	assert_true(ReelBigShot._wants(p), "pokaz Wielkiego Strzału startuje tylko przy bonus_triggered")
	var rb := ReelPlay.from_payload(p)
	assert_true(rb.big_shot, "wejście w bonus – pokaz Wielkiego Strzału")
	assert_false(ReelWinFx.owns(rb), "bez pokazów linii v2 (kwota w polu) – kwota na tabliczce")
	# autor 19.12.2026 („nie animuje każdej wygranej linii”): pola linii grają pokaz symbolu także przy wejściu w bonus
	assert_true(ReelWinFx.animates(rb), "wejście w bonus – trafione pola grają pokaz symbolu")
	for li: Variant in DB.balance.get_value("reels.lines", []):
		var wl := {"sym": "soul", "res": "souls", "amount": 6.0, "grade": 1, "line": 0, "cells": li}
		var rl := ReelPlay.from_payload({"grid": [], "wins": [wl], "total": {}, "tier": 1, "mode": "normal"})
		assert_true(ReelWinFx.animates(rl), "linia %s – pokaz symboli" % str(li))
		assert_eq(Array(rl.shows[0]["cells"]), Array(li).map(func(c: Variant) -> int: return int(c)),
			"linia %s – wszystkie 3 pola w pokazie" % str(li))
	var pb := p.duplicate()
	pb["mode"] = "bonus"
	assert_false(ReelBigShot._wants(pb), "spin bonusowy – bez pokazu")
	var one := {"grid": [], "wins": [w], "total": {"blood": 10.0}, "tier": 2, "mode": "normal",
		"shout_tier": 2, "bonus_triggered": false}
	assert_false(ReelBigShot._wants(one), "zwykła wygrana – bez pokazu")


## 27.12.2026 (autor: „usuńmy na razie to ciach i tak dalej”): żadnych okrzyków przy wygranej – ani węzłów, ani
## tekstów; siła pokazu linii (cięcie, pęknięcia) zostaje z payloadu.
func test_no_win_shouts() -> void:
	Save.enabled = false
	GameAPI.start_life({"seed": 42})
	Run.blood = 100000  # kręcenie kosztuje monety
	var p := SidePanelJ4.new()
	p.size = Vector2(SidePanelJ4.frame_width(), 1080)
	add_child_autofree(p)
	assert_not_null(p.find_child("WinFx", true, false), "animacje kafelków zostają")
	assert_null(p.find_child("WinShout", true, false), "bez okrzyku na nadprożu")
	for res: String in ["BLOOD", "SOULS", "SAND", "SURVIVOR"]:
		for lvl in range(1, 5):
			var key := "HUD_REEL_FX_SHOUT_%d_%s" % [lvl, res]
			assert_eq(tr(key), key, "%s – tekst usunięty" % key)
	var w := {"sym": "blood", "res": "blood", "grade": 1}
	var pl := {"wins": [w], "tier": 1, "mode": "normal", "shout_tier": 1}
	assert_false(ReelWinFx.strong_show(pl, 0), "mała wygrana – zwykły pokaz")
	pl["shout_tier"] = 4
	assert_true(ReelWinFx.strong_show(pl, 0), "stopień spinu 4 – mocny pokaz")
	pl["mode"] = "bonus"
	assert_false(ReelWinFx.strong_show(pl, 0), "tryb bonusowy – bez mocnego pokazu")


## 18.12.2026 (autor: „można dalej kręcić wajchą, bo to gra o czasie”): w trakcie pokazu zwykłej wygranej wajcha jest
## czynna – pociągnięcie kończy pokaz (liczniki od razu zgodne ze stanem gry, bez wstrzymanych nagród) i startuje spin.
func test_lever_pull_skips_win_show() -> void:
	Save.enabled = false
	var rm := Settings.reduce_motion
	Settings.reduce_motion = false
	GameAPI.start_life({"seed": 42})
	Run.blood = 100000  # kręcenie kosztuje monety
	var p := SidePanelJ4.new()
	p.size = Vector2(SidePanelJ4.frame_width(), 1080)
	add_child_autofree(p)
	var grid := p.reels()
	var lever := p.lever()
	var found := false
	for _i in 80:
		if not _pull_available():
			break
		GameAPI.decide({"id": "pull_lever"})
		var pl := grid.play()
		if pl == null or not pl.has_wins():
			grid.skip_play()
			continue
		grid._process(float(pl.shows[0]["t0"]) + 0.05)  # bębny stoją, pierwszy pokaz trwa
		if not grid.skippable():
			grid.skip_play()
			if Run.reels.survivor_pending > 0:
				break
			continue
		found = true
		break
	assert_true(found, "seed 42: zwykła wygrana do pominięcia w 80 spinach")
	if found:
		var spins := int(Run.reels.spins)
		assert_false(lever.busy, "wajcha czynna w trakcie pokazu zwykłej wygranej")
		assert_true(lever.pull(), "pociągnięcie w trakcie pokazu")
		assert_null(grid.play(), "pokaz zakończony od razu")
		assert_eq(int(p._res._held[&"blood"]) + int(p._res._held[&"souls"]), 0, "Krew i Dusze bez wstrzymania")
		assert_eq(int(p._niche._held_ticks), 0, "timer bez wstrzymanego piasku")
		lever._process(ReelPlay.LEVER_DOWN_S + 0.01)
		assert_eq(int(Run.reels.spins), spins + 1, "następny spin wystartował")
		assert_not_null(grid.play(), "nowe pociągnięcie na bębnach")
	Settings.reduce_motion = rm
	GameAPI.decide({"id": "debug_end_life"})


func _pull_available() -> bool:
	for a: Dictionary in GameAPI.available_actions():
		if str(a.get("id", "")) == "pull_lever":
			return bool(a.get("enabled", false))
	return false


## 18.12.2026 (autor: „nie mamy aktywnego taba”): przycisk otwartej zakładki AKTYWNY (ikona w kolorze sygnału),
## pozostałe przygaszone; najechanie dalej `_lit`; klik w aktywną zakładkę ją zamyka; zablokowany – `_off`.
func test_panel_tabs_active_state() -> void:
	Save.enabled = false
	GameAPI.start_life({"seed": 3})
	var p := SidePanelJ4.new()
	p.size = Vector2(SidePanelJ4.frame_width(), 1080)
	add_child_autofree(p)
	var tabs := p.tabs()
	tabs.refresh()
	for t: Array in PanelTabs.TABS:
		var b := tabs.button(t[0])
		assert_false(b.active, "bez otwartej zakładki nic nie jest aktywne (%s)" % t[0])
		assert_false(b.dimmed, "bez otwartej zakładki nic nie jest przygaszone (%s)" % t[0])
		assert_eq(b.tooltip_text, "", "bez podpowiedzi na zakładce (autor 19.12.2026) – %s" % t[0])
	tabs.button(&"shop").pressed.emit()
	assert_eq(tabs.open_tab, &"shop")
	assert_true(tabs.button(&"shop").active, "otwarta zakładka – stan aktywny")
	assert_false(tabs.button(&"shop").dimmed)
	assert_eq(tabs.button(&"shop").icon_id(true), &"panel_tab_shop", "aktywna – zwykła ikona, koloruje ją TabSignal")
	for id: StringName in [&"machines", &"alembic"]:
		assert_false(tabs.button(id).active, "%s nieaktywna" % id)
		assert_true(tabs.button(id).dimmed, "%s przygaszona, gdy inna zakładka otwarta" % id)
	tabs.button(&"machines").pressed.emit()  # przełączenie
	assert_eq(tabs.open_tab, &"machines")
	assert_true(tabs.button(&"machines").active)
	assert_false(tabs.button(&"shop").active, "poprzednia zakładka traci stan aktywny")
	assert_true(tabs.button(&"shop").dimmed)
	# 24.12.2026 (autor): „czeka coś nowego” = świecąca ikona (bez czerwonego kamienia w rogu), otwarta – stały kolor
	tabs.set_process(false)
	for id: StringName in [&"machines", &"shop"]:
		tabs.button(id).fresh = true
	await get_tree().process_frame
	await get_tree().process_frame
	for id: StringName in [&"machines", &"shop"]:
		var sig := tabs.button(id)._signal
		assert_null(tabs.button(id).get_node_or_null(^"Stud"), "bez znacznika w rogu (%s)" % id)
		assert_true(sig.visible, "ikonę rysuje TabSignal (%s)" % id)
		assert_eq(float(sig._mat.get_shader_parameter(&"amount")), 1.0, "ikona w kolorze (%s)" % id)
		assert_eq(sig._tex, UiAssets.texture(StringName("panel_tab_%s" % id)), "zwykła ikona, nie szara (%s)" % id)
	assert_false(tabs.button(&"shop")._signal._open, "czeka – ruch i puls")
	assert_true(tabs.button(&"machines")._signal._open, "otwarta wygrywa – bez ruchu i pulsu")
	assert_false(tabs.button(&"alembic")._signal.visible, "nic nie czeka – szara ikona spoczynku")
	tabs.set_process(true)
	tabs.button(&"machines").pressed.emit()  # klik w aktywną – zamyka
	assert_eq(tabs.open_tab, &"", "klik w aktywną zakładkę ją zamyka")
	for t: Array in PanelTabs.TABS:
		assert_false(tabs.button(t[0]).active)
		assert_false(tabs.button(t[0]).dimmed)
	Settings.set_value(&"reduce_motion", true)
	tabs.open(&"alembic")
	tabs.close()
	tabs.button(&"shop").disabled = true
	assert_eq(tabs.button(&"shop").icon_id(true), &"panel_tab_shop_off", "zablokowany – `_off`")
	GameAPI.decide({"id": "debug_end_life"})


## 24.12.2026: trafienie bonusu zawsze kończy stempel (BonusStampEntry) – cień przed końcem pociągnięcia, uderzenie =
## start przemiany panelu; wajcha zablokowana do końca przemiany.
func test_bonus_trigger_starts_banner() -> void:
	Save.enabled = false
	GameAPI.start_life({"seed": 3})
	Run.blood = 100000
	Run.sand_ticks = DB.balance.s_to_ticks(100000.0)
	var p := SidePanelJ4.new()
	p.size = Vector2(SidePanelJ4.frame_width(), 1080)
	add_child_autofree(p)
	var bonus := p.find_children("*", "ReelBonus", true, false)[0] as ReelBonus
	assert_not_null(bonus, "reżyseria bonusu w panelu")
	Rng.set_seed(3)
	var hit := {}
	for _i in 5000:
		Run.reels.survivor_pending = 0
		var r: Dictionary = GameAPI.decide({"id": "pull_lever"})["result"]
		if bool(r.get("bonus_triggered", false)):
			hit = r
			break
		p.reels().skip_play()
	Run.reels.survivor_pending = 0
	assert_false(hit.is_empty(), "bonus wyzwolony")
	assert_true(ReelBigShot._wants(hit), "wejście w bonus – pełny pokaz Wielkiego Strzału")
	assert_true(p.reels().play().big_shot, "pociągnięcie z bonusem gra pokaz")
	assert_eq(bonus.state, ReelBonus.St.PENDING, "po trafieniu: pokaz linii, potem przemiana")
	assert_false(p.reels().skippable(), "pokaz trafienia bonusu niepomijalny wajchą")
	var rp := p.reels().play()
	assert_true(rp.bonus_entry, "wejście w bonus – bez linii i podliczania")
	assert_almost_eq(rp.end_s - rp.big_s, ReelBigShot.IMPACT_AT, 0.01, "koniec pociągnięcia = uderzenie stempla")
	assert_false(bonus.banner.active(), "przed uderzeniem odcisku nie ma")
	bonus.banner.charge(-0.3)
	assert_true(bonus.banner.visible, "cień i opadający stempel")
	assert_false(bonus.banner.active())
	p.reels().skip_play()  # koniec pokazu → uderzenie stempla i przemiana
	assert_eq(bonus.state, ReelBonus.St.MORPH, "po uderzeniu – przemiana maszyny")
	assert_true(p.lever().busy, "wajcha zablokowana w przemianie")
	assert_true(bonus.banner.active(), "odcisk od razu w uderzeniu")
	assert_false(bonus.banner.ready_for_pull())
	var t := 0.0
	while t < (ReelBonusTime.MORPH_S - ReelBonusTime.ENTRY_MORPH_FROM) + 0.2:
		bonus._process(1.0 / 30.0)
		t += 1.0 / 30.0
	assert_eq(bonus.state, ReelBonus.St.WAIT)
	assert_true(bonus.banner.ready_for_pull(), "odcisk z nazwą stoi – można ciągnąć")
	assert_false(p.lever().busy, "wajcha czynna po przemianie")
	GameAPI.decide({"id": "debug_end_life"})


## 20.12.2026: nowy (nieobejrzany) schemat – białe światło w łuku zakładki MASZYNY, światło i romb przy pozycji na
## ekranie Maszyn; obejrzane (schematics_mark_seen) dopiero po najechaniu / kliknięciu albo przy wyjściu z ekranu.
func test_new_schematic_highlight_and_mark_seen() -> void:
	Save.enabled = false
	GameAPI.start_life({"seed": 3})
	var id := &""
	for n: Dictionary in (Run.snapshot().get("schematics", {}) as Dictionary).get("nodes", []):
		if str(n.get("state", "")) != "bought" and not bool(n.get("legendary", false)) and str(n.get("machine", "")) != "":
			id = StringName(str(n["id"]))
			break
	assert_ne(id, &"", "jest schemat do zdobycia")
	Run.schematics.grant(id, SchematicSystem.SOURCE_DEBUG)
	assert_true(Run.schematics.new_ids.has(id), "zdobyty schemat jest nowy")
	var p := SidePanelJ4.new()
	p.size = Vector2(SidePanelJ4.frame_width(), 1080)
	add_child_autofree(p)
	var tabs := p.tabs()
	tabs.refresh()
	var b := tabs.button(&"machines")
	assert_true(b.fresh, "zakładka MASZYNY: sygnał „jest nowe”")
	assert_false(b.active, "…i to nie jest stan aktywnej zakładki")
	b.pressed.emit()
	var ms := tabs.find_child("MachinesScreen", true, false) as MachinesScreen
	ms.refresh()
	var mid := &""
	for n: Dictionary in (Run.snapshot().get("schematics", {}) as Dictionary).get("nodes", []):
		if str(n.get("id", "")) == String(id):
			mid = StringName(str(n["machine"]))
	assert_true(ms._new.has(mid), "pozycja nowego schematu podświetlona na ekranie Maszyn")
	assert_true(Run.schematics.new_ids.has(id), "samo wejście na ekran nie oznacza obejrzenia")
	ms.mark_seen([mid])  # to samo, co najechanie / klik pozycji
	assert_false(Run.schematics.new_ids.has(id), "po najechaniu: schematics_mark_seen")
	assert_false(ms._new.has(mid), "światło gaśnie")
	tabs.close()
	tabs.refresh()
	assert_false(tabs.button(&"machines").fresh, "zakładka bez sygnału po obejrzeniu")
	GameAPI.decide({"id": "debug_end_life"})


## 24.12.2026: sygnał zakładki = ikona. SKLEP świeci od początku życia, ALEMBIK przy gotowym naczyniu; otwarcie gasi,
## po wyjściu zostaje zgaszone; nowe życie = nowy sklep.
func test_tab_signals_shop_and_alembic() -> void:
	Save.enabled = false
	GameAPI.start_life({"seed": 3})
	var p := SidePanelJ4.new()
	p.size = Vector2(SidePanelJ4.frame_width(), 1080)
	add_child_autofree(p)
	var tabs := p.tabs()
	tabs.refresh()
	assert_true(tabs.button(&"shop").fresh, "nowe piętro – sklep nieodwiedzony")
	assert_false(tabs.button(&"alembic").fresh, "puste naczynie – bez sygnału")
	var sv := Run.survivors
	sv.brew(sv.spawn(15))
	sv.cauldrons[0].left_ticks = 1
	sv.tick(1)
	tabs.refresh()
	assert_true(tabs.button(&"alembic").fresh, "gotowe naczynie")
	for id: StringName in [&"shop", &"alembic"]:
		tabs.open(id)
		assert_false(tabs.button(id).fresh, "otwarcie gasi (%s)" % id)
		tabs.close()
		assert_false(tabs.button(id).fresh, "po wyjściu zgaszone (%s)" % id)
	GameAPI.start_life({"seed": 4})
	tabs.refresh()
	assert_true(tabs.button(&"shop").fresh, "nowe życie – znów nowy sklep")
	GameAPI.decide({"id": "debug_end_life"})


## 24.12.2026: sygnał rusza ikoną (każda zakładka inaczej i nie naraz), „Ogranicz ruch” zostawia sam kolor;
## otwarta zakładka = ten sam kolor, nieruchomo.
func test_tab_signal_motion_and_active_look() -> void:
	var both := 0
	var moved := {}
	for i in 600:
		var t := i / 60.0
		var a := TabSignal.motion(&"alembic", t)
		var s := TabSignal.motion(&"shop", t)
		if a != Vector4.ZERO:
			moved[&"alembic"] = true
		if s != Vector4.ZERO:
			moved[&"shop"] = true
		if TabSignal.motion(&"machines", t).x > 0.0:
			moved[&"machines"] = true
		both += int(a != Vector4.ZERO and s != Vector4.ZERO)
	assert_eq(moved.size(), 3, "każda ikona ma ruch")
	assert_eq(both, 0, "butelka i worek nie ruszają się naraz")
	var b := PanelTabButton.new()
	add_child_autofree(b)
	b.setup(&"alembic", "UI_PANEL_TAB_ALEMBIC", Rect2(0, 0, 70, 156))
	var was := Settings.reduce_motion
	Settings.reduce_motion = true
	b.fresh = true
	b._signal.place(UiAssets.texture(&"panel_tab_alembic", PanelTabButton.ICON_SIZE), Vector2.ZERO)
	for i in 90:
		b._signal._process(1.0 / 30.0)
	assert_eq(float(b._signal._mat.get_shader_parameter(&"angle")), 0.0, "bez kołysania")
	assert_eq(float(b._signal._mat.get_shader_parameter(&"glow")), 1.0, "bez pulsu")
	Settings.reduce_motion = was
	var glows: Array[float] = []
	for i in 90:
		b._signal._process(1.0 / 30.0)
		glows.append(float(b._signal._mat.get_shader_parameter(&"glow")))
	assert_lt(float(glows.min()), TabSignal.OPEN_GLOW, "puls schodzi poniżej poświaty otwartej")
	assert_eq(float(glows.max()), 1.0, "…i wraca do pełnej")
	b.active = true
	b.queue_redraw()
	await wait_physics_frames(3)
	var still := true
	assert_true(b._signal.visible, "otwarta w kolorze sygnału")
	for i in 120:
		b._signal._process(1.0 / 30.0)
		still = still and float(b._signal._mat.get_shader_parameter(&"angle")) == 0.0 \
			and is_equal_approx(float(b._signal._mat.get_shader_parameter(&"glow")), TabSignal.OPEN_GLOW)
	assert_true(still, "otwarta wygrywa z sygnałem: bez kołysania i pulsu")


## 26.12.2026: karta Maszyny jest tylko dla stojącej sztuki; strzałki chodzą po stojących (spis – test_machines_list).
func test_machine_card_steps_over_standing() -> void:
	Save.enabled = false
	GameAPI.start_life({"seed": 3})
	Run.schematics.grant(&"exorcism_bell", &"debug")
	Run.machines.build(&"exorcism_bell", true)
	var ms := MachinesScreen.new()
	ms.size = Vector2(1920, 1080)
	add_child_autofree(ms)
	await get_tree().process_frame
	ms.refresh()
	assert_null(ms.panel(), "spis bez stałej karty")
	var a: int = Run.machines.instances[0].id
	var b: int = Run.machines.instances[1].id
	ms.press(Run.machines.instances[0].def_id, a)
	assert_not_null(ms.panel(), "karta stojącej sztuki")
	assert_eq(ms.focus_inst, a)
	ms.step(1)
	assert_eq(ms.focus_inst, b, "strzałka – następna stojąca")
	ms.step(1)
	assert_eq(ms.focus_inst, a, "…w kółko")
	ms.close_panel()
	assert_null(ms.panel(), "powrót do spisu")
	GameAPI.decide({"id": "debug_end_life"})


## 23.12.2026 (autor): kryształu nie widać na Maszynie w Piwnicy ani w spisie – tylko w panelu, gdzie się go wkłada.
func test_no_crystal_on_machines() -> void:
	assert_false(MachineView.SHOW_CRYSTALS_ON_MACHINE)
	Save.enabled = false
	GameAPI.start_life({"seed": 3})
	var m: Dictionary = (Run.snapshot()["machines"][0] as Dictionary).duplicate()
	m["crystal"] = "garnet"
	var v := MachineView.new()
	add_child_autofree(v)
	v.setup(m)
	assert_false(v._crystal.visible, "posadzka")
	var s := MachineSlot.new(1)
	s.crystal = &"garnet"
	assert_null(s._gem, "spis MASZYNY")
	s.free()
	GameAPI.decide({"id": "debug_end_life"})


## Mienienie: kamień stoi na klatce 0, `flash()` puszcza taśmę raz i wraca; „Ogranicz ruch” – stoi; bez taśmy – ikona.
func test_crystal_glint() -> void:
	var was := Settings.reduce_motion
	Settings.reduce_motion = false
	var g := UiAssets.boxed(&"icon_crystal_garnet", Vector2(96, 96))
	var a := CrystalGlint.new(g, false)
	g.add_child(a)
	assert_true(a.start(&"garnet", 96.0), "taśma dużego kadru")
	a._process(20.0)
	assert_eq(a.frame(), 0, "bez flash() stoi")
	a.flash()
	assert_eq(a.frame(), 1)
	for i in 200:
		a._process(0.05)
	assert_eq(a.frame(), 0, "jeden przebieg i spoczynek")
	Settings.reduce_motion = true
	a.flash()
	assert_eq(a.frame(), 0, "Ogranicz ruch")
	Settings.reduce_motion = was
	assert_false(a.start(&"no_such_crystal", 30.0), "brak taśmy")
	g.free()


## Zdobyty schemat v6 (Grafik 20.12.2026; autor: „wybuch biały, napis biały, schemat prosto, Maszyna rysowana na
## papirusie”): każdy zwykły schemat ma rysunek tuszem `schem_ink_<id>`, pokaz bierze go zamiast okienka,
## wybuch bez czerwieni, bez wielkiego napisu.
func test_schematic_prize_v6_ink_white_straight() -> void:
	var red := [Pal.BLOOD, Pal.ALARM, Pal.SCAB, Pal.SCAB_DARK, Pal.SCAB_DEEP, Pal.FLESH, Pal.FLESH_DARK]
	for f in DirAccess.get_files_at("res://data/schematics"):
		if not f.ends_with(".tres"):
			continue
		var d := load("res://data/schematics/" + f)
		if d == null or bool(d.get("legendary")):
			continue
		assert_true(UiAssets.has_file(StringName("schem_ink_%s" % str(d.get("id")))), "rysunek tuszem: %s" % f)
	var pz := ReelBonusPrize.new()
	pz.prepare(ReelBonusPrize.pick({"sym": "schematic", "res": "schematic", "amount": 1, "ids": ["exorcism_bell"]}))
	assert_eq(pz._ink_id, &"schem_ink_exorcism_bell", "Maszyna tuszem na pergaminie")
	for c: Color in pz._big.blast_colors.values() + pz._big.accents.values():
		assert_false(c in red, "wybuch bez czerwieni: %s" % c.to_html())
	pz.stop()
	pz.free()


## 22.12.2026 (autor): stary widok budowy usunięty – jedyne wejście do Maszyn to zębatka. Sama akcja logiki `open_build`
## nie zostawia ekranu na stosie: Piwnica zdejmuje go i pokazuje zakładkę MASZYNY.
func test_machines_only_through_gear_tab() -> void:
	Save.enabled = false
	GameAPI.start_life({"seed": 3})
	assert_false(ResourceLoader.exists("res://scenes/screens/build/build_screen.tscn"), "bez sceny Warsztatu")
	var cellar := (load(CELLAR) as PackedScene).instantiate() as Control
	add_child_autofree(cellar)
	await get_tree().process_frame
	var tabs := cellar.find_children("*", "PanelTabs", true, false)[0] as PanelTabs
	assert_eq(tabs.open_tab, &"", "na starcie żadna zakładka")
	tabs.button(&"machines").pressed.emit()
	assert_eq(tabs.open_tab, &"machines", "zębatka otwiera MASZYNY")
	assert_eq(Run.screen(), &"", "zakładka nie zajmuje stosu ekranów")
	tabs.refresh()
	assert_false(tabs.button(&"machines").marked, "bez białego rombu przy zębatce")
	tabs.close()
	assert_true(bool(GameAPI.decide({"id": "open_build"})["ok"]))
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(Run.screen(), &"", "ekran `build` zdjęty ze stosu")
	assert_eq(tabs.open_tab, &"machines", "open_build = zakładka MASZYNY")
	tabs.close()
	GameAPI.decide({"id": "debug_end_life"})
