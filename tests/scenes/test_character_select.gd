# Wybór postaci (Grafik, 21.12.2026 – ilustracja na cały ekran, karta, kamienie postaci): klik w kamień wybiera
# postać (bez strzałek na ekranie), klawiatura przechodzi z zawijaniem i omija zablokowane, zablokowanej nie da się
# wybrać (tylko podpowiedź nad kamieniem), start woła `choose_character` (→ życie); plansza
# odblokowania ma tylko CONTINUE.
extends GutTest

const SCENE := preload("res://scenes/screens/character_select/character_select.tscn")
const UNLOCK := preload("res://scenes/screens/character_unlock/character_unlock.tscn")
const EventRecorder := preload("res://tests/fixtures/event_recorder.gd")


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	GameAPI.allow_locked = false
	Meta.reset()
	Meta.lives_played = 2
	Meta.characters_unlocked = [&"condemned", &"butcher", &"penitent"] as Array[StringName]
	Settings.set_value(&"reduce_motion", true)
	CharEnterFx.confirm_fx = false  # start od razu; zasłona – test_character_enter.gd


func after_each() -> void:
	DB.reset_overrides()
	GameAPI.end_life(&"test")
	Meta.reset()
	CharEnterFx.confirm_fx = true
	Settings.set_value(&"reduce_motion", false)


func _screen(selected: String) -> CharacterSelectScreen:
	var s: CharacterSelectScreen = SCENE.instantiate()
	s.setup({"selected": selected})
	add_child_autofree(s)
	return s


func _id(s: CharacterSelectScreen) -> String:
	return str(s._cur().get("id", ""))


## Nazwa klasy na karcie leżącej na wierzchu.
func _title(s: CharacterSelectScreen) -> String:
	return (s._body.get_node(^"About/Title") as Label).text


func _key(s: CharacterSelectScreen, k: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = true
	s._input(e)


func _click_stone(s: CharacterSelectScreen, id: String) -> void:
	var t := s.get_node("Stones/Stone_%s" % id) as Control
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	t.gui_input.emit(e)


func test_snapshot_has_class_power_for_every_character() -> void:
	for c: Dictionary in GameAPI.snapshot()["characters"]:
		var cp: Dictionary = c.get("class_power", {})
		assert_false(cp.is_empty(), "moc klasy: %s" % c["id"])
		assert_gt(int(cp.get("max", 0)), 0)


func test_five_stones_no_arrows() -> void:
	var s := _screen("condemned")
	var row := s.get_node("Stones") as CharStoneRow
	assert_eq(row.tiles().size(), 5, "kamień na każdą postać")
	assert_null(s.get_node_or_null("ArrowLeft"), "bez strzałek")
	assert_null(s.get_node_or_null("ArrowRight"), "bez strzałek")


func test_click_stone_selects_character() -> void:
	var s := _screen("condemned")
	_click_stone(s, "penitent")
	assert_eq(_id(s), "penitent")
	assert_eq((s.get_node("Stones") as CharStoneRow).selected(), 2, "zaznaczony kamień")
	assert_eq(_title(s), ScreenBanner.title_case(tr("CHAR_PENITENT_NAME")), "karta z nazwą postaci")


func test_keys_change_selection_with_wrap() -> void:
	var s := _screen("condemned")
	_key(s, KEY_RIGHT)
	assert_eq(_id(s), "butcher")
	_key(s, KEY_LEFT)
	_key(s, KEY_LEFT)
	assert_eq(_id(s), "penitent", "← z pierwszej – ostatnia odblokowana")


func test_locked_stone_only_shows_tip() -> void:
	var s := _screen("condemned")
	watch_signals(s)
	_click_stone(s, "gambler")
	assert_eq(_id(s), "condemned", "zablokowanej nie da się wybrać")
	assert_eq((s.get_node("Stones") as CharStoneRow).selected(), 0)
	assert_signal_not_emitted(s, "character_previewed")
	assert_eq(_title(s), ScreenBanner.title_case(tr("CHAR_CONDEMNED_NAME")), "karta bez zmian")
	var texts := s._tip.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_has(texts, tr("UI_CHAR_LOCKED_TITLE"))
	var at := ShareTrackSystem.threshold("person", &"gambler")
	assert_string_contains(str(texts[1]), str(at), "warunek – próg na Kursie udziałów")
	_click_stone(s, "butcher")
	assert_eq(_id(s), "butcher")


func test_tip_follows_hover() -> void:
	var s := _screen("condemned")
	var t := s.get_node("Stones/Stone_clockmaker") as Control
	t.mouse_entered.emit()
	assert_not_null(s._tip, "najechanie na zablokowany kamień")
	t.mouse_exited.emit()
	assert_null(s._tip, "zjechanie chowa podpowiedź")
	(s.get_node("Stones/Stone_butcher") as Control).mouse_entered.emit()
	assert_null(s._tip, "odblokowana – bez podpowiedzi")


func test_character_names_start_with_the() -> void:
	TranslationServer.set_locale("en")
	for c: Dictionary in GameAPI.snapshot()["characters"]:
		assert_true(tr(str(c["name_key"])).begins_with("THE "), "nazwa EN od THE: %s" % c["id"])
	assert_eq(tr("CHAR_CLOCKMAKER_NAME"), "THE WATCHMAKER")


func test_locked_start_selection_falls_back() -> void:
	var s := _screen("gambler")
	assert_true(bool(s._cur().get("unlocked", false)), "ekran nie otwiera się na zablokowanej postaci")
	assert_false((s.get_node("BeginLife") as Button).disabled)


func test_begin_starts_life_with_character() -> void:
	var s := _screen("condemned")
	_click_stone(s, "butcher")
	var b := s.get_node("BeginLife") as Button
	assert_false(b.disabled)
	var rec := EventRecorder.new(["character_selected"])
	b.pressed.emit()
	rec.stop()
	assert_true(Run.is_alive, "od razu życie, bez teczek po drodze")
	assert_eq(Run.character, &"butcher")
	assert_eq(Meta.last_character, &"butcher")
	assert_eq(rec.events.size(), 1)
	assert_eq(str(rec.events[0]["p"].get("source", "")), "choose_character")


func test_begin_is_plain_arrow() -> void:
	var b := _screen("butcher").get_node("BeginLife") as ArrowButton
	assert_eq(b.text, "", "sama strzałka")
	assert_eq(b.tip_text(), tr("UI_BEGIN"))
	assert_false(b.disabled)
	assert_true(b.size.x <= 112.0 and b.size.y <= 112.0, "mały przycisk")
	assert_true(Rect2(0, 0, 1920, 1080).encloses(Rect2(b.position, b.size)), "w kadrze")
	var at := b.position
	b.mouse_entered.emit()
	assert_false(b._tip.visible, "najechanie bez dymku")
	assert_eq(b._state(), "_hover")
	assert_eq(b.position, at, "bez ruchu")
	b.disabled = true
	b.caption = "powód"
	assert_true(b._tip.visible, "nieaktywny mówi, dlaczego")
	assert_lte(b._tip.global_position.x + b._tip.size.x, b.global_position.x, "dymek obok, nie na przycisku")
	b.mouse_exited.emit()
	assert_false(b._tip.visible)


func test_begin_on_stone_axis() -> void:
	var s := _screen("butcher")
	var tile := (s.get_node("Stones") as CharStoneRow).tiles()[0]
	for ex: Vector2 in [Vector2.ZERO, Vector2(0, 120), Vector2(640, 0)]:
		ScreenFit.apply(s, ex)
		s._fill()  # zmiana postaci nie cofa dopasowania
		var axis := tile.global_position.y + CharStoneRow.OUTLINE + CharStoneRow.STONE.y * 0.5
		var b := s.get_node("BeginLife") as Control
		assert_almost_eq(b.position.y + b.size.y * 0.5, axis, 1.0, "oś kamieni %s" % ex)
		assert_eq(b.position.x + b.size.x, 1920.0 + ex.x - CharacterSelectScreen.BEGIN_RIGHT)


func test_one_light_colour_per_character() -> void:
	var want := {"condemned": Pal.BONE, "butcher": Pal.ALARM, "penitent": Pal.GRACE, "gambler": Pal.BONE,
		"clockmaker": Pal.VOLT}
	for id: String in want:
		assert_eq(CharEnterFx.colors(id)["glow"], want[id], id)


func test_banner_title_case_and_fit() -> void:
	assert_eq(ScreenBanner.title_case("KRĄG VIII · OSZUSTWO"), "Krąg VIII · Oszustwo")
	assert_eq(ScreenBanner.title_case("CIRCLES OF HELL"), "Circles of Hell")
	var b := ScreenBanner.attach(self, "UI_SUMMARY_WON")
	autofree(b)
	b.set_title("A".repeat(60))  # dużo za długi – najmniejszy rozmiar
	assert_eq(b._label.get_theme_font_size(&"font_size"), ScreenBanner.FONT_MIN)
	b.set_title("UI_SUMMARY_WON")
	assert_eq(b._label.get_theme_font_size(&"font_size"), ScreenBanner.FONT_SIZE)
	assert_lt(b._label.position.x + b._label.size.x, b._mid_w * ScreenBanner.SCALE, "napis na pasie tkaniny")


## Napis odblokowania: nagłówek jak „Co dalej?”, bez plusów, na jednej osi z przyciskiem.
func test_unlock_caption_like_stay_title_on_button_axis() -> void:
	var stay := StayScreen.new()
	add_child_autofree(stay)
	for locale: String in ["pl", "en"]:
		TranslationServer.set_locale(locale)
		var u: CharacterUnlockScreen = UNLOCK.instantiate()
		u.setup({"character": "butcher"})
		add_child_autofree(u)
		var l := u.get_node("Caption") as Label
		assert_eq(l.text, tr("UI_NEW_CHARACTER_UNLOCKED"))
		assert_eq(l.get_theme_font(&"font"), stay._title.get_theme_font(&"font"), "krój tytułu")
		for key: StringName in [&"font_color", &"font_shadow_color"]:
			assert_eq(l.get_theme_color(key), stay._title.get_theme_color(key), String(key))
		assert_eq(l.get_theme_font_size(&"font_size"), stay._title.get_theme_font_size(&"font_size"))
		assert_eq(l.uppercase, stay._title.uppercase)
		for other: Label in u.find_children("*", "Label", true, false):
			assert_ne(other.text, "+", "bez plusów")
		var b := u.get_node("Continue") as Control
		assert_eq(l.get_rect().get_center().x, b.get_rect().get_center().x, "wspólna oś")
		assert_true(l.get_rect().end.y <= b.position.y, "napis nad przyciskiem")
		assert_true(b.get_rect().end.y <= 1080.0, "w kadrze")
	TranslationServer.set_locale("en")


func test_unlock_caption_pulses_unless_reduced_motion() -> void:
	DB.balance.override("ui.unlock_caption.period_s", 0.2)
	for reduced: bool in [true, false]:
		Settings.set_value(&"reduce_motion", reduced)
		var u: CharacterUnlockScreen = UNLOCK.instantiate()
		u.setup({"character": "butcher"})
		add_child_autofree(u)
		u._art.skip()
		var l := u.get_node("Caption") as Label
		if not reduced:
			await wait_seconds(CharacterUnlockScreen.UI_FADE_S + 0.1)
		var low := 1.0
		var high := 0.0
		for i in 30:
			await wait_process_frames(1)
			low = minf(low, l.modulate.a)
			high = maxf(high, l.modulate.a)
		if reduced:
			assert_eq(low, 1.0, "ograniczony ruch – stoi w pełni widoczny")
		else:
			assert_lt(low, 0.7, "przygasa")
			assert_gt(high, 0.8, "wraca")
			assert_true(low >= CharacterUnlockScreen._pulse_num("alpha_min") - 0.01, "nie znika całkiem")


func test_worker_card_fits_paper() -> void:
	for locale: String in ["pl", "en"]:
		TranslationServer.set_locale(locale)
		for c: Dictionary in GameAPI.snapshot()["characters"]:
			var info := CharInfoBody.card()
			add_child_autofree(info)
			var body := CharInfoBody.body_of(info)
			CharInfoBody.fill(body, c)
			await wait_process_frames(1)
			var h := body.size.y
			assert_eq((info.get_node(^"Page") as Control).size.y, h, "kartka na wysokość treści")
			assert_eq((info.get_node(^"Page/Paper") as Control).size.y, h + CharInfoBody.SHADOW.y, "papier też")
			assert_between(h, CharInfoBody.MIN_H, CharInfoBody.H)
			var end := 0.0
			for l: Label in info.find_children("*", "Label", true, false):
				var what := "%s %s: %s" % [c["id"], locale, l.text]
				var r := l.get_global_rect()
				end = maxf(end, r.end.y)
				assert_true(r.end.x <= CharInfoBody.W and r.end.y <= h - 30.0, what)
				if l.autowrap_mode != TextServer.AUTOWRAP_OFF:
					assert_lte(l.get_line_count() * (l.get_line_height() + CharInfoBody.LEAD), ceili(l.size.y), what)
			assert_gt(end, h - 60.0, "bez pustego dołu: %s %s" % [c["id"], locale])
	TranslationServer.set_locale("en")


## Ładunki: liczba i kaptur na osi nazwy mocy, po prawej, bez napisu.
func test_card_shows_charges_as_icon_and_number() -> void:
	for locale: String in ["pl", "en"]:
		TranslationServer.set_locale(locale)
		for c: Dictionary in GameAPI.snapshot()["characters"]:
			var host := Control.new()
			add_child_autofree(host)
			CharInfoBody.fill(host, c)
			var labels: Dictionary = {}
			for l: Label in host.find_children("*", "Label", true, false):
				labels[l.text] = l
			for key: String in ["UI_CS_CHARGES", "UI_CS_CLASS_POWER", "UI_CS_BOONS", "UI_CS_BANES", "UI_CS_NONE"]:
				assert_does_not_have(labels, tr(key))
			var icon := host.find_children("Charges", "TextureRect", true, false)[0] as TextureRect
			assert_eq(icon.tooltip_text, tr("UI_CS_CHARGES"))
			assert_eq(icon.texture, LevelPaper.scaled(&"icon_charge_hood", CharInfoBody.ICON_SIZE),
				"jeden czarny kaptur dla każdej klasy")
			var kind := PanelCrest.kind_of(StringName(str(c["id"])))
			var stone: Color = CharEnterFx.colors(str(c["id"]))["glow"]
			var by_stone := {Pal.BONE: &"white", Pal.ALARM: &"red", Pal.GRACE: &"green", Pal.VOLT: &"blue"}
			assert_eq(kind, by_stone[stone], "barwa jak kamień")
			var title := labels[tr("UI_CREST_%s_NAME" % str(c["id"]).to_upper())] as Label
			var num := labels[str(int((c["class_power"] as Dictionary)["max"]))] as Label
			assert_eq(num.get_theme_color(&"font_color"), title.get_theme_color(&"font_color"), "liczba tuszem jak nazwa")
			var axis := _ink_rect(title, "H").get_center().y
			var ink := _ink_rect(num, num.text)
			var hood := icon.get_rect()
			assert_almost_eq(hood.get_center().y, axis, 1.0, "kaptur na osi nazwy")
			assert_almost_eq(ink.get_center().y, hood.get_center().y, 0.75, "środek cyfry = środek ikony")
			assert_almost_eq(hood.position.x - ink.end.x, CharInfoBody.ICON_GAP, 0.75, "najpierw liczba, potem kaptur")
			assert_true(title.get_rect().end.x <= ink.position.x - CharInfoBody.NAME_GAP + 1.0, "odstęp: %s" % title.text)
			assert_eq(title.get_theme_font_size(&"font_size"), CharInfoBody.NAME_PX, "bez zmniejszania: %s" % title.text)
	TranslationServer.set_locale("en")


## Każda liczba, także dwucyfrowa, stoi w tym samym odstępie i na tej samej osi co ikona.
func test_charge_number_lines_up_with_icon() -> void:
	var c: Dictionary = (GameAPI.snapshot()["characters"][0] as Dictionary).duplicate(true)
	for n: int in [1, 3, 5, 7, 8, 10, 12, 47]:
		c["class_power"]["max"] = n
		var host := Control.new()
		add_child_autofree(host)
		CharInfoBody.fill(host, c)
		var hood := (host.find_children("Charges", "TextureRect", true, false)[0] as TextureRect).get_rect()
		for l: Label in host.find_children("*", "Label", true, false):
			if l.text == str(n):
				var ink := _ink_rect(l, l.text)
				assert_almost_eq(ink.get_center().y, hood.get_center().y, 0.75, "oś: %d" % n)
				assert_almost_eq(hood.position.x - ink.end.x, CharInfoBody.ICON_GAP, 0.75, "odstęp: %d" % n)


## Sam atrament `t` w etykiecie jednowierszowej (px rodzica).
func _ink_rect(l: Label, t: String) -> Rect2:
	var f := l.get_theme_font(&"font")
	var px := l.get_theme_font_size(&"font_size")
	var top := (l.size.y - f.get_height(px)) * 0.5 if l.vertical_alignment == VERTICAL_ALIGNMENT_CENTER else 0.0
	var box := CharInfoBody.ink_box(f, px, t)
	return Rect2(l.position + Vector2(0, top + f.get_ascent(px)) + box.position, box.size)


## Malowana tkanina jest kotwiczona czubkiem – plik wystarcza na najdłuższy pas z końcem, także z dwoma końcami.
func test_banner_cloth_covers_longest_title() -> void:
	var tex := UiAssets.texture(BannerCloth.TEX)
	assert_eq(tex.get_size(), Vector2(BannerCloth.MID_MAX + BannerCloth.TAIL, BannerCloth.HEIGHT) * BannerCloth.RES)
	for locale: String in ["pl", "en"]:
		TranslationServer.set_locale(locale)
		for key: String in ["UI_PAUSE_TITLE", "UI_SETTINGS_TITLE", "UI_CREDITS_TITLE"]:
			var b := ScreenBannerCenter.attach_center(self, key)
			autofree(b)
			assert_true(b.half_len() * 2 - BannerCloth.TAIL <= tex.get_width() / BannerCloth.RES, key)
			var w := -b._char_x[0] * 2.0
			assert_true(w <= b.HALF_W * 2 * b.SC, "napis na pasie jednej długości: %s" % b._label.text)


## Napis równo od góry i od dołu tkaniny – środek wersalików w jej środku, każdy rozmiar sztandaru.
func test_banner_caps_in_the_middle_of_cloth() -> void:
	for it: Array in [[ScreenBanner.SCALE, ScreenBanner.FONT_SIZE], [ScreenBannerCenter.SC, ScreenBannerCenter.FONT]]:
		var cap := CharInfoBody.ink_box(BannerCloth.font(), it[1], "H")
		var h: float = BannerCloth.HEIGHT * it[0]
		assert_almost_eq(ScreenBanner.baseline(h, it[1]) + cap.get_center().y, h * 0.5, 1.6, str(it))
	TranslationServer.set_locale("en")


## Bez sztandaru (autor 30.12.2026): karta u góry ekranu, na niej nazwa klasy, opis klasy i pod nimi moc.
func test_class_name_and_description_on_sheet() -> void:
	var s := _screen("butcher")
	assert_null(s.get_node_or_null(^"ScreenBanner"), "bez sztandaru")
	assert_eq(s._info.position, CharInfoBody.CARD_POS)
	assert_true(s._info.position.y + CharInfoBody.H < s._stones.position.y, "dokument nad kamieniami")
	_click_stone(s, "penitent")
	assert_eq(_title(s), ScreenBanner.title_case(tr("CHAR_PENITENT_NAME")))
	var title := s._body.get_node(^"About/Title") as Label
	assert_eq(title.get_theme_font(&"font"), BannerCloth.font())
	var desc := s._body.get_node(^"About").get_child(-1) as Label
	assert_eq(desc.text, tr("CHAR_PENITENT_DESC"))
	assert_lt(title.position.y, desc.position.y, "opis pod nazwą")
	assert_lt(desc.position.y + desc.size.y, (s._body.get_node(^"Power") as Control).position.y + 12.0)
	var u: CharacterUnlockScreen = UNLOCK.instantiate()
	u.setup({"character": "gambler"})
	add_child_autofree(u)
	u._art.skip()
	assert_true(u._info.visible)
	assert_eq(u._info.position, CharInfoBody.CARD_POS)


func test_info_panel_without_start_machine() -> void:
	var s := _screen("butcher")
	var texts := s._body.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_has(texts, "P-002")
	assert_does_not_have(texts, tr(str(DB.machine(StringName(str(s._cur()["start_machine"]))).get("name_key"))))


func test_unlock_screen_has_only_continue() -> void:
	var u: CharacterUnlockScreen = UNLOCK.instantiate()
	u.setup({"character": "butcher"})
	add_child_autofree(u)
	var buttons := u.find_children("*", "Button", true, false)
	assert_eq(buttons.size(), 1, "tylko jeden przycisk")
	assert_eq(buttons[0].name, &"Continue")
	assert_null(u.get_node_or_null(^"ScreenBanner"), "bez sztandaru")


func test_continue_after_unlock_preselects_new_character() -> void:
	GameAPI.pending_unlocks = [&"butcher"] as Array[StringName]
	GameAPI.between_screen = GameAPI.SCREEN_CHARACTER_UNLOCK
	var u: CharacterUnlockScreen = UNLOCK.instantiate()
	u.setup({"character": "butcher"})
	add_child_autofree(u)
	u._art.skip()
	u._continue()
	assert_eq(GameAPI.snapshot()["start_flow"]["selected"]["character"], "butcher")


func test_unlock_paints_then_continue_skips_first() -> void:
	Settings.set_value(&"reduce_motion", false)
	var u: CharacterUnlockScreen = UNLOCK.instantiate()
	u.setup({"character": "gambler"})
	add_child_autofree(u)
	assert_true(u._art.busy(), "malowanie trwa")
	assert_false((u.get_node(^"Caption") as Control).visible, "napis dopiero pod koniec malowania")
	assert_false(u._info.visible, "karta dopiero na gotowym obrazie")
	u._continue()  # pierwsze naciśnięcie – tylko dokończ obraz
	assert_false(u._art.busy(), "pominięcie – obraz gotowy")
	assert_true((u.get_node(^"Caption") as Control).visible, "napis po pominięciu")
	assert_true(u._info.visible, "karta pracownika po namalowaniu")
	var texts := u._info.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_has(texts, tr("UI_CREST_GAMBLER_NAME"))
	assert_has(texts, "P-004")


func test_paint_map_and_track_exist() -> void:
	assert_true(UiAssets.has_file(CharPaintStage.MAP_ID), "mapa malowania")
	assert_true(FileAccess.file_exists("res://" + str(UiAssets.entry(CharPaintStage.MAP_ID).get("track", ""))), "ścieżki")


func test_paint_processes_only_while_painting() -> void:
	Settings.set_value(&"reduce_motion", false)
	var art := CharPaintStage.new()
	add_child_autofree(art)
	assert_false(art.is_processing(), "bez malowania nie przetwarza")
	art.paint("butcher")
	assert_true(art.is_processing(), "malowanie trwa")
	assert_eq(art.color_progress(), 0.0, "najpierw szarość")
	art.skip()
	assert_false(art.is_processing(), "po malowaniu nie przetwarza")
	assert_eq(art.color_progress(), 1.0)
	var early := CharPaintStage.new()
	early.paint("butcher")  # malowanie zlecone przed wejściem do drzewa też rusza
	add_child_autofree(early)
	assert_true(early.is_processing())


## Plusy i minusy z neonowym znakiem, umiejętność pasywna pod nagłówkiem bez znaku; bez nich nie ma też linii.
func test_card_lists_pluses_minuses_and_passive() -> void:
	var want := {"condemned": [0, 0, false], "butcher": [1, 1, false], "penitent": [1, 1, false],
		"gambler": [0, 1, true], "clockmaker": [0, 0, false]}
	for c: Dictionary in GameAPI.snapshot()["characters"]:
		var id := str(c["id"])
		var body := Control.new()
		add_child_autofree(body)
		CharInfoBody.fill(body, c)
		var list := body.get_node_or_null("Traits")
		assert_eq(list != null, want[id] != [0, 0, false], id)
		assert_eq(body.get_node_or_null("TraitsRule") != null, list != null, "linia tylko z listą: " + id)
		if list == null:
			continue
		var signs := list.get_children().filter(func(n: Node) -> bool: return n is CharInfoBody.NeonSign)
		assert_eq(signs.filter(func(n: CharInfoBody.NeonSign) -> bool: return n.plus).size(), want[id][0], id)
		assert_eq(signs.filter(func(n: CharInfoBody.NeonSign) -> bool: return not n.plus).size(), want[id][1], id)
		for mark: Control in signs:  # oś wersalików pierwszej linijki obok
			var line := list.get_child(mark.get_index() + 1) as Label
			assert_almost_eq(mark.get_rect().get_center().y, _ink_rect(line, "H").get_center().y, 0.6, line.text)
		var texts := list.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
		for t: String in texts:
			assert_false(t.contains("{"), "liczby wstawione: " + t)
		var key := id.to_upper()
		if want[id][0] > 0:
			assert_has(texts, tr("CHAR_%s_PLUS_1" % key).format(c["boon_args"]))
		if want[id][1] > 0:
			assert_has(texts, tr("CHAR_%s_MINUS_1" % key).format(c["bane_args"]))
		if want[id][2]:
			assert_has(texts, tr("CHAR_%s_PASSIVE" % key).format(c["trait_args"]))
			assert_has(texts, "%s · %s" % [tr("CHAR_PASSIVE_LABEL"), tr(str(c["trait_name_key"]))])


# --- poziom trudności (LevelTag, LevelModal) ---

## Jeden otwarty poziom = nie ma czego wybierać: bez paska i okna.
func test_single_level_begin_starts_at_once() -> void:
	assert_true(CharBits.levels_visible(), "domyślnie włączone")
	var s := _screen("condemned")
	assert_false(s._tag.visible, "bez paska poziomu")
	s._begin_btn.pressed.emit()
	assert_null(s.get_node_or_null("LevelModal"), "bez okna poziomów")
	assert_true(Run.is_alive, "strzałka od razu zaczyna")
	assert_eq(Run.difficulty, &"full_time")


func test_switch_off_hides_levels_even_when_open() -> void:
	_open_all_levels()
	DB.balance.override("ui.difficulty.visible", false)
	var s := _screen("condemned")
	assert_null(s.get_node_or_null("LevelTag"))
	s.open_levels()
	assert_null(s.get_node_or_null("LevelModal"))
	assert_true(Run.is_alive)


## Wybór należy do postaci: pasek pojawia się i znika przy zmianie.
func test_tag_follows_character_unlocks() -> void:
	_open_all_levels()  # tylko Skazaniec
	var s := _screen("condemned")
	assert_true(s._tag.visible)
	_key(s, KEY_RIGHT)
	assert_eq(_id(s), "butcher")
	assert_false(s._tag.visible)
	_key(s, KEY_LEFT)
	assert_true(s._tag.visible)


## Tytuł jak na wspólnym ekranie wyboru: krój dokumentów, bez sztandaru.
func test_level_title_uses_choice_head() -> void:
	_open_all_levels()
	var s := _screen("condemned")
	s.open_levels()
	var title := s._levels.find_child("Title", true, false) as Label
	assert_eq(title.text, tr("UI_LEVEL_TITLE"))
	assert_eq(title.get_theme_font(&"font"), DocFont.REGULAR)
	assert_eq(title.get_theme_font_size(&"font_size"), ChoiceFullscreen.TITLE_PX)
	assert_null(s._levels.find_child("ScreenBanner", true, false))


## Skazaniec pokonał wszystkich bossów – wyższe poziomy otwarte.
func _open_all_levels() -> void:
	Meta.boss_stamps = {"condemned": {}}
	for at in PhaseSystem.Depth.boss_floors():
		Meta.boss_stamps["condemned"][str(at)] = 1


## Czeka na koniec wejścia okna poziomów (wcześniej start nie działa).
func _levels_in(s: CharacterSelectScreen) -> void:
	assert_not_null(s.get_node_or_null("LevelModal"), "okno poziomów")
	await wait_seconds(SettingsScreen.IN_S + 0.1)


func test_level_tag_shows_current_and_stays_clear() -> void:
	_open_all_levels()
	var s := _screen("condemned")
	assert_eq(s._tag.text(), tr("DIFFICULTY_FULL_TIME_NAME"))
	var r := s._tag.get_rect()
	var stones := s._stones.get_rect()
	assert_gt(r.position.x, stones.end.x, "nie zasłania kamieni")
	assert_lt(r.end.x, s._begin_btn.position.x, "obok strzałki")
	assert_true(Rect2(0, 0, 1920, 1080).encloses(r), "w kadrze")


func test_level_pick_stamps_and_starts_on_it() -> void:
	_open_all_levels()
	var s := _screen("condemned")
	s._tag.pressed.emit()
	await _levels_in(s)
	var m := s._levels
	assert_eq(m.sheets.map(func(l: Control) -> bool: return l.stamped()), [true, false, false], "domyślny podbity")
	m.sheets[1].picked.emit()
	assert_eq(m.sheets.map(func(l: Control) -> bool: return l.stamped()), [false, true, false])
	assert_eq(Meta.last_difficulty, &"overtime")
	assert_eq(s._tag.text(), tr("DIFFICULTY_OVERTIME_NAME"), "pasek idzie za wyborem")
	m.confirm.pressed.emit()
	assert_true(Run.is_alive)
	assert_eq(Run.difficulty, &"overtime")


func test_locked_levels_show_reason_and_refuse() -> void:
	var levels: Array = (DB.balance.get_value("difficulty.levels") as Array).duplicate(true)
	levels[1]["needs_all_bosses"] = false  # dwa z trzech otwarte – jest wybór, ostatni zamknięty
	DB.balance.override("difficulty.levels", levels)
	var s := _screen("butcher")
	Meta.last_difficulty = &"special_order"
	s._tag.refresh(&"butcher")
	s._tag.pressed.emit()
	await _levels_in(s)
	var m := s._levels
	assert_eq(m.sheets.map(func(l: Control) -> bool: return l.locked), [false, false, true])
	assert_eq(m.sheets.map(func(l: Control) -> bool: return l.stamped()), [true, false, false])
	var of := PhaseSystem.Depth.boss_floors().size()
	assert_eq((m.sheets[2].find_child("Why", true, false) as Label).text,
		tr("DIFFICULTY_LOCKED_FMT").format({"n": 0, "of": of}))
	m.sheets[2].picked.emit()
	assert_eq(m.sheets.map(func(l: Control) -> bool: return l.stamped()), [true, false, false], "odmowa")
	assert_eq(Meta.last_difficulty, &"special_order")
	assert_eq(s._tag.text(), tr("DIFFICULTY_FULL_TIME_NAME"), "pasek: poziom dostępny dla tej postaci")


func test_level_modal_closes_back_to_characters() -> void:
	_open_all_levels()
	var s := _screen("condemned")
	_key(s, KEY_ENTER)
	assert_false(Run.is_alive, "Enter otwiera okno")
	_key(s, KEY_RIGHT)
	assert_eq(_id(s), "condemned", "pod oknem postać się nie zmienia")
	s._levels.confirm.pressed.emit()
	assert_false(Run.is_alive, "podwójny klik nie zaczyna zlecenia")
	await _levels_in(s)
	s._levels.sheets[2].picked.emit()
	s._levels.close()
	await wait_physics_frames(2)
	assert_null(s.get_node_or_null("LevelModal"))
	assert_false(Run.is_alive)
	assert_eq(s._tag.text(), tr("DIFFICULTY_SPECIAL_ORDER_NAME"), "wybór zostaje")
	_key(s, KEY_RIGHT)
	assert_eq(_id(s), "butcher", "ekran znowu działa")


func test_level_texts_fit() -> void:
	var levels: Array = (DB.balance.get_value("difficulty.levels") as Array).duplicate(true)
	levels[1]["needs_all_bosses"] = false  # druki otwarte i zamknięty z powodem
	DB.balance.override("difficulty.levels", levels)
	var before := TranslationServer.get_locale()
	for locale: String in ["en", "pl"]:
		TranslationServer.set_locale(locale)
		var s := _screen("condemned")
		s.open_levels()
		for sheet: Control in s._levels.sheets:
			for l: Label in sheet.find_children("*", "Label", true, false):
				if l.name == &"Why":  # zawijany powód blokady
					var h := l.get_line_count() * (l.get_line_height() + l.get_theme_constant(&"line_spacing"))
					assert_lte(h, int(sheet.WHY.size.y), "%s (%s)" % [l.text, locale])
					continue
				var f := l.get_theme_font(&"font")
				var w := f.get_string_size(l.text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1,
					l.get_theme_font_size(&"font_size")).x
				assert_lte(w, l.get_parent_area_size().x - 68.0, "%s (%s)" % [l.text, locale])
	TranslationServer.set_locale(before)
