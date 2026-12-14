# Piwnica v4 (przegląd 13.11 – Z06, Z07-UI, Z09-UI, Z10, Z14, Z22): komponenty UI bez pełnej gry.
# - J4HandFan: zawsze 3 rewersy, `shake()` rusza rewersami całymi pikselami, przy „Ogranicz ruch” stoi,
# - J4WaveBadge: sam czas (bez `NEXT WAVE`), `−N` tylko przy `chute.lost` > 0,
# - Damned: wycena tylko Krew/Dusze (bez plakietki Ciężaru i grzechu),
# - BACKROOM: wnęka z latarnią w prawym panelu (v5, pakiet 2 27.11) woła open_backroom,
# - ResourceRowJ4 v5: 3 kolumny (Krew, Dusze, Gniazda), podpowiedź zaczyna się od nazwy, pasek Lat w gzymsie,
# - SidePanelJ4 v5: 413 px, rama `side_panel_v5_*`, wnęki z samą ikoną w slotach z v5/side-panel-slots.json.
extends GutTest

const DAMNED := preload("res://scenes/ui/components/damned.tscn")


func before_all() -> void:
	Settings.set(&"persist", false)


func after_each() -> void:
	Settings.set_value(&"reduce_motion", false)


func test_hand_fan_always_three_backs_and_shakes() -> void:
	var f := J4HandFan.new()
	add_child_autofree(f)
	f.show_count(0)
	var cards := f.get_child(1) as Control
	assert_eq(cards.get_child_count(), 3, "zawsze 3 rewersy (Z10)")
	f.shake()
	assert_ne(cards.position.x, 0.0, "potrząśnięcie przesuwa rewersy")
	Settings.set_value(&"reduce_motion", true)
	cards.position.x = 0
	f.shake()
	assert_eq(cards.position.x, 0.0, "Ogranicz ruch – bez potrząsania")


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
	p.size = Vector2(SidePanelJ4.W, 1080)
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
		assert_eq(box.position + r.position, SidePanelSlots.rect(slot).position, "%s w slocie" % slot)
		assert_true(box.tooltip_text.begins_with(tr(keys[slot])), "podpowiedź zaczyna się od nazwy")
		i += 1
	assert_not_null(r.find_child("YearsStrip", false, false), "pasek Lat w gzymsie")


func test_side_panel_frame_and_slots() -> void:
	var p := SidePanelJ4.new()
	p.size = Vector2(SidePanelJ4.W, 1080)
	add_child_autofree(p)
	assert_eq(SidePanelJ4.W, 413, "rama 413 px (ekran x 1507…1920)")
	var frame := p.get_node(^"Frame") as TextureRect
	assert_eq(frame.texture, UiAssets.texture(&"side_panel_v5_top"), "v5: góra ramy z manifestu")
	assert_eq(frame.stretch_mode, TextureRect.STRETCH_KEEP, "bez skalowania")
	assert_eq(frame.texture_filter, UiAssets.texture_filter(&"side_panel_v5_top"), "filtr z manifestu")
	for id: StringName in [&"build", &"schematics", &"helpers", &"demon", &"envelopes", &"perk_tree"]:
		var c := p.find_child("Card_%s" % String(id), true, false) as CategoryCard
		assert_not_null(c, "wnęka %s" % id)
		assert_eq(Rect2(c.global_position - p.global_position, c.size), SidePanelSlots.rect(String(id)),
			"wnęka %s w slocie" % id)
		assert_eq(c.find_children("*", "Label", true, false).size(), 0, "v5: pod kategoriami bez napisów")
	var hg := p.find_child("Hourglass", true, false) as TextureRect
	assert_eq(Rect2(hg.global_position - p.global_position, hg.size), SidePanelSlots.rect("hourglass"))
	var bottom := p.get_node(^"Bottom") as TextureRect
	var fill := p.get_node(^"Fill") as TextureRect
	assert_eq(frame.size.y + bottom.size.y, 1080.0, "przy 1080: góra + dół, bez pasa")
	assert_false(fill.visible)
	p.size = Vector2(SidePanelJ4.W, 1440)  # okno wyższe (aspect expand): dół przy dolnej krawędzi, pas pomiędzy
	assert_eq(bottom.position.y + bottom.size.y, 1440.0, "dół przypięty do dołu")
	assert_true(fill.visible)
	assert_eq(fill.position.y, frame.size.y)
	assert_eq(fill.size.y, 1440.0 - frame.size.y - bottom.size.y, "pas wypełnia różnicę")


func test_category_card_states() -> void:
	var c := CategoryCard.new()
	add_child_autofree(c)
	c.setup(&"schematics", "HUD_J4_CAT_SCHEMATICS", &"side_icon_scroll", "schematics")
	var art := c.get_node(^"Art") as TextureRect
	assert_eq(Rect2(c.position, c.size), SidePanelSlots.rect("schematics"))
	assert_eq(art.size, Vector2(art.texture.get_size()), "ikona w natywnym rozmiarze, bez skalowania")
	assert_eq(art.position, (art.position).floor(), "całe piksele")
	assert_eq(art.texture_filter, UiAssets.texture_filter(&"side_icon_scroll"), "30.11: filtr z manifestu (HD)")
	c.set_status("NEW · RACK", true)
	assert_eq(c.find_children("*", "Label", true, false).size(), 0, "v5: bez nazwy i linii stanu")
	var tip := c._get_tooltip(Vector2.ZERO)
	assert_string_contains(tip, tr("HUD_J4_CAT_SCHEMATICS"), "nazwa tylko w podpowiedzi")
	assert_string_contains(tip, "NEW · RACK", "stan w podpowiedzi")
	c.clickable = false
	assert_eq(art.modulate, CategoryCard.LOCKED_MOD, "zablokowana – ikona przygaszona")
	c.clickable = true
	c.marked = true
	assert_eq(art.texture, UiAssets.texture(&"side_icon_scroll_alert"), "wymaga uwagi – czerwona ikona")
	c.marked = false
	assert_eq(art.texture, UiAssets.texture(&"side_icon_scroll"))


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


func test_tribute_click_calls_pay_tribute() -> void:
	Save.enabled = false
	GameAPI.start_life({"seed": 3})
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
	var cellar := (load("res://scenes/cellar/cellar.tscn") as PackedScene).instantiate() as Control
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
