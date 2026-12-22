# Ekran końca życia (podsumowanie) – raport ze zlecenia Undevil Inc. (przebudowa wg uwag autora z 22.12.2026).
# Tło: `summary_bg_win` / `summary_bg_fail` (TYMCZASOWE; docelowo ilustracja dyrektora działu) wyłania się z czerni.
# Lewy górny róg: sztandar ZLECENIE ZAKOŃCZONE / ZLECENIE ZERWANE (jeden tekst niezależnie od powodu przegranej), poza
# tym lewa strona pusta. Prawa: druk raportu (SummarySheet) – pasek firmy z `RAPORT <Krąg>-<poziom>`, czas zlecenia
# (przy rekordzie poziomu pieczątka BEST), 4 liczniki, pasek premii z wierszami `summary.scar_rows`, suma i pole
# pieczątki – odcisk Undevil Inc. tylko po wygranej. Pod drukiem jeden przycisk „dalej” (NextButton → `next_life`).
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
const HEAD_ROW := Rect2(60, 23, 710, 24)  # napisy na czerwonym pasku
const TIME_CAP := Rect2(60, 58, 400, 20)
const TIME_NUM := Rect2(60, 76, 710, 66)
const BEST_X := 340.0  # lewa krawędź pieczątki rekordu
const BEST_Y := 101.0  # jej środek w pionie
const BEST_TILT := -5.0
const STAMP_TILT := -4.0
const STAMP_PAD := 10.0
const STATS_Y := 156.0
const STATS_H := 84.0
const STATS_X: Array[float] = [0.0, 170.0, 376.0, 548.0, 710.0]  # kolumny wg długości podpisów
const BONUS_ROW := Rect2(60, 249, 710, 24)
const ROWS_Y := 296.0
const ROW_H := 56.0  # dwie linijki druku
const ROWS_MAX := 6
const TOTAL := Rect2(60, 652, 400, 150)
## s do następnego elementu raportu
const SLOT_TIME_S := 0.5
const SLOT_BEST_S := 0.25
const SLOT_STAT_S := 0.14
const SLOT_ROW_S := 0.22
const SLOT_TOTAL_S := 0.55
## id wiersza → ikona źródła
const ROW_ICON := {
	"minutes": &"ui_hourglass_small", "found": &"icon_key",
	"first_survivor": &"icon_helper", "no_wrong_currency": &"icon_soul", "three_machines": &"icon_slot",
}
const SHARES := &"icon_shares"  # waluta Akt: pasek PREMIA i RAZEM
const SHARES_BAR := Vector2(22, 22)
const SHARES_BIG := Vector2(66, 66)
const ROW_ICON_OTHER := &"icon_kill"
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
var _next_btn: NextButton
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
	var bonus := _ink(tr("UI_SUMMARY_BONUS"), &"LabelLabel", Pal.BONE)
	_put(paper, bonus, BONUS_ROW)
	_icon(paper, SHARES, Rect2(BONUS_ROW.position + Vector2(bonus.get_minimum_size().x + 10.0, 1), SHARES_BAR))
	_put(paper, _ink(tr("UI_SOURCES_FMT").format({"n": rows.size()}), &"LabelLabel", Pal.BONE_SHADE), BONUS_ROW,
		HORIZONTAL_ALIGNMENT_RIGHT)
	_time()
	_stats()
	var rh := minf(ROW_H, floorf(ROW_H * ROWS_MAX / maxf(1.0, float(rows.size()))))
	for i in rows.size():
		_row(Rect2(SummarySheet.TEXT_X, ROWS_Y + rh * i, SummarySheet.TEXT_W, rh), rows[i])
	_total()
	if _won():
		_sheet.add_stamp(LevelPaper.stamp(SummarySheet.FIELD.grow(-STAMP_PAD), STAMP_TILT), 0.0)
	# samouczek modalny (D250): stałe pola (linie skalują się w trakcie wbijania)
	_zone(Rect2(SummarySheet.TEXT_X - 10, BONUS_ROW.position.y - 4, SummarySheet.TEXT_W + 20,
		ROWS_Y + ROW_H * ROWS_MAX - BONUS_ROW.position.y + 4), ["summary_scars", "scars"])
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


func _icon(n: Control, id: StringName, box: Rect2) -> void:
	var t := UiAssets.boxed(id, box.size)
	n.add_child(t)
	t.position = (box.position + (box.size - t.size) * 0.5).round()


## Czas zlecenia; rekord czasu poziomu (`new_best_time`) → pieczątka BEST.
func _time() -> void:
	var n := _sheet.add_line(Rect2(TIME_NUM.position.x, TIME_CAP.position.y, TIME_NUM.size.x,
		TIME_NUM.end.y - TIME_CAP.position.y), SLOT_TIME_S)
	_put(n, _ink(tr("UI_SUMMARY_TIME"), &"LabelLabel", Pal.SCAB), Rect2(Vector2.ZERO, TIME_CAP.size))
	var num := _ink("", &"LabelTimer")
	_put(n, num, Rect2(Vector2(0, TIME_NUM.position.y - TIME_CAP.position.y), TIME_NUM.size))
	_sheet.count(num, float(summary.get("time_s", 0.0)), _mmss)
	if not _won() or not bool(summary.get("new_best_time", false)):
		return
	var tex := UiAssets.texture(&"record_stamp_pl" if TranslationServer.get_locale().begins_with("pl")
		else &"record_stamp_en")
	var px := tex.get_size()
	var st := LevelPaper.art(tex, Rect2(BEST_X, BEST_Y - px.y * 0.5, px.x, px.y))
	st.name = "RecordStamp"
	st.pivot_offset = px * 0.5
	st.rotation_degrees = BEST_TILT
	_sheet.add_stamp(st, SLOT_BEST_S)


func _stats() -> void:
	for i in STATS.size():
		var s: Array = STATS[i]
		var cw := STATS_X[i + 1] - STATS_X[i]
		var n := _sheet.add_line(Rect2(SummarySheet.TEXT_X + STATS_X[i], STATS_Y, cw, STATS_H), SLOT_STAT_S)
		_icon(n, s[2], Rect2(0, 16, 46, 50))
		var num := _ink("", &"LabelPlaque")
		_put(n, num, Rect2(54, 10, cw - 54, 38))
		_put(n, _ink(tr(s[0]), &"LabelLabel", Pal.SCAB), Rect2(54, 50, cw - 54, 20))
		_sheet.count(num, float(summary.get(s[1], 0)), _whole.bind(""))


static func _whole(v: float, prefix: String) -> String:
	return prefix + str(roundi(v))


## Wiersz premii: ikona, opis (+ podpis), kropki, liczba.
func _row(at: Rect2, r: Dictionary) -> void:
	var n := _sheet.add_line(at, SLOT_ROW_S)
	var id := str(r.get("id", ""))
	var h := at.size.y
	var ic := minf(46.0, h - 6.0)
	_icon(n, ROW_ICON.get(id, ROW_ICON_OTHER), Rect2(0, floorf((h - ic) * 0.5), 46, ic))
	var args: Dictionary = {}
	for k: String in (r.get("args", {}) as Dictionary):
		var a: Variant = r["args"][k]
		args[k] = int(a) if a is float and is_equal_approx(a, roundf(a)) else a  # 1.0 → „1”
	var two := ROW_SUB.has(id) and h >= ROW_H
	var l := _ink(tr(str(r.get("label_key", ""))).format(args), &"LabelBody")
	_put(n, l, Rect2(60, 4 if two else 0, at.size.x - 190, 28 if two else h))
	if two:
		_put(n, _ink(tr(ROW_SUB[id]), &"LabelLabel", Pal.SCAB), Rect2(60, 32, at.size.x - 190, 20))
	var value := float(r.get("scars", 0))
	var num := _ink("", &"LabelPlaque")
	_put(n, num, Rect2(at.size.x - 130, 0, 122, h), HORIZONTAL_ALIGNMENT_RIGHT)
	_sheet.count(num, value, _whole.bind("+"))
	var y := 22.0 if two else floorf(h * 0.5) + 4.0
	n.draw.connect(func() -> void:
		var num_w := num.get_theme_font(&"font").get_string_size(_whole(value, "+"), HORIZONTAL_ALIGNMENT_LEFT, -1,
			num.get_theme_font_size(&"font_size")).x
		var x1 := at.size.x - 8.0 - num_w - 14.0
		var x := ceilf((60.0 + l.get_minimum_size().x + 14.0) / 12.0) * 12.0  # kropki w jednej siatce we wszystkich wierszach
		while x < x1:
			n.draw_rect(Rect2(x, y, 3, 3), Pal.SCAB_DARK)
			x += 12.0)


func _total() -> void:
	var n := _sheet.add_line(TOTAL, SLOT_TOTAL_S)
	_put(n, _ink(tr("UI_TOTAL"), &"LabelTitle", Pal.SCAB), Rect2(0, 22, TOTAL.size.x, 30))
	var num := _ink("", &"LabelTimer")
	_put(n, num, Rect2(0, 54, TOTAL.size.x, 70))
	var total := float(summary.get("scars_total", 0))
	_sheet.count(num, total, _whole.bind("+"))
	var w := num.get_theme_font(&"font").get_string_size(_whole(total, "+"), HORIZONTAL_ALIGNMENT_LEFT, -1,
		num.get_theme_font_size(&"font_size")).x
	_icon(n, SHARES, Rect2(Vector2(w + 14.0, 56), SHARES_BIG))


# --- przycisk „dalej” ---

func _build_next(page: Control) -> void:
	_next_btn = NextButton.create()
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
