# Ekran Koniec życia (podsumowanie) – układ z 21.12.2026 (życzenie autora: „malowane jak reszta, podsumowanie na
# papirusie”). Ilustracja na cały ekran (Piwnica po zgaszeniu świateł, przesypana klepsydra – id
# `char_screen_life_summary`, ROBOCZA) malowana pędzlem jak plansza odblokowania (CharPaintStage – ten sam pędzel);
# w lewym górnym rogu sztandar (ScreenBanner) z powodem końca życia, pod nim `+ LIFE n · ENDED +` i kwestia demona
# (`summary.demon_key`); po prawej arkusz papirusu (SummarySheet) z rozliczeniem pisanym atramentem: czas (+ `NEW
# BEST`), 4 liczniki, wiersze `summary.scar_rows`, suma, saldo Blizn `a > b` z paskiem, na końcu pieczątka Undevil Inc.
# Dół: `MAIN MENU` z lewej, z prawej `SCAR TREE · n TO SPEND` i `BEGIN LIFE n`.
# Dane tylko z payloadu `life_settled` (= GameAPI.last_summary) i Meta – nic nie liczy.
# Wejście: animacja śmierci `demon_death_beam` (D182) → płonący Stół (ParchmentBurn, M7) → malowanie → arkusz. Gdy
# nad podsumowaniem stoi plansza odblokowania postaci, malowanie czeka na jej zamknięcie. Klik / Enter / Esc / Spacja
# w trakcie – od razu gotowy ekran; tak samo „Ogranicz ruch” i otwarty krok samouczka (podświetla gotowe pola).
class_name LifeSummaryScreen
extends Control

const ART_CHAR := "life_summary"  # CharPaintStage dokłada przedrostek `char_screen_`
const DEATH_ANIM := &"demon_death_beam"
const MARGIN := 32
const NOTE_POS := Vector2(32, 150)
const NOTE_W := 600
const UI_FADE_S := 0.4
const SHEET_POS := Vector2(838, 8)
const BTN_H := 75
const BTN_GAP := 20
const BEGIN_W := 362
const MENU_W := 240
const STAMP_AT := Vector2(752, 752)  # środek pieczątki (px arkusza)
# linie arkusza: y i wysokości w px pola treści
const HEAD_H := 76.0
const STATS_Y := 96.0
const STATS_H := 66.0
const ROWS_HEAD_Y := 184.0
const ROWS_Y := 224.0
const ROWS_END := 550.0
const ROW_MAX := 62.0
const ROW_SUB_MIN := 50.0  # niższy wiersz – bez drugiej linijki
const TOTAL_Y := 566.0
const BALANCE_Y := 650.0
const FOOT_Y := 704.0
const LEFT_W := 470.0  # kolumna sumy i salda – obok pieczątki
# tempo pisania (s na linię)
const WRITE_HEAD_S := 0.16
const WRITE_RULE_S := 0.07
const WRITE_STATS_S := 0.22
const WRITE_ROW_S := 0.13
const WRITE_TOTAL_S := 0.2
## id wiersza → ikona źródła (premie spoza listy: ikona Blizny)
const ROW_ICON := {
	"minutes": &"ui_hourglass_small", "years": &"icon_years", "found": &"icon_scar",
	"first_survivor": &"icon_helper", "no_wrong_currency": &"icon_soul", "three_machines": &"icon_slot",
}
const ROW_SUB := {"minutes": "UI_ROW_SUB_MINUTES", "years": "UI_ROW_SUB_YEARS", "found": "UI_ROW_SUB_FOUND"}
## [klucz, pole summary, ikona]
const STATS := [["UI_STAT_KILLED", "kills", &"icon_kill"], ["UI_STAT_SPARED", "spared", &"icon_soul"],
	["UI_STAT_SURVIVORS", "survivors", &"icon_helper"],
	["UI_STAT_MACHINES", "machines_built", &"cog_gear_normal_installed"]]
## Wstrząs przy klatce trafienia: przesunięcia w całych px (deterministycznie – kosmetyka, bez RNG)
const SHAKE := [Vector2(2, 0), Vector2(-2, 1), Vector2(1, -2), Vector2(-1, 2), Vector2(2, -1), Vector2(-2, 0),
	Vector2(1, 1), Vector2(0, 0)]
const DEATH_HOLD_S := 0.5
const DEATH_SOUND := "demon_scene"  # ROBOCZE: brak osobnego dźwięku śmierci (prośba do Reżysera – audio)

var summary: Dictionary = {}
## Sonda: `false` = bez animacji śmierci i płonącego Stołu (od razu malowanie).
var play_intro := true
var _art: CharPaintStage
var _sheet: SummarySheet
var _ui: Array[CanvasItem] = []
var _spend: Label
var _tree_btn: PlaqueButton
var _begin_btn: PlaqueButton
var _waiting := false  # malowanie jeszcze nie ruszyło (intro / plansza odblokowania nad ekranem)
var _done := false


func setup(args: Dictionary) -> void:
	summary = args


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if summary.is_empty():
		summary = GameAPI.last_summary
	var base := ColorRect.new()
	base.color = Pal.VOID_DEEP
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)
	var page := Control.new()  # kadr 1920×1080; nadwyżkę ekranu rozkłada ScreenFit
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(page)
	_art = CharPaintStage.new()
	_art.size = Vector2(1920, 1080)
	page.add_child(_art)
	_art.set_process(false)  # Godot włącza _process przy wejściu do drzewa – malowanie czeka na `paint()`
	var note := _note()
	page.add_child(note)
	_build_sheet(page)
	var banner := ScreenBanner.attach(page, _title_key())
	_ui = [banner, note]
	_ui.append_array(_buttons(page))
	for c in _ui:
		c.modulate.a = 0.0  # niewidoczne, ale na miejscu – cele samouczka mają prostokąty
	_art.ui_cue.connect(_show_ui)
	EventBus.scars_changed.connect(func(_p: Dictionary) -> void: _sync_spend())
	EventBus.screen_closed.connect(func(_p: Dictionary) -> void:
		_sync_spend()
		_try_paint.call_deferred())
	EventBus.tutorial_shown.connect(func(_p: Dictionary) -> void: _finish_for_tutorial.call_deferred())
	_sync_spend()
	_intro()
	ScreenFit.attach(page)  # Z01: projekt 1920×1080 na wyższym / szerszym ekranie (aspect=expand)


## D182: animacja śmierci → płonący Stół (M7) → malowanie ekranu. reduce_motion / wygrana / brak taśmy – bez
## animacji śmierci.
func _intro() -> void:
	_waiting = true
	if not play_intro:
		_try_paint()
		return
	var won := str(summary.get("reason", "")) == "game_won"
	if Settings.reduce_motion or won or UiAssets.sprite_frames(DEATH_ANIM) == null:
		_burn()
		return
	var death := DemonDeath.new()
	death.done.connect(_burn)
	add_child(death)


func _burn() -> void:
	var b := ParchmentBurn.new()
	b.name = "Burn"
	b.done.connect(func() -> void:
		b.name = "BurnDone"
		_try_paint())
	add_child(b)


## Malowanie rusza po intrze, gdy nad ekranem nie stoi plansza odblokowania postaci.
func _try_paint() -> void:
	if not _waiting or not is_inside_tree() or _intro_up():
		return
	if GameAPI.between_screen == GameAPI.SCREEN_CHARACTER_UNLOCK:
		return
	_waiting = false
	_art.paint(ART_CHAR)
	if Settings.reduce_motion or not GameAPI.tutorial_active().is_empty():
		_finish_all()


func _intro_up() -> bool:
	for c in get_children():
		if c is DemonDeath or (c is ParchmentBurn and c.name == &"Burn"):
			return true
	return false


## Pod koniec malowania: sztandar, notka i przyciski wyłaniają się, arkusz się rozwija.
func _show_ui() -> void:
	if _done or _waiting:
		return
	for c in _ui:
		create_tween().tween_property(c, "modulate:a", 1.0, UI_FADE_S)
	_sheet.play()


func busy() -> bool:
	return not _done and (_waiting or _art.busy() or _sheet.busy())


## Od razu gotowy ekran.
func _finish_all() -> void:
	_done = true
	_art.skip()
	_sheet.finish()
	for c in _ui:
		c.modulate.a = 1.0


func _finish_for_tutorial() -> void:
	if not _waiting and not _done and not GameAPI.tutorial_active().is_empty():
		_finish_all()


func _title_key() -> String:
	return {"sand_out": "UI_SAND_RAN_OUT", "game_won": "UI_DEAL_PAID",
		"body_gone": "UI_BODY_GONE"}.get(str(summary.get("reason", "sand_out")), "UI_LIFE_CUT_SHORT")


static func _mmss(s: float) -> String:
	var t := maxi(0, floori(s))
	return "%d:%02d" % [t / 60, t % 60]


# --- lewa strona: notka pod sztandarem ---

## `+ LIFE n · ENDED +` i kwestia demona – wprost na ilustracji (jak na planszy odblokowania).
func _note() -> Control:
	var col := UiBits.vbox(10)
	col.name = "Note"
	col.position = NOTE_POS
	col.custom_minimum_size = Vector2(NOTE_W, 0)
	var row := UiBits.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var life := tr("UI_LIFE_ENDED_FMT").format({"n": int(summary.get("life", 0))})
	for part: Array in [["+", Pal.BLOOD], [life, Pal.BONE], ["+", Pal.BLOOD]]:
		var l := UiBits.label(part[0], &"LabelTitle", part[1])
		l.uppercase = true
		CharBits.text_shadow(l, Pal.INK, 3)
		row.add_child(l)
	col.add_child(row)
	var key := str(summary.get("demon_key", ""))
	if key != "":
		var who := UiBits.label(tr("UI_DEMON"), &"LabelLabel", Pal.FLESH)
		who.uppercase = true
		CharBits.text_shadow(who, Pal.INK, 2)
		col.add_child(who)
		var d := UiBits.label(tr(key), &"LabelBody", Pal.BONE_SHADE)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(NOTE_W, 0)
		CharBits.text_shadow(d, Pal.INK, 2)
		col.add_child(d)
	ScreenFit.mark(col, &"start", &"start")
	return col


# --- arkusz papirusu ---

func _build_sheet(page: Control) -> void:
	var holder := Control.new()  # stoi w miejscu; wstrząs przesuwa arkusz w środku
	holder.name = "SheetHolder"
	holder.position = SHEET_POS
	holder.size = SummarySheet.SIZE
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ScreenFit.mark(holder, &"end", &"center")
	page.add_child(holder)
	_sheet = SummarySheet.new()
	holder.add_child(_sheet)
	var c := SummarySheet.content_rect()
	var w := c.size.x
	var line := func(y: float, h: float, dur: float, width := 0.0) -> Control:
		return _sheet.add_line(Rect2(c.position + Vector2(0, y), Vector2(width if width > 0.0 else w, h)), dur)
	_head(line.call(0.0, HEAD_H, WRITE_HEAD_S))
	SummarySheet.ink_rule(line.call(HEAD_H + 6.0, 6.0, WRITE_RULE_S), 1.0, 3.0, Pal.VOID)
	_stats(line.call(STATS_Y, STATS_H, WRITE_STATS_S))
	SummarySheet.ink_rule(line.call(STATS_Y + STATS_H + 6.0, 6.0, WRITE_RULE_S), 1.0, 2.0, Pal.SCAB_DARK)
	var rows: Array = summary.get("scar_rows", [])
	_rows_head(line.call(ROWS_HEAD_Y, 32.0, WRITE_ROW_S), rows.size())
	var rh := floorf(minf(ROW_MAX, (ROWS_END - ROWS_Y) / maxf(1.0, float(rows.size()))))
	for i in rows.size():
		_row(line.call(ROWS_Y + rh * i, rh, WRITE_ROW_S), rows[i])
	var dbl: Control = line.call(ROWS_END, 10.0, WRITE_RULE_S)
	SummarySheet.ink_rule(dbl, 0.0, 3.0, Pal.VOID)
	SummarySheet.ink_rule(dbl, 6.0, 2.0, Pal.VOID)
	_total(line.call(TOTAL_Y, 72.0, WRITE_TOTAL_S, LEFT_W))
	_balance(line.call(BALANCE_Y, 50.0, WRITE_ROW_S, LEFT_W))
	var foot := _ink(tr("UI_SUMMARY_FOOT"), &"LabelBody", Pal.SCAB_DARK)
	foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_put(line.call(FOOT_Y, 56.0, WRITE_ROW_S, LEFT_W), foot, Rect2(0, 0, LEFT_W, 56))
	_sheet.add_stamp(STAMP_AT)
	# samouczek modalny (D250): stałe pola (linie są przycinane w trakcie pisania)
	_zone(Rect2(c.position + Vector2(-12, ROWS_HEAD_Y - 6), Vector2(w + 24, ROWS_END - ROWS_HEAD_Y + 12)),
		["summary_scars", "scars"])
	_zone(Rect2(c.position + Vector2(-12, TOTAL_Y - 6), Vector2(LEFT_W + 24, BALANCE_Y + 54 - TOTAL_Y)),
		["summary_score"])


func _zone(r: Rect2, tags: Array) -> void:
	var z := Control.new()
	z.position = r.position
	z.size = r.size
	z.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(z)
	for t: String in tags:
		TutorialHint.tag(z, t)


## Napis atramentem (bez cienia); Silkscreen wielkimi literami.
func _ink(text: String, style: StringName, col := Pal.VOID) -> Label:
	var l := UiBits.label(text, style, col)
	l.uppercase = style != &"LabelBody"
	CharBits.text_shadow(l, Color(Pal.INK, 0.0), 0)  # atrament na papirusie – bez cienia stylu
	return l


func _put(n: Control, l: Label, r: Rect2, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP if l.autowrap_mode != TextServer.AUTOWRAP_OFF \
		else VERTICAL_ALIGNMENT_CENTER
	n.add_child(l)
	l.position = r.position
	l.size = r.size


func _icon(n: Control, id: StringName, box: Rect2) -> void:
	var t := UiAssets.boxed(id, box.size)
	n.add_child(t)
	t.position = (box.position + (box.size - t.size) * 0.5).round()


## Nagłówek: firma i numer druku; z prawej czas życia (z dopiskiem rekordu).
func _head(n: Control) -> void:
	var w := n.size.x
	_put(n, _ink(tr("UI_SUMMARY_FIRM"), &"LabelLabel", Pal.SCAB_DARK), Rect2(0, 4, w * 0.5, 20))
	_put(n, _ink(tr("UI_SUMMARY_TITLE_FMT").format({"n": int(summary.get("life", 0))}), &"LabelPlaque"),
		Rect2(0, 30, w * 0.7, 42))
	var best := bool(summary.get("new_best", false))
	var cap := tr("UI_TIME_SURVIVED") + (" · " + tr("UI_NEW_BEST") if best else "")
	_put(n, _ink(cap, &"LabelLabel", Pal.SCAB if best else Pal.SCAB_DARK), Rect2(w * 0.4, 4, w * 0.6, 20),
		HORIZONTAL_ALIGNMENT_RIGHT)
	_put(n, _ink(_mmss(float(summary.get("time_s", 0.0))), &"LabelTimer", Pal.VOID), Rect2(w * 0.6, 18, w * 0.4, 62),
		HORIZONTAL_ALIGNMENT_RIGHT)


func _stats(n: Control) -> void:
	var cw := floorf(n.size.x / STATS.size())
	for i in STATS.size():
		var s: Array = STATS[i]
		_icon(n, s[2], Rect2(cw * i, 8, 50, 50))
		_put(n, _ink(str(int(summary.get(s[1], 0))), &"LabelPlaque"), Rect2(cw * i + 60, 2, cw - 62, 38))
		_put(n, _ink(tr(s[0]), &"LabelLabel", Pal.SCAB_DARK), Rect2(cw * i + 60, 40, cw - 62, 20))


func _rows_head(n: Control, count: int) -> void:
	_put(n, _ink(tr("UI_WHERE_SCARS"), &"LabelTitle", Pal.SCAB), Rect2(0, 0, n.size.x, 32))
	_put(n, _ink(tr("UI_SOURCES_FMT").format({"n": count}), &"LabelLabel", Pal.SCAB_DARK),
		Rect2(n.size.x - 240, 0, 240, 32), HORIZONTAL_ALIGNMENT_RIGHT)


## Wiersz źródła: ikona, opis (+ podpis), kropki, liczba Blizn.
func _row(n: Control, r: Dictionary) -> void:
	var id := str(r.get("id", ""))
	var h := n.size.y
	var ic := minf(46.0, h - 8.0)
	_icon(n, ROW_ICON.get(id, &"icon_scar"), Rect2(2, floorf((h - ic) * 0.5), 46, ic))
	var args: Dictionary = {}
	for k: String in (r.get("args", {}) as Dictionary):
		var a: Variant = r["args"][k]
		args[k] = int(a) if a is float and is_equal_approx(a, roundf(a)) else a  # 1.0 → „1”
	var two := h >= ROW_SUB_MIN
	var top := floorf((h - 48.0) * 0.5) if two else 0.0
	var l := _ink(tr(str(r.get("label_key", ""))).format(args), &"LabelBody")
	_put(n, l, Rect2(64, top, n.size.x - 200, 28 if two else h))
	if two:
		_put(n, _ink(tr(ROW_SUB.get(id, "UI_ROW_SUB_BONUS")), &"LabelLabel", Pal.SCAB_DARK),
			Rect2(64, top + 28, n.size.x - 200, 20))
	var scars := int(r.get("scars", 0))
	var val := _ink(("+%d" % scars) if id != "minutes" else str(scars), &"LabelPlaque")
	_put(n, val, Rect2(n.size.x - 130, 0, 130, h), HORIZONTAL_ALIGNMENT_RIGHT)
	var x0 := 64.0 + l.get_minimum_size().x + 14.0
	var x1 := n.size.x - val.get_minimum_size().x - 14.0
	var y := top + 18.0 if two else floorf(h * 0.5) + 4.0
	n.draw.connect(func() -> void:
		var x := ceilf(x0 / 12.0) * 12.0  # kropki w jednej siatce we wszystkich wierszach
		while x < x1:
			n.draw_rect(Rect2(x, y, 3, 3), Pal.SCAB_DARK)
			x += 12.0)


func _total(n: Control) -> void:
	_put(n, _ink(tr("UI_TOTAL"), &"LabelPlaque"), Rect2(0, 6, 210, 36))
	_put(n, _ink(tr("UI_SCARS_EARNED"), &"LabelLabel", Pal.SCAB_DARK), Rect2(0, 44, 210, 20))
	_icon(n, &"icon_scar", Rect2(212, 4, 72, 64))
	_put(n, _ink("+%d" % int(summary.get("scars_total", 0)), &"LabelTimer", Pal.SCAB), Rect2(296, 0, LEFT_W - 296, 70))


## Saldo Blizn: `SCARS a > b` i pasek (część sprzed życia / przyrost – proporcje z liczb summary).
func _balance(n: Control) -> void:
	var b0 := int(summary.get("scars_before", 0))
	var b1 := int(summary.get("scars_after", 0))
	_put(n, _ink("%s  %d > %d" % [tr("HUD_SCARS"), b0, b1], &"LabelTitle"), Rect2(0, 0, LEFT_W, 28))
	n.draw.connect(func() -> void:
		var r := Rect2(0, 32, LEFT_W - 20, 16)
		n.draw_rect(r, Pal.VOID)
		var f := Rect2(r.position + Vector2(3, 3), r.size - Vector2(6, 6))
		var w0 := roundf(f.size.x * (float(b0) / float(b1) if b1 > 0 else 0.0))
		n.draw_rect(Rect2(f.position, Vector2(w0, f.size.y)), Pal.FLESH_DARK)
		if b1 > 0:
			n.draw_rect(Rect2(f.position + Vector2(w0, 0), Vector2(f.size.x - w0, f.size.y)), Pal.BLOOD))


# --- przyciski ---

func _buttons(page: Control) -> Array[CanvasItem]:
	_begin_btn = PlaqueButton.make(tr("UI_BEGIN_LIFE_FMT").format({"n": Meta.lives_played + 1}), Vector2(BEGIN_W, BTN_H),
		true)
	_begin_btn.name = "Begin"
	# M11 (Q-202): Pakt / wybór postaci
	_begin_btn.pressed.connect(func() -> void: GameAPI.decide({"id": "next_life"}))
	var tb := UiBits.hbox(16)
	tb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tl := UiBits.label(tr("UI_SCAR_TREE"), &"LabelPlaque", Pal.BONE_SHADE)
	tl.uppercase = true
	tb.add_child(tl)
	_spend = UiBits.label("", &"LabelLabel", Pal.BONE_SHADE)
	_spend.uppercase = true
	tb.add_child(_spend)
	_tree_btn = PlaqueButton.with_content(tb, BTN_H)
	_tree_btn.name = "ScarTree"
	_tree_btn.pressed.connect(func() -> void: GameAPI.decide({"id": "open_scar_tree"}))
	TutorialHint.tag(_tree_btn, "scar_tree_button")
	# M12 (Q-222 p. 9): MAIN MENU = akcja `main_menu`
	var mm := MenuBits.action_button(&"main_menu", "ACTION_MAIN_MENU", &"ButtonSecondary", {}, 0)
	mm.name = "MainMenu"
	mm.custom_minimum_size = Vector2(MENU_W, BTN_H)
	mm.seal = false
	mm.visible = mm.visible and ResourceLoader.exists("res://scenes/screens/menu/main_menu.tscn")
	ScreenFit.mark(mm, &"start", &"end")
	ScreenFit.mark(_tree_btn, &"end", &"end")
	ScreenFit.mark(_begin_btn, &"end", &"end")
	for b: PlaqueButton in [mm, _tree_btn, _begin_btn]:
		b.focus_mode = Control.FOCUS_NONE
		page.add_child(b)
	mm.size = mm.get_combined_minimum_size()
	mm.position = Vector2(MARGIN, 1080 - MARGIN - mm.size.y)
	# szerokość tabliczki rośnie z treścią (motyw i liczba Blizn dochodzą po wejściu do drzewa)
	tb.minimum_size_changed.connect(func() -> void: _place_buttons.call_deferred())
	_place_buttons()
	return [mm, _tree_btn, _begin_btn]


## Prawy dolny róg: `BEGIN LIFE` przy brzegu, na lewo od niego Drzewo Blizn (szerokość z treści – liczba Blizn).
func _place_buttons() -> void:
	if not is_inside_tree():
		return
	var ex := ScreenFit.extra(self)
	var x := 1920.0 - MARGIN
	for b: PlaqueButton in [_begin_btn, _tree_btn]:
		var sz := b.get_combined_minimum_size()
		sz.x = maxf(sz.x, b.needed_width())  # rozmiar min. bywa jeszcze sprzed zmiany treści
		x -= sz.x
		var r := Rect2(Vector2(x, 1080 - MARGIN - sz.y), sz)
		b.set_meta(ScreenFit.META_R, r)
		b.size = sz
		b.position = r.position + ex
		x -= BTN_GAP


func _sync_spend() -> void:
	if _spend != null:
		_spend.text = tr("UI_TO_SPEND_FMT").format({"n": Meta.scars})


# --- wejście: pominięcie animacji ---

func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and busy() and not _waiting:
		accept_event()
		_finish_all()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()  # koniec życia nie zamyka się Esc – tylko przyciski
	var k := e as InputEventKey
	if k != null and k.pressed and not k.echo and busy() and not _waiting \
			and k.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE]:
		get_viewport().set_input_as_handled()
		_finish_all()


## Animacja śmierci (D182): pełny ekran `ink`, taśma `demon_death_beam` (960×540 × display_scale 2 = 1920×1080,
## filtr liniowy), w klatce `hit_frame` wstrząs (ScreenFX.enabled – ustawienie wstrząsu i „Ogranicz ruch”) i dźwięk;
## po ostatniej klatce chwila postoju i `done`. Klik pomija. Nie liczy niczego – tylko obraz.
class DemonDeath:
	extends Control

	signal done

	var _anim := UiAnim.new()
	var _art := TextureRect.new()
	var _hit := false
	var _shake := -1
	var _hold := -1.0
	var _age := 0.0
	const MAX_S := 8.0

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		var base := ColorRect.new()
		base.color = Pal.INK
		base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		base.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(base)
		_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_art.anchor_left = 0.5
		_art.anchor_right = 0.5
		_art.anchor_top = 0.5
		_art.anchor_bottom = 0.5
		add_child(_art)
		_anim.target = _art
		add_child(_anim)
		var box := UiAssets.anim_box(LifeSummaryScreen.DEATH_ANIM, 1, UiAssets.display_scale(LifeSummaryScreen.DEATH_ANIM))
		if not UiAssets.show_in(_art, _anim, LifeSummaryScreen.DEATH_ANIM, box):
			_hold = 0.0
		_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_art.offset_left = -box.x / 2.0
		_art.offset_top = -box.y / 2.0
		_art.offset_right = box.x / 2.0
		_art.offset_bottom = box.y / 2.0
		_anim.finished.connect(func() -> void: _hold = LifeSummaryScreen.DEATH_HOLD_S)

	func _process(delta: float) -> void:
		_age += delta
		if _age >= MAX_S:  # bezpiecznik: kurtyna (STOP) nie zostaje nad ekranem, gdy taśma nie da `finished`
			_finish()
			return
		if not _hit and _anim.frame() >= _anim.hit_frame() and _anim.frame_count() > 0:
			_hit = true
			if AudioHub.instance != null:
				AudioHub.play(LifeSummaryScreen.DEATH_SOUND)
			if ScreenFX.enabled():
				_shake = 0
		if _shake >= 0:
			var sh: Array = LifeSummaryScreen.SHAKE
			position = sh[_shake]
			_shake += 1
			if _shake >= sh.size():
				_shake = -1
				position = Vector2.ZERO
		if _hold >= 0.0:
			_hold -= delta
			if _hold <= 0.0:
				_finish()

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			accept_event()
			_finish()

	func _finish() -> void:
		if is_queued_for_deletion():
			return
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		done.emit()
		queue_free()
