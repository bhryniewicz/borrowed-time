# Piwnica v4 (przegląd 13.11 – Z06, Z07-UI, Z09-UI, Z10, Z14, Z22): komponenty UI bez pełnej gry.
# - PerkStrip (17.12 – zamiast wachlarza Ręki): płytki przy dole, najechanie unosi (bez – przy „Ogranicz ruch”), dip,
# - J4WaveBadge: sam czas (bez `NEXT WAVE`), `−N` tylko przy `chute.lost` > 0,
# - Damned: wycena tylko Krew/Dusze (bez plakietki Ciężaru i grzechu),
# - BACKROOM: wnęka z latarnią w prawym panelu (v5, pakiet 2 27.11) woła open_backroom,
# - ResourceRowJ4 v5: 3 kolumny (Krew, Dusze, Gniazda), podpowiedź zaczyna się od nazwy, pasek Lat w gzymsie,
# - SidePanelJ4 v6 (automat, 14.12): szerokość ramy z v6/side-panel-slots.json (`_width`), rama `side_panel_v6_*`,
#   bębny i wajcha w slotach; węzły wnęk kategorii zostają (samouczek) w swoich slotach.
extends GutTest

const DAMNED := preload("res://scenes/ui/components/damned.tscn")
const CELLAR := "res://scenes/cellar/cellar.tscn"


## Kopia flag samouczka sprzed pliku – test_bonus_trigger_starts_banner woła mark_all_seen().
var _tutorial_flags: Dictionary = {}
var _tutorial_skip: bool = false


func before_all() -> void:
	Settings.set(&"persist", false)
	_tutorial_flags = Meta.tutorial_flags.duplicate(true)
	_tutorial_skip = Settings.tutorial_skip


## Stan globalny (Settings, Meta) nie przecieka do kolejnych plików testów: tutorial_skip=true wyłączał kwestie
## samouczka w test_character_flow / test_pact_choice uruchamianych po tym pliku.
func after_each() -> void:
	Settings.set_value(&"reduce_motion", false)
	Settings.set_value(&"tutorial_skip", _tutorial_skip)
	DB.reset_overrides()


func after_all() -> void:
	Meta.tutorial_flags = _tutorial_flags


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
	strip.dip(true)
	assert_eq(strip.hovered(), -1, "zjazd paska gasi najechanie")
	assert_gt(strip.tiles()[0].position.y, y)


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
	strip.dip(true)
	assert_eq(strip.tiles()[0].position, t0.position, "boczna kolumna nie zjeżdża pod dymkiem")
	var i1 := lv.find(1)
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


func test_wave_badge_time_only_and_lost() -> void:
	var w := J4WaveBadge.new()
	add_child_autofree(w)
	w.sync({"chute": {"wave_left_s": 6.0, "lost": 0}}, 0.0)
	var labels := w.find_children("*", "Label", true, false)
	assert_eq((labels[0] as Label).text, "0:06", "sam czas, bez NEXT WAVE")
	assert_false((labels[1] as Label).visible, "lost 0 → licznik ukryty")
	w.sync({"chute": {"wave_left_s": 6.0, "lost": 2}}, 0.0)
	assert_true((labels[1] as Label).visible)
	assert_eq((labels[1] as Label).text, "−2")


func test_damned_shows_only_blood_and_souls() -> void:
	var d := DAMNED.instantiate() as Damned
	d.set_victim({"id": 1, "weight": "light", "blood": 15, "souls": 5})
	add_child_autofree(d)
	var texts: Array[String] = []
	for l: Node in d.find_children("*", "Label", true, false):
		texts.append((l as Label).text)
	assert_eq(texts, ["15", "5"], "tylko dwie liczby nad ofiarą (Z09)")


func test_damned_blood_only_hides_soul_and_no_tooltip() -> void:
	var d := DAMNED.instantiate() as Damned
	d.set_victim({"id": 2, "weight": "hardened", "blood": 20, "souls": 0, "only": "blood", "marked": true,
		"marked_years": {"kill": 4, "spare": 6}})
	add_child_autofree(d)
	var texts: Array[String] = []
	for l: Node in d.find_children("*", "Label", true, false):
		texts.append((l as Label).text)
	assert_eq(texts, ["20"], "tylko Krew – bez ikony Duszy (15.11)")
	assert_eq(d.find_children("*", "UiAnim", true, false).size(), 0, "bez klepsydry Naznaczonego (19.11)")
	var tips: Array[String] = []
	for c: Node in d.find_children("*", "Control", true, false):
		if (c as Control).tooltip_text != "":
			tips.append((c as Control).tooltip_text)
	assert_eq(tips, [] as Array[String], "bez tooltipów na ofierze (15.11)")


func test_backroom_niche_in_panel_opens_backroom() -> void:
	Save.enabled = false
	GameAPI.start_life({"seed": 3})
	var p := SidePanelJ4.new()
	p.size = Vector2(SidePanelJ4.frame_width(), 1080)
	add_child_autofree(p)
	var b := p.find_child("Card_backroom", true, false) as CategoryCard
	assert_not_null(b, "v5: wnęka BACKROOM (latarnia) w panelu")
	assert_eq(Rect2(b.global_position - p.global_position, b.size), SidePanelSlots.rect("backroom"), "w slocie")
	for h: String in ["backroom_button", "tab_rooms", "keys"]:
		assert_true(b.is_in_group(StringName("hint_" + h)), "cel samouczka %s na wnęce" % h)
	watch_signals(EventBus)
	b.pressed.emit(&"backroom")
	var ev: Variant = get_signal_parameters(EventBus, "action")
	assert_eq(str((ev[0] as Dictionary).get("id", "")) if ev is Array else "", "open_backroom", "klik = open_backroom")
	p.refresh_status()
	var a := {}
	for x: Dictionary in GameAPI.available_actions():
		if str(x.get("id", "")) == "open_backroom":
			a = x
	assert_eq(b.clickable, a.is_empty() or bool(a.get("enabled", false)), "stan wnęki z available_actions")
	GameAPI.decide({"id": "debug_end_life"})


func test_currencies_three_columns_tooltip_starts_with_name() -> void:
	var r := ResourceRowJ4.new()
	add_child_autofree(r)
	var keys := {"cur_blood": "HUD_BLOOD", "cur_souls": "HUD_SOULS", "cur_slots": "HUD_SLOTS_NAME"}
	var boxes := r.find_children("Cur_*", "Control", false, false)
	assert_eq(boxes.size(), 3, "v5: Krew · Dusze · Gniazda")
	var i := 0
	for slot: String in keys:
		var box := boxes[i] as Control
		# 18.12: kolumna = slot liczby poszerzony w górę o ikonę (ikony rysuje gra, nie rama)
		var sr := SidePanelSlots.rect(slot)
		assert_eq(Rect2(box.position + r.position, box.size).end, sr.end, "%s – dół i boki w slocie" % slot)
		assert_eq(box.position.x + r.position.x, sr.position.x, "%s w slocie (x)" % slot)
		assert_true(box.tooltip_text.begins_with(tr(keys[slot])), "podpowiedź zaczyna się od nazwy")
		i += 1
	var strip := r.find_child("YearsStrip", true, false) as Control
	assert_not_null(strip, "pasek Lat – węzeł zostaje (kotwica +2 YEARS)")
	assert_eq(strip.is_visible_in_tree(), ResourceRowJ4.SHOW_YEARS_STRIP, "18.12: pasek Lat zdjęty z widoku")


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
	for id: StringName in [&"build", &"helpers", &"demon", &"envelopes", &"perk_tree"]:
		var c := p.find_child("Card_%s" % String(id), true, false) as CategoryCard
		assert_not_null(c, "wnęka %s" % id)
		assert_eq(Rect2(c.global_position - p.global_position, c.size), SidePanelSlots.rect(String(id)),
			"wnęka %s w slocie" % id)
		assert_eq(c.find_children("*", "Label", true, false).size(), 0, "v5: pod kategoriami bez napisów")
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


func test_category_card_states() -> void:
	var c := CategoryCard.new()
	add_child_autofree(c)
	c.setup(&"helpers", "TAB_HELPERS", &"side_icon_hood", "helpers")
	var art := c.get_node(^"Art") as TextureRect
	assert_eq(Rect2(c.position, c.size), SidePanelSlots.rect("helpers"))
	assert_eq(art.size, Vector2(art.texture.get_size()), "ikona w natywnym rozmiarze, bez skalowania")
	assert_eq(art.position, (art.position).floor(), "całe piksele")
	assert_eq(art.texture_filter, UiAssets.texture_filter(&"side_icon_hood"), "30.11: filtr z manifestu (HD)")
	c.set_status("NEW · RACK", true)
	assert_eq(c.find_children("*", "Label", true, false).size(), 0, "v5: bez nazwy i linii stanu")
	var tip := c._get_tooltip(Vector2.ZERO)
	assert_string_contains(tip, tr("TAB_HELPERS"), "nazwa tylko w podpowiedzi")
	assert_string_contains(tip, "NEW · RACK", "stan w podpowiedzi")
	c.clickable = false
	assert_eq(art.modulate, CategoryCard.LOCKED_MOD, "zablokowana – ikona przygaszona")
	c.clickable = true
	c.marked = true
	assert_eq(art.texture, UiAssets.texture(&"side_icon_hood_alert"), "wymaga uwagi – czerwona ikona")
	c.marked = false
	assert_eq(art.texture, UiAssets.texture(&"side_icon_hood"))


func test_years_strip_ticks_from_state() -> void:
	var st := YearsStripJ4.new()
	st.size = Vector2(300, YearsStripJ4.H)
	add_child_autofree(st)
	var stages: Array = []
	for i in 6:  # feedback 14.11: kreski z `stages[]` stanu – liczba i położenie nie z kodu
		stages.append({"stage": i + 1, "pct": 0.1 * (i + 1), "years": 10 * (i + 1), "count": 1, "done": i < 2})
	st.set_view({"years": 25.0, "threshold": 100, "stages": stages})
	var bones := 0
	var scabs := 0
	for c: Node in st.get_children():
		var r := c as ColorRect
		if r.size.y == YearsStripJ4.H - 2:
			bones += int(r.color == Pal.BONE)
			scabs += int(r.color == Pal.SCAB)
	assert_eq([bones, scabs], [4, 2], "6 kresek: 2 zaliczone (`scab`), 4 przed graczem (`bone`)")
	assert_true(st.visible)
	st.set_view({"years": 0.0, "threshold": 0})
	assert_false(st.visible, "bez Progu – pasek ukryty")


# --- fala 3: Z08-UI, Z11-UI, Z12 -----------------------------------------------------------------------------------

func test_machine_bar_is_low_and_board_has_no_hint() -> void:
	assert_eq(MachineView.BAR, Vector2(64, 3), "D239: pasek pracy 3 px")
	var line := MachineView.odds_line({"family": "trial", "p_survive": 0.5, "blood": 10}, {})
	add_child_autofree(line)
	assert_gt(line.get_child_count(), 0, "szanse i łup – do panelu szczegółów")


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


func test_demon_typing_speed_from_balance() -> void:
	var cps := float(DB.balance.get_value("ui.demon_type_cps", 0.0))
	assert_gt(cps, 0.0)
	assert_almost_eq(J4DemonBar._char_s(), 1.0 / cps, 0.0001, "Z11: tempo z ui.demon_type_cps")


func test_chute_tip_has_no_buy_button() -> void:
	var t := ChuteTip.new()
	add_child_autofree(t)
	assert_eq(t.find_children("*", "Button", true, false).size(), 0, "Z08: zakup tylko w Ladzie")


# --- fala 4: Z24 Danina -------------------------------------------------------------------------------------------

func _bar() -> J4DemonBar:
	var b := (load("res://scenes/ui/hud/j4f/demon_bar_j4.tscn") as PackedScene).instantiate() as J4DemonBar
	b.v4 = true
	add_child_autofree(b)
	return b


## 21.12.2026 (decyzja autora): demon nie mówi poza samouczkiem – dymek i ikona tylko przy kwestii `tutorial`.
func test_demon_bar_shows_only_tutorial_lines() -> void:
	var b := _bar()
	var bubble := b.find_child("TributeSlot", true, false).get_parent().get_parent() as Control
	for kind: String in ["comment", "event", "dialog", "offer", "tribute"]:
		EventBus.demon_speech.emit({"kind": kind, "key": "DEMON_LAST_MINUTE", "args": {}})
		assert_false(bubble.visible, "%s – demon milczy, dymek ukryty" % kind)
	assert_false(b.speaking(), "pole na dole wolne")
	var vis := 0
	for c: Node in b.get_children():
		if c is Control and (c as Control).visible:
			vis += 1
	assert_eq(vis, 0, "bez kwestii samouczka – ani ikony, ani dymka, ani ogona")
	EventBus.demon_speech.emit({"kind": "tutorial", "key": "TUT_FIRST_DEATH", "args": {}})
	assert_true(bubble.visible, "kwestia samouczka – dymek jak dotąd")
	b.sync({"speech": {"kind": "tutorial", "key": "TUT_FIRST_DEATH"}, "tribute": {"state": "idle"}}, 0.0)
	assert_true(bubble.visible, "snapshot z kwestią samouczka – dymek stoi")
	EventBus.demon_speech.emit({"kind": "event", "key": "DEMON_LAST_MINUTE", "args": {}})
	assert_false(bubble.visible, "kwestia spoza samouczka wypiera samouczek – dymek znika, nic nie mówi")
	EventBus.demon_speech.emit({"kind": "tutorial", "key": "TUT_FIRST_DEATH", "args": {}})
	b.sync({"speech": {"kind": "comment", "key": "DEMON_RUN_EVEN_1"}, "tribute": {"state": "idle"}}, 0.0)
	assert_false(bubble.visible, "snapshot z komentarzem – dymek ukryty")


func test_tribute_buttons_only_when_demanded() -> void:
	var b := _bar()
	var slot := b.find_child("TributeSlot", true, false) as Control
	b.sync({"tribute": {"state": "idle"}}, 0.0)
	assert_false(slot.visible, "idle – bez przycisków")
	b.sync({"tribute": {"state": "announced", "next_s": 7.0}}, 0.0)
	assert_false(slot.visible, "zapowiedź – bez przycisków")
	assert_false(b.find_child("TributeSlot", true, false).get_parent().get_parent().is_visible_in_tree(),
		"D246: zapowiedź bez kwestii nie trzyma dymka (licznik Daniny stoi na polu)")
	b.sync({"tribute": {"state": "demanded", "blood": 60, "souls": 35, "can_blood": true, "can_souls": false,
		"left_s": 10.0, "total_s": 15.0, "deadline_s": 10.0}}, 0.0)
	assert_true(slot.visible, "żądanie – PAY · N ×2")
	var pb := slot.find_child("Pay_blood", true, false) as Button
	var ps := slot.find_child("Pay_souls", true, false) as Button
	assert_false(pb.disabled)
	assert_true(ps.disabled, "brak Dusz – przycisk wyłączony")
	assert_string_contains(pb.text, "60")
	b.sync({"tribute": {"state": "idle"}}, 0.0)
	assert_false(slot.visible, "koniec okna – przyciski znikają")


## D246: licznik Daniny stale na polu – czas do żądania, pasek cyklu, zapowiedź i żądanie innym napisem.
func test_tribute_badge_always_counts_down() -> void:
	var host := Control.new()
	host.size = Vector2(1507, 1080)  # pole gry do ramy panelu (19.11)
	add_child_autofree(host)
	var t := J4TributeBadge.new()
	host.add_child(t)
	var base := {"enabled": true, "next_in_s": 72.0, "cycle_s": 90.0, "progress": 0.2, "announce_s": 30.0,
		"announced": false, "demanded": false, "left_s": 72.0, "total_s": 90.0}
	t.sync({"tribute": base}, 0.0)
	assert_true(t.visible, "licznik widoczny także poza zapowiedzią")
	var labels := t.find_children("*", "Label", true, false)
	var texts := labels.map(func(l: Label) -> String: return l.text)
	assert_has(texts, "1:12", "czas do Daniny m:ss")
	assert_has(texts, tr("UI_TRIBUTE_BADGE"))
	var ann := base.duplicate()
	ann.merge({"announced": true, "next_in_s": 20.0}, true)
	t.sync({"tribute": ann}, 0.0)
	texts = labels.map(func(l: Label) -> String: return l.text)
	assert_has(texts, tr("UI_TRIBUTE_BADGE_SOON"), "zapowiedź – inny napis (nie tylko kolor)")
	var dem := base.duplicate()
	dem.merge({"demanded": true, "next_in_s": 0.0, "deadline_s": 9.0, "left_s": 9.0, "total_s": 15.0}, true)
	t.sync({"tribute": dem}, 0.0)
	texts = labels.map(func(l: Label) -> String: return l.text)
	assert_has(texts, "0:09", "żądanie – czas do końca okna")
	t.sync({"tribute": {"enabled": false}}, 0.0)
	assert_false(t.visible, "Danina wyłączona – bez licznika")


## Danina jest wyłączona w danych (`tribute.enabled: false`, decyzja autora) – test włącza ją nadpisaniem w pamięci,
## żeby sprawdzić samo podpięcie przycisku PAY pod `pay_tribute`.
func test_tribute_click_calls_pay_tribute() -> void:
	Save.enabled = false
	GameAPI.start_life({"seed": 3, "overrides": {"tribute.enabled": true}})
	Run.earn(&"blood", 500, &"test")
	var every := float((Run.snapshot().get("tribute", {}) as Dictionary).get("interval_s", 90.0))
	GameAPI.advance(DB.balance.s_to_ticks(every + 1.0))
	var snap := Run.snapshot()
	assert_eq(str((snap.get("tribute", {}) as Dictionary).get("state", "")), "demanded")
	var b := _bar()
	b.sync(snap, 0.0)
	watch_signals(EventBus)
	(b.find_child("Pay_blood", true, false) as Button).pressed.emit()
	assert_signal_emitted(EventBus, "tribute_paid", "klik PAY woła pay_tribute")


# --- recenzja 13.11: Tab przy fokusie na przycisku ----------------------------------------------------------------

func test_tab_toggles_backroom_even_with_focused_button() -> void:
	Save.enabled = false
	GameAPI.start_life({"seed": 3})
	var cellar := (load(CELLAR) as PackedScene).instantiate() as Control
	add_child_autofree(cellar)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_ALL
	add_child_autofree(b)
	await get_tree().process_frame
	b.grab_focus()
	assert_true(b.has_focus())
	var ev := InputEventKey.new()
	ev.keycode = KEY_TAB
	ev.physical_keycode = KEY_TAB
	ev.pressed = true
	get_viewport().push_input(ev)
	assert_eq(Run.screen(), &"backroom", "Tab otwiera Zaplecze mimo fokusu na przycisku")
	var up := ev.duplicate() as InputEventKey
	up.pressed = false
	get_viewport().push_input(up)
	get_viewport().push_input(ev.duplicate())
	assert_eq(Run.screen(), &"", "drugi Tab wraca do Piwnicy")
	GameAPI.decide({"id": "debug_end_life"})


## 17.12.2026: trzy zakładki w łukach pod licznikami – MACHINES = MachinesScreen (bez sklepu), ALEMBIC (trzeci łuk,
## slot ramy `tab_soon`; BACK zamyka).
func test_panel_tabs_three_buttons_in_arches() -> void:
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
		assert_true(Rect2(b.position, b.size).encloses(arch), "przycisk obejmuje łuk %s" % id)
		assert_true(b.position.x >= 0.0 and b.position.x + b.size.x <= p.panel_w, "w ramie panelu")
	tabs.refresh()
	assert_false(tabs.button(&"machines").disabled, "w życiu zakładka MASZYNY dostępna")
	tabs.button(&"machines").pressed.emit()
	assert_eq(tabs.open_tab, &"machines", "MACHINES otwiera ekran zakładki (MachinesScreen, nie open_build)")
	var ms := tabs.find_child("MachinesScreen", true, false) as MachinesScreen
	assert_not_null(ms, "MachinesScreen w warstwie zakładek")
	ms.refresh()
	assert_eq(ms.find_children("Hit_*", "", true, false).size(), DB.machines_by_family(&"verdict").size()
		+ DB.machines_by_family(&"trial").size() + DB.machines_by_family(&"penance").size(), "wszystkie Maszyny na półkach")
	# 21.12.2026 (autor): schematów się nie kupuje – Maszyna bez schematu zablokowana, bez odesłania do sklepu
	var locked := &""
	for f: StringName in MachinesScreen.FAMS:
		for d: MachineDef in DB.machines_by_family(f):
			if locked == &"" and not ms._acts.has(d.id):
				locked = d.id
	assert_ne(locked, &"", "jest Maszyna bez schematu")
	ms.press(locked)
	assert_eq(ms.focus, locked, "klik eksponatu = wybór na karcie")
	assert_false(ms.can_build(locked), "bez schematu – nie da się zbudować")
	assert_null(ms.find_child("Build", true, false), "bez przycisku BUILD")
	var lb := ms.find_child("Locked", true, false) as BaseButton
	assert_not_null(lb, "zablokowany przycisk na karcie")
	assert_true(lb.disabled, "przycisk nieaktywny")
	var hint := ms.find_child("FromBonus", true, false) as Label
	assert_not_null(hint, "informacja, skąd schemat")
	assert_eq(hint.text, tr("UI_MACHINES_SCHEM_FROM_BONUS"), "schemat tylko z bonusu na automacie")
	assert_null(ms.find_child("GetSchematic", true, false), "bez ZDOBĄDŹ SCHEMAT")
	assert_eq(tabs.open_tab, &"machines", "żadnego przejścia do sklepu")
	tabs.close()
	assert_not_null(tabs.button(&"alembic"), "trzecia zakładka = ALEMBIK")
	tabs.open(&"alembic")
	assert_eq(tabs.open_tab, &"alembic", "ALEMBIC otwiera ekran zakładki")
	var al := tabs.find_child("AlembicTabScreen", true, false) as AlembicTabScreen
	assert_not_null(al, "AlembicTabScreen w warstwie zakładek")
	al.refresh()
	assert_eq(al.find_children("Chamber_*", "", true, false).size(), AlembicTabScreen.CHAMBERS, "3 komory")
	var back := tabs.find_child("Back", true, false) as Button
	assert_not_null(back, "BACK na ekranie zakładki")
	back.pressed.emit()
	assert_eq(tabs.open_tab, &"", "BACK zamyka zakładkę")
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


func test_class_power_crest_pips_click_and_power_fx() -> void:
	Save.enabled = false
	GameAPI.start_life({"seed": 3, "character": "gambler", "overrides": {"reels.class_power.gambler.max": 1}})
	var p := SidePanelJ4.new()
	p.size = Vector2(SidePanelJ4.frame_width(), 1080)
	add_child_autofree(p)
	var c := p.crest()
	assert_false(PanelCrest.SHOW_EMBLEMS, "emblematy klas wyłączone – czaszka ramy")
	c._sync_run()
	var cp: Dictionary = (Run.snapshot()["reels"] as Dictionary)["class_power"]
	assert_eq(c.segments, int(cp["max"]), "kropek = max ze snapshotu")
	assert_eq(c.pip_centers().size(), int(cp["max"]))
	assert_eq(c.mouse_default_cursor_shape, Control.CURSOR_POINTING_HAND, "czaszka klikalna z postacią")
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
	assert_true(ready, "czaszka naładowana spinami")
	watch_signals(EventBus)
	c._sync_run()
	c.press()
	assert_signal_emitted(EventBus, "reels_class_power_used", "klik w gotową czaszkę = reels_class_power")
	GameAPI.decide({"id": "debug_end_life"})


## 18.12.2026 (prośba autora): zakup Maszyny w zakładce MASZYNY zamyka zakładkę, na ekranie głównym startuje promień
## przywołania (MachineSummonFx – materiał na grafice Maszyny); Maszyna startowa (darmowa) bez efektu.
func test_machine_buy_closes_tab_and_starts_summon_fx() -> void:
	Save.enabled = false
	Settings.set_value(&"tutorial_skip", true)
	GameAPI.start_life({"seed": 3})
	Run.earn(&"blood", 2000, &"test")
	Run.earn(&"souls", 2000, &"test")
	Run.scrap = 60
	Run.schematics.grant(&"iron_maiden", &"debug")
	var cellar := (load(CELLAR) as PackedScene).instantiate() as Control
	add_child_autofree(cellar)
	await get_tree().process_frame
	await get_tree().process_frame
	var host := cellar.find_child("SummonFx", true, false)
	assert_not_null(host, "warstwa przywołań w świecie Piwnicy")
	assert_null(host.call(&"fx_for", Run.machines.instances[0].id), "Maszyna startowa – bez promienia")
	var tabs := cellar.find_children("*", "PanelTabs", true, false)[0] as PanelTabs
	tabs.open(&"machines", {"machine": "iron_maiden"})
	assert_eq(tabs.open_tab, &"machines")
	var ms := tabs.find_child("MachinesScreen", true, false) as MachinesScreen
	ms.refresh()
	# 21.12.2026: stary układ – klik eksponatu (Hit_<id>) wybiera, BUILD na karcie-pergaminie buduje
	assert_not_null(ms.find_child("Hit_iron_maiden", true, false), "pole kliku Maszyny")
	assert_true(ms.can_build(&"iron_maiden"), "Maszyna do kupienia")
	ms.press(&"iron_maiden")
	assert_eq(ms.focus, &"iron_maiden", "wybrana na karcie")
	var build := ms.find_child("Build", true, false) as BaseButton
	assert_not_null(build, "przycisk BUILD na karcie")
	assert_false(build.disabled, "BUILD aktywny")
	var n := Run.machines.instances.size()
	build.pressed.emit()
	assert_eq(Run.machines.instances.size(), n + 1, "Maszyna zbudowana (GameAPI.decide)")
	assert_eq(tabs.open_tab, &"", "po zakupie zakładka się zamyka – ekran główny")
	var mid: int = Run.machines.instances[-1].id
	await get_tree().process_frame
	await get_tree().process_frame
	var fx := host.call(&"fx_for", mid) as MachineSummonFx
	assert_not_null(fx, "promień przywołania dla kupionej Maszyny")
	var v := (cellar.find_child("Floor", true, false) as FloorView).view(mid)
	assert_true(v.art_node().material is ShaderMaterial, "grafika Maszyny w materiale rozpuszczania")
	assert_true(v.summoning, "bez dymka PULL! w trakcie")
	fx.finish_fast()  # ofiara położona w trakcie → od razu wygaszenie
	assert_true(fx.elapsed() >= MachineSummonFx.THREAD_S)
	fx._process(MachineSummonFx.END_S)
	assert_null(v.art_node().material, "po efekcie grafika bez materiału")
	assert_false(v.summoning)
	# Ogranicz ruch: sam zanik Maszyny – bez kolumny, znaku, iskier
	Settings.set_value(&"reduce_motion", true)
	var rm := MachineSummonFx.new()
	host.add_child(rm)
	rm.start(v, &"verdict", 0.0)
	assert_true(rm.reduced)
	assert_eq(rm.get_child_count(), 0, "bez promienia, błysku i iskier")
	rm.queue_free()
	GameAPI.decide({"id": "debug_end_life"})


## 18.12.2026 (autor: „usuńmy animację wielkiego strzału”): wielka wygrana (tier 3) bez pełnego ekranu i bez mocnego
## wariantu pola – linie po kolei, każda z okrzykiem poziomu 3; blokada wajchy krótsza niż z pokazem.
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
	var plan := ReelShout.plan_for(p)
	assert_eq(plan.size(), 2, "okrzyk na każdą linię")
	assert_eq(int(plan[0]["lvl"]), 3, "wielka wygrana – okrzyk poziomu 3")
	p["bonus_triggered"] = true
	assert_eq(ReelShout.plan_for(p).size(), 0, "wejście w bonus – bez zmian (bez okrzyków poziomu spinu)")
	# autor 18.12.2026: „jest wygrany bonus” – spin wyzwalający bonus dostaje pełny dawny pokaz (także przy 2 liniach)
	assert_true(ReelBigShot._wants(p), "pokaz Wielkiego Strzału startuje tylko przy bonus_triggered")
	var rb := ReelPlay.from_payload(p)
	assert_true(rb.big_shot, "wejście w bonus – pokaz Wielkiego Strzału")
	assert_false(ReelWinFx.owns(rb), "bez pokazów linii v2 (okrzyk na nadprożu, kwota w polu) – kwota na tabliczce")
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


## 18.12.2026 (autor: „można dalej kręcić wajchą, bo to gra o czasie”): w trakcie pokazu zwykłej wygranej wajcha jest
## czynna – pociągnięcie kończy pokaz (liczniki od razu zgodne ze stanem gry, bez wstrzymanych nagród) i startuje spin.
func test_lever_pull_skips_win_show() -> void:
	Save.enabled = false
	var rm := Settings.reduce_motion
	Settings.reduce_motion = false
	GameAPI.start_life({"seed": 42})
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


## 18.12.2026 (autor: „nie mamy aktywnego taba”): przycisk otwartej zakładki AKTYWNY (żar w łuku, ikona `_lit`),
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
		assert_false((b.get_node("Glow") as CanvasItem).visible, "światło tylko w aktywnej (%s)" % t[0])
	tabs.button(&"shop").pressed.emit()
	assert_eq(tabs.open_tab, &"shop")
	assert_true(tabs.button(&"shop").active, "otwarta zakładka – stan aktywny")
	assert_true((tabs.button(&"shop").get_node("Glow") as CanvasItem).visible, "aktywna – światło w łuku")
	assert_false(tabs.button(&"shop").dimmed)
	assert_eq(tabs.button(&"shop").icon_id(false), &"panel_tab_shop_lit", "aktywna – ikona `_lit` na stałe")
	for id: StringName in [&"machines", &"alembic"]:
		assert_false(tabs.button(id).active, "%s nieaktywna" % id)
		assert_true(tabs.button(id).dimmed, "%s przygaszona, gdy inna zakładka otwarta" % id)
	tabs.button(&"machines").pressed.emit()  # przełączenie
	assert_eq(tabs.open_tab, &"machines")
	assert_true(tabs.button(&"machines").active)
	assert_false(tabs.button(&"shop").active, "poprzednia zakładka traci stan aktywny")
	assert_true(tabs.button(&"shop").dimmed)
	tabs.button(&"machines").pressed.emit()  # klik w aktywną – zamyka
	assert_eq(tabs.open_tab, &"", "klik w aktywną zakładkę ją zamyka")
	for t: Array in PanelTabs.TABS:
		assert_false(tabs.button(t[0]).active)
		assert_false(tabs.button(t[0]).dimmed)
	Settings.set_value(&"reduce_motion", true)
	tabs.open(&"alembic")
	assert_false(tabs.button(&"alembic").is_processing(), "Ogranicz ruch – stan aktywny bez ruchu")
	tabs.close()
	tabs.button(&"shop").disabled = true
	assert_eq(tabs.button(&"shop").icon_id(true), &"panel_tab_shop_off", "zablokowany – `_off`")
	GameAPI.decide({"id": "debug_end_life"})


## 18.12.2026 (autor: „na ostatecznej próbie była mega fajna animacja”): trafienie bonusu zawsze kończy się
## komunikatem „Karta Wyroku” (ReelBonusBanner) – także przy wyłączonym WIELKIM STRZALE; wajcha zablokowana do
## BANNER_READY_S komunikatu.
func test_bonus_trigger_starts_banner() -> void:
	Save.enabled = false
	Settings.set_value(&"tutorial_skip", true)
	TutorialSystem.mark_all_seen()
	GameAPI.start_life({"seed": 3})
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
	assert_true(rp.bonus_entry, "wejście w bonus – tylko wybuch 1 i 2, bez linii i podliczania")
	assert_almost_eq(rp.end_s - rp.big_s, ReelBigShot.IMPACT_AT, 0.01, "koniec pociągnięcia = wybuch 2")
	p.reels().skip_play()  # koniec pokazu (wybuch 2) → przemiana i Karta Wyroku z wybuchu
	assert_eq(bonus.state, ReelBonus.St.MORPH, "po wybuchu 2 – przemiana maszyny")
	assert_true(p.lever().busy, "wajcha zablokowana w przemianie")
	assert_true(bonus.banner.active(), "Karta Wyroku wyłania się z wybuchu 2 (bez czekania w przemianie)")
	assert_false(bonus.banner.ready_for_pull())
	var t := 0.0
	while t < (ReelBonusTime.MORPH_S - ReelBonusTime.ENTRY_MORPH_FROM) + 0.2:
		bonus._process(1.0 / 30.0)
		t += 1.0 / 30.0
	assert_eq(bonus.state, ReelBonus.St.WAIT)
	assert_true(bonus.banner.ready_for_pull(), "komunikat gotowy – można ciągnąć")
	assert_false(p.lever().busy, "wajcha czynna po wejściu tabliczki")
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


## Zdobyty schemat v6 (Grafik 20.12.2026; autor: „wybuch biały, napis biały, schemat prosto, Maszyna rysowana na
## papirusie”): każdy zwykły schemat ma rysunek tuszem `schem_ink_<id>`, pokaz bierze go zamiast okienka,
## tytuł w stylu `white`, zwój bez przechyłu, wybuch i akcenty napisu bez czerwieni.
func test_schematic_prize_v6_ink_white_straight() -> void:
	var red := [Pal.BLOOD, Pal.ALARM, Pal.SCAB, Pal.SCAB_DARK, Pal.SCAB_DEEP, Pal.FLESH, Pal.FLESH_DARK]
	for f in DirAccess.get_files_at("res://data/schematics"):
		if not f.ends_with(".tres"):
			continue
		var d := load("res://data/schematics/" + f)
		if d == null or bool(d.get("legendary")):
			continue
		assert_true(UiAssets.has_file(StringName("schem_ink_%s" % str(d.get("id")))), "rysunek tuszem: %s" % f)
	assert_eq(ReelBonusPrize.TILT_DEG, 0.0, "zwój prosto")
	assert_eq(ReelBonusPrize.TILT_SKEW, 0.0, "bez ścięcia")
	var pz := ReelBonusPrize.new()
	var pr := ReelBonusPrize.pick({"prizes": [{"sym": "schematic", "res": "schematic", "amount": 0, "mult": 1.0,
		"ids": ["iron_maiden"]}], "total": {"schematics": ["iron_maiden"]}})
	pz.prepare(pr, {})
	assert_true(pz._big_on, "duże wydarzenie")
	assert_eq(pz._ink_id, &"schem_ink_iron_maiden", "Maszyna tuszem na pergaminie")
	assert_eq(pz._big.title_style, "white", "napis biały")
	for c: Color in pz._big.blast_colors.values() + pz._big.accents.values():
		assert_false(c in red, "wybuch i napis bez czerwieni: %s" % c.to_html())
	pz.stop()
	pz.free()


## 21.12.2026 (autor): Stół kreślarski wyrzucony – Warsztat (BuildScreen) przy Maszynie bez schematu pokazuje, że
## schemat wypada tylko z bonusu automatu; bez odnośnika do Stołu i bez ceny schematu.
func test_build_screen_locked_machine_no_drafting() -> void:
	Save.enabled = false
	GameAPI.start_life({"seed": 3})
	var bs := (load("res://scenes/screens/build/build_screen.tscn") as PackedScene).instantiate() as BuildScreen
	add_child_autofree(bs)
	var locked := &""
	for f: StringName in [&"verdict", &"trial", &"penance"]:
		for d: MachineDef in DB.machines_by_family(f):
			if locked == &"" and not bs._acts.has(d.id):
				locked = d.id
	assert_ne(locked, &"", "jest Maszyna bez schematu")
	bs.focus = locked
	bs.refresh()
	var hint := bs.find_child("FromBonus", true, false) as Label
	assert_not_null(hint, "informacja, skąd schemat")
	assert_eq(hint.text, tr("UI_MACHINES_SCHEM_FROM_BONUS"))
	var locked_btn: PlaqueButton = null
	for n: Node in bs.find_children("*", "Button", true, false):
		if n is PlaqueButton and (n as PlaqueButton).text == tr("UI_NO_SCHEMATIC_SHORT"):
			locked_btn = n
	assert_not_null(locked_btn, "zablokowany przycisk LOCKED zamiast ZDOBĄDŹ SCHEMAT")
	assert_true(locked_btn.disabled, "przycisk nieaktywny – nic nie przenosi do Stołu")
	assert_eq(locked_btn.tooltip_text, tr("UI_MACHINES_SCHEM_FROM_BONUS"))
	GameAPI.decide({"id": "debug_end_life"})
