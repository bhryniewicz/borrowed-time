# Ekran końca życia (podsumowanie) – raport ze zlecenia Undevil Inc. (poprawki wg uwag autora z 23.12.2026).
# Tło: `summary_bg_win` / `summary_bg_fail` wyłania się z czerni. Lewy górny róg: sztandar wyniku (`_banner_key`)
# – ZLECENIE ZAKOŃCZONE / NIEZAKOŃCZONE (boss 5. piętra padł, śmierć niżej; premia i pieczątka jak po wygranej) /
# NIEUDANE (przegrane do końca) / ZERWANE (porzucone), pod nim pusto. Prawa: druk raportu
# (SummarySheet) – pasek firmy `R-<Krąg>-<poziom>` pikselowy, reszta pismem druków poziomów (DocFont):
# w jednym rzędzie czas zlecenia (nabijany od zera), wyczyszczone demony i Maszyny (ikona, liczba, podpis), pod kreską
# od razu wiersze premii `summary.scar_rows` (bez ikon, z kropkami; stały odstęp), na dole suma
# i pole pieczątki – odcisk Undevil Inc. po wygranej, skreślenie po przegranej. Zlecenie porzucone: też skreślenie
# i liczniki, ale bez Udziałów i bez
# oferty premii (autor 24.12.2026). Gdy oferta trwa, pod wierszami premii stoją dwa pola, a pole pieczątki przy RAZEM
# znika: BIORĘ podbija znak firmy, także po przegranej, a rzut monetą – swój wynik (SummaryGambleDrum). Druk ma całą
# wysokość ekranu, a w jego stopce stoi jedyny przycisk, sama strzałka (ArrowButton →
# `open_share_track`: Udziały, potem wybór Kręgu); do końca oferty przygaszony i nieczynny. Dane tylko z payloadu
# `life_settled` (= GameAPI.last_summary) – nic nie liczy. Wejście: czerń → tło → druk → przycisk. Gdy nad
# podsumowaniem stoi plansza odblokowania postaci, wejście czeka na jej zamknięcie. Klik / Enter / Esc / Spacja w
# trakcie – od razu gotowy ekran; tak samo „Ogranicz ruch”. Na gotowym ekranie `ui_accept` = przycisk „dalej”.
# Nad RAZEM, między dwiema kreskami, sekcja ODBLOKOWANO (`summary.unlocked_items`): same nazwy, tylko gdy jest
# co wypisać. RAZEM stoi na `TOTAL_MIN_Y`, a zjeżdża niżej dopiero, gdy wiersze, oferta i ODBLOKOWANO nie mieszczą się
# wyżej (`_lay_out`); przy ofercie miejsce na ODBLOKOWANO jest zostawione od razu, bo po decyzji
# o premii lista jest czytana jeszcze raz. Za pierwszym odblokowaniem niższych pięter w całej grze
# (`summary.floors_news`), gdy raport jest gotowy, dzwoni pani z Kadr (summary_hr_call.gd).
class_name LifeSummaryScreen
extends Control

const ART_WIN := &"summary_bg_win"
const ART_FAIL := &"summary_bg_fail"
const ART_FADE_S := 0.6
const UI_FADE_S := 0.3
const SHEET_POS := Vector2(1080, 28)  # odstęp od góry i dołu jak druk Działu Umów
const HEAD_ROW := Rect2(SummarySheet.TEXT_X, 23, SummarySheet.TEXT_W, 24)  # napisy na czerwonym pasku
const STAMP_TILT := -4.0
const STAMP_PAD := 10.0
## Pole pieczątki po przegranej: `torn` – odcisk skreślenia (gra, autor 24.12.2026); próbki z sondy
## (`--fail-stamp=`): `none` – puste, `void` – pole przekreślone piórem i podpis maszynowy.
const FAIL_STAMPS: Array[StringName] = [&"none", &"torn", &"void"]
const VOID_STROKES := &"report_void_strokes"
const VOID_BASE_Y := 137.0  # linia podpisu od góry pola, nad jego dolną kreską
const STATS_ICON := Rect2(0, 79, 58, 58)  # ikona kategorii; rząd w połowie między paskiem a kreską druku
const STATS_NUM_Y := 115.0  # linie pisma (dół liter)
const STATS_CAP_Y := 140.0
const STATS_GAP := 10.0
const ROWS_Y := 176.0  # wiersze premii zaraz pod kreską druku
const ROW_PITCH := 44.0  # stały odstęp wierszy
const ROWS_MAX := 6  # przy większej liczbie wiersze zagęszczają się w tym samym miejscu
const GAMBLE_GAP := 18.0  # wiersze – pola oferty
const SECTION_GAP := 14.0  # pola oferty – kreska pod nimi
## RAZEM: najwyższe położenie kreski nad nim, a od niej linie pisma i kreska pod spodem
const TOTAL_MIN_Y := 640.0
const TOTAL_CAP := 46.0
const TOTAL_NUM := 122.0
const TOTAL_H := 170.0
const TOTAL_END_MAX := 898.0  # przy pełnym druku dolna kreska staje tu, nad strzałką
## ODBLOKOWANO, od swojej kreski
const UNLOCK_H := 136.0
const UNLOCK_CAP := 36.0
const UNLOCK_BOX := Rect2(SummarySheet.TEXT_X, 61, SummarySheet.TEXT_W, 72)
const UNLOCK_SEP := "  ·  "
const REASON_Y := 976.0
const NEXT_MID := Vector2(738, 946)  # środek przycisku „dalej” w stopce
const NEXT_WAIT_A := 0.35  # przycisk, gdy premia czeka na decyzję
## Pismo: rozmiar, gruby odcisk
const T_LABEL := [26, true]  # RAZEM i ODBLOKOWANO
const T_CAP := [20, false]
const T_ROW := [23, false]
const T_NOTE := [18, false]
const T_DOTS := [20, false]
const T_AMOUNT := [28, true]
const T_STAT := [42, true]
const T_BIG := [58, true]
const T_UNLOCK := [28, false]
const UNLOCK_MIN_PX := 18
## s na element raportu – cała kartka (z wygraną) ok. 3 s
const SLOT_TIME_S := 0.55
const SLOT_STAT_S := 0.08
const SLOT_ROWS_S := 0.85  # wszystkie wiersze razem
const SLOT_ROW_MAX_S := 0.2
const SLOT_TOTAL_S := 0.16
const STAMP_WAIT_S := 0.06
const HrCall := preload("res://scripts/ui/summary_hr_call.gd")
const SHARES := &"icon_shares"  # waluta Akt przy RAZEM
const SHARES_BIG := Vector2(66, 66)
const DOTS := SummaryTypewriter.DOTS
const ROW_SUB := {"minutes": "UI_ROW_SUB_MINUTES"}
## [klucz podpisu, pole summary, ikona]
const TIME_FIELD := "time_s"
const STATS := [["UI_SUMMARY_TIME", TIME_FIELD, &"form_time_icon"],
	["UI_STAT_CLEANED", "cleared_total", &"form_clean_icon"],
	["UI_STAT_MACHINES", "machines_total", &"form_machine_icon"]]

## Oferta „wszystko albo nic” za premię – gdy trwa (`summary.gamble.state` = open, ShareGambleSystem); wybór i wynik
## przez akcję `gamble_shares`: pola na raporcie i rzut monetą (SummaryGambleDrum).
const COINS := 9  # udziały lecące z pieczątki do RAZEM
const COIN_PX := Vector2(40, 40)
const COIN_S := 0.42
const COIN_GAP_S := 0.045
const STRIKE_S := 0.16

static var fail_stamp := &"torn"
static var mock_gamble := Callable()  # (stake) -> {accepted, won} – sonda rozstrzyga zamiast logiki

var summary: Dictionary = {}
var _art: TextureRect
var _art_tw: Tween
var _banner: ScreenBanner
var _sheet: SummarySheet
var _gamble: SummaryGamble
var _call: HrCall  # tylko przy pierwszym odblokowaniu w całej grze
var _total_y := TOTAL_MIN_Y  # kreska nad RAZEM
var _total_num: Label
var _total_icon: Control
var _unlocks: Label  # sekcja ODBLOKOWANO; null = nic nowego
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
	_banner = ScreenBanner.attach(page, _banner_key())
	_banner.modulate.a = 0.0
	EventBus.screen_closed.connect(func(_p: Dictionary) -> void: _try_enter.call_deferred())
	if BossEndStamp.playing != null:  # stempel po ostatnim bossie gra nad raportem
		BossEndStamp.playing.finished.connect(_try_enter)
	_try_enter()
	ScreenFit.attach(page)  # Z01: projekt 1920×1080 na wyższym / szerszym ekranie (aspect=expand)


func _won() -> bool:
	return bool(summary.get("won", false))


func _abandoned() -> bool:
	return str(summary.get("outcome", "")) == LevelSystem.OUTCOME_ABANDONED


func _unfinished() -> bool:
	return str(summary.get("outcome", "")) == LevelSystem.OUTCOME_UNFINISHED


## Cztery wyniki – cztery sztandary (`summary.outcome`).
func _banner_key() -> String:
	if _unfinished():
		return "UI_SUMMARY_UNFINISHED"
	if _won():
		return "UI_SUMMARY_WON"
	return "UI_SUMMARY_ABANDONED" if _abandoned() else "UI_SUMMARY_LOST"


## Wejście rusza, gdy nad ekranem nie stoi plansza odblokowania postaci: tło wyłania się z czerni, potem sztandar
## i raport. Tak samo czeka na stempel pokonanego bossa (BossEndStamp).
func _try_enter() -> void:
	if not _waiting or not is_inside_tree() or _covered():
		return
	_waiting = false
	if Settings.reduce_motion:
		_finish_all()
		return
	_art_tw = create_tween()
	_art_tw.tween_property(_art, "modulate:a", 1.0, ART_FADE_S)
	_art_tw.tween_callback(_sheet.play)
	_art_tw.tween_property(_banner, "modulate:a", 1.0, UI_FADE_S)


func _covered() -> bool:
	return GameAPI.between_screen == GameAPI.SCREEN_CHARACTER_UNLOCK or BossEndStamp.playing != null


func busy() -> bool:
	return not _done


## Raport gotowy – pojawia się przycisk; do tej chwili nie łapie myszy, więc klik pomijający wejście w niego nie trafia.
func _on_report_done() -> void:
	_done = true
	if _gamble != null and _gamble.pending():
		_gamble.open()
		create_tween().tween_property(_next_btn, "modulate:a", NEXT_WAIT_A, UI_FADE_S)
		return
	_show_next()


## Przy telefonie z Kadr strzałka czeka, aż gracz odłoży słuchawkę.
func _show_next() -> void:
	if _call != null and not _call.done():
		create_tween().tween_property(_next_btn, "modulate:a", NEXT_WAIT_A, UI_FADE_S)
		_call.ring()
		return
	_next_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	create_tween().tween_property(_next_btn, "modulate:a", 1.0, UI_FADE_S)


## Od razu gotowy ekran.
func _finish_all() -> void:
	if _art_tw != null:
		_art_tw.kill()
	_art.modulate.a = 1.0
	_banner.modulate.a = 1.0
	if _gamble == null and _call == null:
		_next_btn.modulate.a = 1.0
	_sheet.finish()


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
	var drum := str(_offer().get("state", "")) == ShareGambleSystem.STATE_OPEN
	page.add_child(holder)
	if bool(summary.get("floors_news", false)):
		_call = HrCall.new()
		_call.hung_up.connect(_show_next)
		page.add_child(_call)
	_sheet = SummarySheet.new(_won())
	_sheet.finished.connect(_on_report_done)
	holder.add_child(_sheet)
	var paper := _sheet.body()
	_put(paper, _ink(tr("UI_FORM_COMPANY"), &"LabelLabel", Pal.BONE), HEAD_ROW)
	var no := tr("UI_REPORT_NO_FMT").format({"circle": int(summary.get("circle", 1)),
		"level": int(summary.get("level", 1))})
	_put(paper, _ink(no, &"LabelLabel", Pal.BONE), HEAD_ROW, HORIZONTAL_ALIGNMENT_RIGHT)
	var rows: Array = (summary.get("scar_rows", []) as Array).filter(func(r: Dictionary) -> bool:
		return str(r.get("id", "")) != "difficulty" or CharBits.levels_visible())
	_stats()
	var pitch := minf(ROW_PITCH, floorf(ROW_PITCH * ROWS_MAX / maxf(rows.size(), 1.0)))
	for i in rows.size():
		_row(ROWS_Y + roundf(pitch * (i + 0.72)), rows[i], minf(SLOT_ROW_MAX_S, SLOT_ROWS_S / rows.size()))
	var rows_end := ROWS_Y + pitch * rows.size()
	_lay_out(rows_end, drum)
	_unlocked()
	_total()
	_reason()
	_build_next()
	if drum:
		_use_gamble(SummaryGambleDrum.new(_offer(), _decider(), self, _sheet, rows_end + GAMBLE_GAP))
		paper.add_child(_gamble)
	elif _won():
		_sheet.add_stamp(LevelPaper.stamp(_sheet.field().grow(-STAMP_PAD), STAMP_TILT), STAMP_WAIT_S, 0.0)
	elif fail_stamp == &"torn":
		var torn := LevelPaper.stamp(_sheet.field().grow(-STAMP_PAD), STAMP_TILT, &"stamp_denied")
		torn.name = "TornStamp"
		_sheet.add_stamp(torn, STAMP_WAIT_S, 0.0)
	elif fail_stamp == &"void":
		_void_field()


## Miejsce RAZEM pod wszystkim, co stoi wyżej: kreski, pole pieczątki.
func _lay_out(rows_end: float, drum: bool) -> void:
	var end := rows_end
	if drum:
		end += GAMBLE_GAP + SummaryGambleDrum.BOX.y + SECTION_GAP
	if drum or not (summary.get("unlocked_items", []) as Array).is_empty():
		end += UNLOCK_H
	_total_y = maxf(TOTAL_MIN_Y, end)
	_sheet.rule(_total_y)
	_sheet.rule(minf(_total_y + TOTAL_H, TOTAL_END_MAX))
	_sheet.place_field(_total_y)


## Napis tuszem (bez cienia); BT Elite wielkimi literami.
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


func _icon(id: StringName, box: Rect2) -> Control:
	var t := UiAssets.boxed(id, box.size)
	t.position = (box.position + (box.size - t.size) * 0.5).round()
	_sheet.body().add_child(t)
	_sheet.mark(t)
	return t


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


## Nad RAZEM, pod własną kreską: tytuł i nazwy po kolei (`summary.unlocked_items`), bez opisów.
func _unlocked() -> void:
	var names: PackedStringArray = []
	for it: Dictionary in summary.get("unlocked_items", []):
		names.append(_calm(tr(str(it["name_key"])).format(it.get("args", {}))))
	if names.is_empty():
		return
	var labels: Array[Label] = []
	var top := _total_y - UNLOCK_H
	if _unlocks == null:
		_sheet.rule(top)
		labels.append(_typed(tr("UI_SUMMARY_UNLOCKED"), T_LABEL, SummarySheet.TEXT_X, top + UNLOCK_CAP))
		_unlocks = _ink("", &"LabelBody", Pal.SCAB)
		_unlocks.name = "Unlocks"
		_unlocks.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		_unlocks.size = UNLOCK_BOX.size  # szerokość przed zawijaniem, inaczej etykieta rośnie w dół
		_unlocks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_sheet.body().add_child(_unlocks)
		labels.append(_unlocks)
	_unlocks.text = UNLOCK_SEP.join(names)
	var px := int(T_UNLOCK[0])
	var f := DocFont.apply(_unlocks, px, bool(T_UNLOCK[1]))
	while px > UNLOCK_MIN_PX and f.get_multiline_string_size(_unlocks.text, HORIZONTAL_ALIGNMENT_LEFT,
			UNLOCK_BOX.size.x, px).y > UNLOCK_BOX.size.y:
		px -= 1
	DocFont.apply(_unlocks, px, bool(T_UNLOCK[1]))
	_unlocks.position = UNLOCK_BOX.position + Vector2(0, top)
	_unlocks.size = UNLOCK_BOX.size
	if not labels.is_empty():
		_sheet.type(labels, SLOT_TOTAL_S)


## Nazwy postaci są w danych wielkimi literami, piętra i Maszyny nie – na liście wszystkie zwykłym pismem.
static func _calm(s: String) -> String:
	return s.left(1) + s.substr(1).to_lower() if s == s.to_upper() else s


## Decyzja o premii przesuwa kurs Udziałów, więc logika liczy odblokowania od nowa.
func _refresh_unlocks() -> void:
	if not mock_gamble.is_valid():
		summary["unlocked_items"] = GameAPI.last_summary.get("unlocked_items", [])
	_unlocked()
	_sheet.finish_writing()


## Powód przegranej w stopce – tylko gdy ma nazwę (`WHY_<powód>`, np. „Maszyny zniszczone”).
func _reason() -> void:
	var key := "WHY_%s" % str(summary.get("reason", "")).to_upper()
	if _won() and not _unfinished() or _abandoned() or tr(key) == key:
		return
	_sheet.type([_typed(tr("UI_SUMMARY_REASON_FMT").format({"reason": tr(key)}), T_ROW, SummarySheet.TEXT_X, REASON_Y,
		Pal.SCAB)], SLOT_STAT_S)


## Pole pieczątki skreślone piórem, w dole podpis maszynowy.
func _void_field() -> void:
	var f := _sheet.field()
	var tex := UiAssets.texture(VOID_STROKES)
	var px := tex.get_size()
	var strokes := LevelPaper.art(tex, Rect2((f.get_center() - px * 0.5).round(), px))
	strokes.name = "VoidStrokes"
	_sheet.body().add_child(strokes)
	_sheet.mark(strokes)
	var l := _typed(tr("UI_SUMMARY_VOID"), T_LABEL, f.position.x, f.position.y + VOID_BASE_Y, Pal.SCAB)
	l.position.x = roundf(f.get_center().x - l.size.x * 0.5)
	_sheet.type([l], SLOT_TOTAL_S)


## Trzy kategorie w jednym rzędzie, z równymi odstępami między nimi: ikona, liczba, podpis pod liczbą.
func _stats() -> void:
	var tx := STATS_ICON.size.x + STATS_GAP
	var cells: Array[Dictionary] = []
	var free := SummarySheet.TEXT_W
	for s: Array in STATS:
		var c := {"num": _typed(_stat(s), T_STAT, 0.0, STATS_NUM_Y),
			"cap": _typed(tr(s[0]), T_CAP, 0.0, STATS_CAP_Y, Pal.SCAB)}
		c["w"] = tx + maxf((c["num"] as Label).size.x, (c["cap"] as Label).size.x)
		free -= c["w"]
		cells.append(c)
	var x := SummarySheet.TEXT_X
	for i in STATS.size():
		var num: Label = cells[i]["num"]
		var cap: Label = cells[i]["cap"]
		num.position.x = x + tx
		cap.position.x = x + tx
		_icon(STATS[i][2], Rect2(STATS_ICON.position + Vector2(x, 0), STATS_ICON.size))
		if STATS[i][1] == TIME_FIELD:
			_sheet.type([cap], SLOT_STAT_S)
			_sheet.count(num, float(summary.get(TIME_FIELD, 0.0)), _mmss, SLOT_TIME_S)
		else:
			_sheet.type([num, cap], SLOT_STAT_S)
		x += float(cells[i]["w"]) + floorf(free / (STATS.size() - 1))


func _stat(s: Array) -> String:
	return _mmss(float(summary.get(s[1], 0.0))) if s[1] == TIME_FIELD else str(int(summary.get(s[1], 0)))


## Wiersz premii na linijce druku: opis (+ drobny podpis obok), kropki, kwota.
func _row(base: float, r: Dictionary, slot_s: float) -> void:
	var args: Dictionary = {}
	for k: String in (r.get("args", {}) as Dictionary):
		var a: Variant = r["args"][k]
		args[k] = int(a) if a is float and is_equal_approx(a, roundf(a)) else a  # 1.0 → „1”
	var end := SummarySheet.TEXT_X + SummarySheet.TEXT_W
	var text := _typed(tr(str(r.get("label_key", ""))).format(args), T_ROW, SummarySheet.TEXT_X, base,
		Pal.SCAB_DEEP)
	var amount := _typed("+" + str(int(r.get("scars", 0))), T_AMOUNT, end, base, Pal.INK, true)
	var labels: Array[Label] = [text]
	var from := text.position.x + text.size.x
	var id := str(r.get("id", ""))
	if ROW_SUB.has(id):
		var note := _typed(tr(ROW_SUB[id]), T_NOTE, from + 14.0, base, Pal.SCAB)
		labels.append(note)
		from = note.position.x + note.size.x
	# kropki w jednej siatce liczonej od prawego marginesu, żeby stały równo we wszystkich wierszach
	var step := DocFont.REGULAR.get_string_size(DOTS.repeat(10), HORIZONTAL_ALIGNMENT_LEFT, -1, int(T_DOTS[0])).x / 10.0
	var skip := ceilf((amount.size.x + 4.0) / step)
	var n := floori((end - from - 10.0) / step - skip)
	if n > 1:
		labels.append(_typed(DOTS.repeat(n), T_DOTS, end - (skip + n) * step, base, Pal.SCAB_DARK))
	labels.append(amount)
	_sheet.type(labels, slot_s)


func _total() -> void:
	var n := int(summary.get("scars_total", 0))
	var num := _typed("+%d" % n if n > 0 else "0", T_BIG, SummarySheet.TEXT_X, _total_y + TOTAL_NUM)
	_sheet.type([_typed(tr("UI_TOTAL"), T_LABEL, SummarySheet.TEXT_X, _total_y + TOTAL_CAP), num], SLOT_TOTAL_S)
	_total_num = num
	_total_icon = _icon(SHARES, Rect2(Vector2(_after_total(num), _total_y + TOTAL_NUM - 54.0), SHARES_BIG))


func _after_total(num: Label) -> float:
	return num.position.x + num.size.x + 14.0


# --- wszystko albo nic za premię ---

func _offer() -> Dictionary:
	return {} if _abandoned() else summary.get("gamble", {})


func _decider() -> Callable:
	return mock_gamble if mock_gamble.is_valid() else _decide_gamble


func _use_gamble(g: SummaryGamble) -> void:
	_gamble = g
	_gamble.chosen.connect(func(stake: bool) -> void:
		if stake:
			_total_num.modulate.a = 0.35)  # kwota zawieszona do rozstrzygnięcia
	_gamble.closed.connect(func() -> void:
		_refresh_unlocks()
		_show_next())
	_gamble.settled.connect(_settle)


## Decyzja w logice; odrzucona (oferty już nie ma) = premia bez zmian.
func _decide_gamble(stake: bool) -> Dictionary:
	var r := GameAPI.decide({"id": "gamble_shares", "params": {"accept": stake}})
	return {"accepted": stake and bool(r["ok"]),
		"won": str(r["result"].get("state", "")) == ShareGambleSystem.STATE_WON}


## Pieczątka wyniku uderzyła: RAZEM dostaje nową kwotę (wygrana) albo skreślenie i zero.
func _settle(value: int, won: bool) -> void:
	_refresh_unlocks()
	_total_num.modulate.a = 1.0
	if won:
		_pay_out(value)
	else:
		_write_off()


## Nowa kwota; znak waluty odsuwa się, gdy przybywa cyfr.
func _set_total(n: int) -> void:
	_total_num.text = "+%d" % n
	_total_num.size.x = _total_num.get_minimum_size().x
	_total_icon.position.x = maxf(_total_icon.position.x, _after_total(_total_num))


func _pay_out(value: int) -> void:
	var from := int(summary.get("scars_total", 0))
	var end := func() -> void:
		_set_total(value)
		_show_next()
	if Settings.reduce_motion:
		end.call()
		return
	var from_at := _sheet.body().get_global_transform().affine_inverse() * (_gamble.get_global_transform()
		* _gamble.verdict_mid())
	var tw := create_tween()
	for i in COINS:
		var c := UiAssets.boxed(SHARES, COIN_PX)
		c.modulate.a = 0.0
		c.z_index = 2
		_sheet.body().add_child(c)
		var a := from_at + Vector2(i * 23 % 90 - 45, i * 37 % 60 - 30)
		var b := _total_icon.position + (SHARES_BIG - COIN_PX) * 0.5
		var arc := Vector2(0, -70.0 - i * 17 % 60)
		tw.parallel().tween_method(func(k: float) -> void:
			c.position = a.lerp(b, k) + arc * 4.0 * k * (1.0 - k)
			c.modulate.a = clampf(k * 8.0, 0.0, 1.0), 0.0, 1.0, COIN_S).set_delay(i * COIN_GAP_S) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_callback(func() -> void:
			c.queue_free()
			AudioHub.play("ui_click", {"volume_db": -4.0, "pitch": 0.9 + 0.07 * i})
			_set_total(roundi(lerpf(from, value, float(i + 1) / COINS)))) \
			.set_delay(COIN_S + i * COIN_GAP_S)
	tw.tween_callback(end)


func _write_off() -> void:
	var base := _total_y + TOTAL_NUM
	var x := _after_total(_total_num) + 4.0
	var strike := Control.new()  # skreślenie piórem przez starą kwotę
	strike.name = "Strike"
	strike.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strike.set_meta(&"k", 1.0)
	var a := Vector2(_total_num.position.x - 8.0, base - 8.0)
	var b := Vector2(_total_num.position.x + _total_num.size.x + 8.0, base - 32.0)
	strike.draw.connect(func() -> void:
		var tip := a.lerp(b, float(strike.get_meta(&"k")))
		strike.draw_line(a, tip, Pal.BLOOD, 6.0, true)
		strike.draw_circle(a, 3.0, Pal.BLOOD, true, -1.0, true)
		strike.draw_circle(tip, 3.0, Pal.BLOOD, true, -1.0, true))
	_sheet.body().add_child(strike)
	var zero := _typed("0", T_BIG, x, base, Pal.BLOOD)
	var end := func() -> void:
		zero.visible = true
		_total_icon.position.x = _after_total(zero)
		_total_num.add_theme_color_override(&"font_color", Pal.FLESH_DARK)
		_show_next()
	if Settings.reduce_motion:
		end.call()
		return
	zero.visible = false
	AudioHub.play("papyrus_line", {"volume_db": 6.0})
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		strike.set_meta(&"k", k)
		strike.queue_redraw(), 0.0, 1.0, STRIKE_S)
	tw.tween_interval(0.12)
	tw.tween_callback(end)


# --- przycisk „dalej” ---

## W stopce druku, sama strzałka (29.12.2026: bez dopisku).
func _build_next() -> void:
	_next_btn = ArrowButton.forward_small()
	_next_btn.focus_mode = Control.FOCUS_NONE  # jedyny przycisk – `ui_accept` obsługuje ekran
	_next_btn.pressed.connect(func() -> void: GameAPI.decide({"id": "open_share_track"}))
	_next_btn.position = (NEXT_MID - _next_btn.size * 0.5).round()
	_next_btn.modulate.a = 0.0  # niewidoczny, ale na miejscu
	_next_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.body().add_child(_next_btn)


# --- wejście: pominięcie animacji; gotowy ekran: dalej ---

func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT or _waiting:
		return
	if busy():
		accept_event()
		_finish_all()
	elif _gamble != null and _gamble.skip():
		accept_event()
	elif _call != null and _call.active():
		accept_event()
		_call.finish()


func _unhandled_input(e: InputEvent) -> void:
	if _gamble != null and _gamble.pending() and not busy():
		if e.is_action_pressed(&"ui_accept") or e.is_action_pressed(&"ui_left") or e.is_action_pressed(&"ui_right"):
			get_viewport().set_input_as_handled()
			if not _gamble.skip():
				_gamble.focus_first()
			return
	var accept := e.is_action_pressed(&"ui_accept")
	var cancel := e.is_action_pressed(&"ui_cancel")
	if cancel:
		get_viewport().set_input_as_handled()  # koniec życia nie zamyka się Esc – tylko przycisk
	if _waiting or _covered() or not (accept or cancel):
		return
	get_viewport().set_input_as_handled()
	if busy():
		_finish_all()
	elif _call != null and _call.active():
		_call.accept()
	elif accept:
		_next_btn.activate()
