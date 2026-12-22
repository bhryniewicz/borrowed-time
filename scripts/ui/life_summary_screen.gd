# Ekran końca życia (podsumowanie) – raport ze zlecenia Undevil Inc. (poprawki wg uwag autora z 23.12.2026).
# Tło: `summary_bg_win` / `summary_bg_fail` wyłania się z czerni. Lewy górny róg: sztandar ZLECENIE ZAKOŃCZONE /
# ZLECENIE ZERWANE (jeden tekst niezależnie od powodu przegranej), poza tym lewa strona pusta. Prawa: druk raportu
# (SummarySheet) – paski firmy i premii pikselowe, cała reszta pismem maszynowym (DocFont): czas zlecenia nabijany od
# zera (przy rekordzie poziomu pieczątka REKORD), 4 liczniki, wiersze premii `summary.scar_rows` (bez ikon, z kropkami),
# suma i pole pieczątki – odcisk Undevil Inc. tylko po wygranej. Pod drukiem jeden przycisk (ArrowButton → `next_life`).
# Dane tylko z payloadu `life_settled` (= GameAPI.last_summary) – nic nie liczy.
# Wejście: czerń → tło → druk → przycisk. Gdy nad podsumowaniem stoi plansza odblokowania postaci, wejście czeka na
# jej zamknięcie. Klik / Enter / Esc / Spacja w trakcie – od razu gotowy ekran; tak samo „Ogranicz ruch” i otwarty
# krok samouczka. Na gotowym ekranie `ui_accept` = przycisk „dalej”.
class_name LifeSummaryScreen
extends Control

const ART_WIN := &"summary_bg_win"
const ART_FAIL := &"summary_bg_fail"
const ART_FADE_S := 0.6
const UI_FADE_S := 0.3
const MARGIN := 32
const SHEET_POS := Vector2(1080, 48)
const HEAD_ROW := Rect2(SummarySheet.TEXT_X, 23, SummarySheet.TEXT_W, 24)  # napisy na czerwonym pasku
const BONUS_ROW := Rect2(SummarySheet.TEXT_X, 249, SummarySheet.TEXT_W, 24)
const TIME_CAP_Y := 80.0  # linie pisma (dół liter)
const TIME_Y := 135.0
const BEST_Y := 100.0  # środek pieczątki rekordu; w poziomie – nad polem pieczątki firmy
const BEST_TILT := -5.0
const STAMP_TILT := -4.0
const STAMP_PAD := 10.0
const STATS_ICON := Rect2(0, 174, 46, 50)  # ikona licznika
const STATS_NUM_Y := 198.0
const STATS_CAP_Y := 226.0
const STATS_GAP := 10.0
const RULE_Y := 319.0  # pismo stoi na linijkach druku: pierwsza i co RULE_H
const RULE_H := 28.0
const ROWS_MAX := 6  # tyle wierszy co drugą linijkę; więcej – co linijkę
const TOTAL := Rect2(SummarySheet.TEXT_X, 652, 400, 150)
const TOTAL_CAP_Y := 690.0
const TOTAL_Y := 766.0
## Pismo: rozmiar, gruby odcisk
const T_CAP := [22, false]
const T_ROW := [26, false]
const T_NOTE := [20, false]
const T_AMOUNT := [28, true]
const T_STAT := [36, true]
const T_TIME := [54, true]
const T_BIG := [62, true]
## s na element raportu – cała kartka (z wygraną i rekordem) ok. 3 s
const SLOT_CAP_S := 0.12
const SLOT_TIME_S := 0.55
const SLOT_BEST_S := 0.26
const SLOT_STAT_S := 0.08
const SLOT_ROWS_S := 0.85  # wszystkie wiersze razem
const SLOT_ROW_MAX_S := 0.2
const SLOT_TOTAL_S := 0.16
const STAMP_WAIT_S := 0.06
const SHARES := &"icon_shares"  # waluta Akt przy RAZEM
const SHARES_BIG := Vector2(66, 66)
const DOTS := SummaryTypewriter.DOTS
const ROW_SUB := {"minutes": "UI_ROW_SUB_MINUTES"}
## [klucz, pole summary, ikona]
const STATS := [["UI_STAT_KILLED", "kills", &"icon_kill"], ["UI_STAT_SPARED", "spared", &"icon_soul"],
	["UI_STAT_SURVIVORS", "survivors", &"icon_helper"],
	["UI_STAT_MACHINES", "machines_built", &"cog_gear_normal_installed"]]

var summary: Dictionary = {}
var _art: TextureRect
var _art_tw: Tween
var _banner: ScreenBanner
var _sheet: SummarySheet
var _next_btn: ArrowButton
var _waiting := true  # wejście jeszcze nie ruszyło (plansza odblokowania nad ekranem)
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
	_art = TextureRect.new()
	_art.name = "Art"
	_art.texture = UiAssets.texture(ART_WIN if _won() else ART_FAIL, Vector2i(1920, 1080))
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_SCALE
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.size = Vector2(1920, 1080)
	_art.modulate.a = 0.0
	page.add_child(_art)
	_build_sheet(page)
	_banner = ScreenBanner.attach(page, "UI_SUMMARY_WON" if _won() else "UI_SUMMARY_LOST")
	_banner.modulate.a = 0.0
	_build_next(page)
	EventBus.screen_closed.connect(func(_p: Dictionary) -> void: _try_enter.call_deferred())
	EventBus.tutorial_shown.connect(func(_p: Dictionary) -> void: _finish_for_tutorial.call_deferred())
	_try_enter()
	ScreenFit.attach(page)  # Z01: projekt 1920×1080 na wyższym / szerszym ekranie (aspect=expand)


func _won() -> bool:
	return bool(summary.get("won", false))


## Wejście rusza, gdy nad ekranem nie stoi plansza odblokowania postaci: tło wyłania się z czerni, potem sztandar
## i raport.
func _try_enter() -> void:
	if not _waiting or not is_inside_tree() or _covered():
		return
	_waiting = false
	if Settings.reduce_motion or not GameAPI.tutorial_active().is_empty():
		_finish_all()
		return
	_art_tw = create_tween()
	_art_tw.tween_property(_art, "modulate:a", 1.0, ART_FADE_S)
	_art_tw.tween_callback(_sheet.play)
	_art_tw.tween_property(_banner, "modulate:a", 1.0, UI_FADE_S)


func _covered() -> bool:
	return GameAPI.between_screen == GameAPI.SCREEN_CHARACTER_UNLOCK


func busy() -> bool:
	return not _done


## Raport gotowy – pojawia się przycisk; do tej chwili nie łapie myszy, więc klik pomijający wejście w niego nie trafia.
func _on_report_done() -> void:
	_done = true
	_next_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	create_tween().tween_property(_next_btn, "modulate:a", 1.0, UI_FADE_S)


## Od razu gotowy ekran.
func _finish_all() -> void:
	if _art_tw != null:
		_art_tw.kill()
	_art.modulate.a = 1.0
	_banner.modulate.a = 1.0
	_next_btn.modulate.a = 1.0
	_sheet.finish()


func _finish_for_tutorial() -> void:
	if not _waiting and not _done and not GameAPI.tutorial_active().is_empty():
		_finish_all()


static func _mmss(s: float) -> String:
	var t := maxi(0, floori(s))
	return "%d:%02d" % [t / 60, t % 60]


# --- druk raportu ---

func _build_sheet(page: Control) -> void:
	var holder := Control.new()  # stoi w miejscu; ruch przesuwa kartkę w środku
	holder.name = "SheetHolder"
	holder.position = SHEET_POS
	holder.size = SummarySheet.SIZE
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ScreenFit.mark(holder, &"end", &"center")
	page.add_child(holder)
	_sheet = SummarySheet.new()
	_sheet.finished.connect(_on_report_done)
	holder.add_child(_sheet)
	var paper := _sheet.body()
	_put(paper, _ink(tr("UI_FORM_COMPANY"), &"LabelLabel", Pal.BONE), HEAD_ROW)
	var no := tr("UI_REPORT_NO_FMT").format({"circle": int(summary.get("circle", 1)),
		"level": int(summary.get("level", 1))})
	_put(paper, _ink(no, &"LabelLabel", Pal.BONE_SHADE), HEAD_ROW, HORIZONTAL_ALIGNMENT_RIGHT)
	var rows: Array = summary.get("scar_rows", [])
	_put(paper, _ink(tr("UI_SUMMARY_BONUS"), &"LabelLabel", Pal.BONE), BONUS_ROW)
	_put(paper, _ink(tr("UI_SOURCES_FMT").format({"n": rows.size()}), &"LabelLabel", Pal.BONE_SHADE), BONUS_ROW,
		HORIZONTAL_ALIGNMENT_RIGHT)
	_time()
	_stats()
	var step := 2 if rows.size() <= ROWS_MAX else 1
	var first := 1 if rows.size() < ROWS_MAX else 0
	for i in rows.size():
		_row(RULE_Y + RULE_H * (first + i * step), rows[i], minf(SLOT_ROW_MAX_S, SLOT_ROWS_S / rows.size()))
	_total()
	if _won():
		_sheet.add_stamp(LevelPaper.stamp(SummarySheet.FIELD.grow(-STAMP_PAD), STAMP_TILT), STAMP_WAIT_S, 0.0)
	# samouczek modalny (D250): stałe pola
	_zone(Rect2(SummarySheet.BAND_X, BONUS_ROW.position.y - 4, SummarySheet.SIZE.x - 2.0 * SummarySheet.BAND_X,
		RULE_Y + RULE_H * (ROWS_MAX * 2 - 1) + 6 - BONUS_ROW.position.y), ["summary_scars", "scars"])
	_zone(TOTAL.grow(6), ["summary_score"])


func _zone(r: Rect2, tags: Array) -> void:
	var z := Control.new()
	z.position = r.position
	z.size = r.size
	z.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.body().add_child(z)
	for t: String in tags:
		TutorialHint.tag(z, t)


## Napis tuszem (bez cienia); Silkscreen wielkimi literami.
func _ink(text: String, style: StringName, col := Pal.VOID) -> Label:
	var l := UiBits.label(text, style, col)
	l.uppercase = style != &"LabelBody"
	CharBits.text_shadow(l, Color(Pal.INK, 0.0), 0)
	return l


func _put(n: Control, l: Label, r: Rect2, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	n.add_child(l)
	l.position = r.position
	l.size = r.size


func _icon(id: StringName, box: Rect2) -> void:
	var t := UiAssets.boxed(id, box.size)
	t.position = (box.position + (box.size - t.size) * 0.5).round()
	_sheet.body().add_child(t)
	_sheet.mark(t)


## Pismo maszynowe na kartce: `x` – lewa (lub prawa, gdy `right`) krawędź, `base` – linia pisma, `st` – styl T_*.
func _typed(text: String, st: Array, x: float, base: float, col := Pal.INK, right := false) -> Label:
	var l := _ink(text, &"LabelBody", col)
	var px := int(st[0])
	var f := DocFont.apply(l, px, bool(st[1]))
	var w := ceilf(f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	l.size = Vector2(w, 0)
	l.position = Vector2(x - w if right else x, base - roundf(f.get_ascent(px)))
	_sheet.body().add_child(l)
	return l


## Czas zlecenia od zera; rekord czasu poziomu (`new_best_time`) → pieczątka REKORD.
func _time() -> void:
	_sheet.type([_typed(tr("UI_SUMMARY_TIME"), T_CAP, SummarySheet.TEXT_X, TIME_CAP_Y, Pal.SCAB)], SLOT_CAP_S)
	_sheet.count(_typed("", T_TIME, SummarySheet.TEXT_X, TIME_Y), float(summary.get("time_s", 0.0)), _mmss, SLOT_TIME_S)
	if not _won() or not bool(summary.get("new_best_time", false)):
		return
	var tex := UiAssets.texture(&"record_stamp_pl" if TranslationServer.get_locale().begins_with("pl")
		else &"record_stamp_en")
	var px := tex.get_size()
	var st := LevelPaper.art(tex, Rect2((Vector2(SummarySheet.FIELD.get_center().x, BEST_Y) - px * 0.5).round(), px))
	st.name = "RecordStamp"
	st.pivot_offset = px * 0.5
	st.rotation_degrees = BEST_TILT
	_sheet.add_stamp(st, STAMP_WAIT_S, SLOT_BEST_S)


## Liczniki od marginesu do marginesu, odstępy równe.
func _stats() -> void:
	var widths: Array[float] = []
	var free := SummarySheet.TEXT_W
	var f: Font = DocFont.REGULAR
	for s: Array in STATS:
		var num_w := DocFont.BOLD.get_string_size(_stat(s), HORIZONTAL_ALIGNMENT_LEFT, -1, int(T_STAT[0])).x
		var cap_w := f.get_string_size(tr(s[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(T_CAP[0])).x
		widths.append(STATS_ICON.size.x + STATS_GAP + ceilf(maxf(num_w, cap_w)))
		free -= widths[-1]
	var x := SummarySheet.TEXT_X
	for i in STATS.size():
		var s: Array = STATS[i]
		_icon(s[2], Rect2(STATS_ICON.position + Vector2(x, 0), STATS_ICON.size))
		var tx := x + STATS_ICON.size.x + STATS_GAP
		_sheet.type([_typed(_stat(s), T_STAT, tx, STATS_NUM_Y), _typed(tr(s[0]), T_CAP, tx, STATS_CAP_Y, Pal.SCAB)],
			SLOT_STAT_S)
		x = floorf(x + widths[i] + free / (STATS.size() - 1))


func _stat(s: Array) -> String:
	return str(int(summary.get(s[1], 0)))


## Wiersz premii na linijce druku: opis (+ drobny podpis obok), kropki, kwota.
func _row(base: float, r: Dictionary, slot_s: float) -> void:
	var args: Dictionary = {}
	for k: String in (r.get("args", {}) as Dictionary):
		var a: Variant = r["args"][k]
		args[k] = int(a) if a is float and is_equal_approx(a, roundf(a)) else a  # 1.0 → „1”
	var end := SummarySheet.TEXT_X + SummarySheet.TEXT_W
	var text := _typed(tr(str(r.get("label_key", ""))).format(args), T_ROW, SummarySheet.TEXT_X, base)
	var amount := _typed("+" + str(int(r.get("scars", 0))), T_AMOUNT, end, base, Pal.INK, true)
	var labels: Array[Label] = [text]
	var from := text.position.x + text.size.x
	var id := str(r.get("id", ""))
	if ROW_SUB.has(id):
		var note := _typed(tr(ROW_SUB[id]), T_NOTE, from + 14.0, base, Pal.SCAB)
		labels.append(note)
		from = note.position.x + note.size.x
	# kropki w jednej siatce liczonej od prawego marginesu, żeby stały równo we wszystkich wierszach
	var step := DocFont.REGULAR.get_string_size(DOTS.repeat(10), HORIZONTAL_ALIGNMENT_LEFT, -1, int(T_NOTE[0])).x / 10.0
	var skip := ceilf((amount.size.x + 4.0) / step)
	var n := floori((end - from - 10.0) / step - skip)
	if n > 1:
		labels.append(_typed(DOTS.repeat(n), T_NOTE, end - (skip + n) * step, base, Pal.SCAB_DARK))
	labels.append(amount)
	_sheet.type(labels, slot_s)


func _total() -> void:
	var num := _typed("+" + str(int(summary.get("scars_total", 0))), T_BIG, SummarySheet.TEXT_X, TOTAL_Y)
	_sheet.type([_typed(tr("UI_TOTAL"), T_ROW, SummarySheet.TEXT_X, TOTAL_CAP_Y, Pal.SCAB), num], SLOT_TOTAL_S)
	_icon(SHARES, Rect2(Vector2(num.position.x + num.size.x + 14.0, TOTAL_Y - 54.0), SHARES_BIG))


# --- przycisk „dalej” ---

func _build_next(page: Control) -> void:
	_next_btn = ArrowButton.forward()
	_next_btn.default_action = true
	_next_btn.focus_mode = Control.FOCUS_NONE  # jedyny przycisk – `ui_accept` obsługuje ekran
	_next_btn.pressed.connect(func() -> void: GameAPI.decide({"id": "next_life"}))
	_next_btn.position = Vector2(1920 - MARGIN, 1080 - MARGIN) - _next_btn.size
	_next_btn.modulate.a = 0.0  # niewidoczny, ale na miejscu – cel samouczka ma prostokąt
	_next_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	TutorialHint.tag(_next_btn, "scar_tree_button")  # krok samouczka wskazywał usunięty przycisk Drzewa Blizn
	ScreenFit.mark(_next_btn, &"end", &"end")
	page.add_child(_next_btn)


# --- wejście: pominięcie animacji; gotowy ekran: dalej ---

func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and busy() and not _waiting:
		accept_event()
		_finish_all()


func _unhandled_input(e: InputEvent) -> void:
	var accept := e.is_action_pressed(&"ui_accept")
	var cancel := e.is_action_pressed(&"ui_cancel")
	if cancel:
		get_viewport().set_input_as_handled()  # koniec życia nie zamyka się Esc – tylko przycisk
	if _waiting or _covered() or not (accept or cancel):
		return
	get_viewport().set_input_as_handled()
	if busy():
		_finish_all()
	elif accept and GameAPI.tutorial_active().is_empty():
		_next_btn.activate()
