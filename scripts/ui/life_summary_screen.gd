# Ekran końca życia (podsumowanie) – raport ze zlecenia Undevil Inc. (poprawki wg uwag autora z 23.12.2026).
# Tło: `summary_bg_win` / `summary_bg_fail` wyłania się z czerni. Lewy górny róg: sztandar wyniku (`_banner_key`)
# – ZLECENIE ZAKOŃCZONE / NIEZAKOŃCZONE (boss 5. piętra padł, śmierć niżej; premia i pieczątka jak po wygranej) /
# NIEUDANE (przegrane do końca) / ZERWANE (porzucone), pod nim pusto. Prawa: druk raportu
# (SummarySheet) – pasek firmy `R-<Krąg>-<poziom>` pikselowy, reszta pismem druków poziomów (DocFont):
# czas zlecenia nabijany od zera, liczniki (zabici, Maszyny), tytuł PREMIA
# i wiersze `summary.scar_rows` (bez ikon, z kropkami), suma i pole pieczątki – odcisk Undevil Inc.
# po wygranej, skreślenie po przegranej. Zlecenie porzucone: też skreślenie i liczniki, ale bez Udziałów i bez
# oferty premii (autor 24.12.2026). Gdy oferta trwa, zamiast pola pieczątki są dwa: BIORĘ podbija znak firmy, także po
# przegranej, a rzut monetą – swój wynik (SummaryGambleDrum). Druk ma całą wysokość ekranu, a w jego stopce stoi
# jedyny przycisk, sama strzałka (ArrowButton →
# `open_share_track`: Udziały, potem wybór Kręgu); do końca oferty przygaszony i nieczynny. Dane tylko z payloadu
# `life_settled` (= GameAPI.last_summary) – nic nie liczy. Wejście: czerń → tło → druk → przycisk. Gdy nad
# podsumowaniem stoi plansza odblokowania postaci, wejście czeka na jej zamknięcie. Klik / Enter / Esc / Spacja w
# trakcie – od razu gotowy ekran; tak samo „Ogranicz ruch”. Na gotowym ekranie `ui_accept` = przycisk „dalej”.
# Po pierwszym bossie głównym daną postacią obok raportu kładzie się druga kartka (summary_boss_note.gd): wpis,
# odblokowane piętra i pieczątka. Tylko za pierwszym razem w całej grze (`summary.floors_news`) nad RAZEM staje punkt
# o odblokowanych piętrach, a gdy raport jest gotowy, dzwoni pani z Kadr (summary_hr_call.gd).
class_name LifeSummaryScreen
extends Control

const ART_WIN := &"summary_bg_win"
const ART_FAIL := &"summary_bg_fail"
const ART_FADE_S := 0.6
const UI_FADE_S := 0.3
const SHEET_POS := Vector2(1080, 28)  # odstęp od góry i dołu jak druk Działu Umów
const HEAD_ROW := Rect2(SummarySheet.TEXT_X, 23, SummarySheet.TEXT_W, 24)  # napisy na czerwonym pasku
const TIME_CAP_Y := 83.0  # linie pisma (dół liter)
const TIME_Y := 139.0
const STAMP_TILT := -4.0
const STAMP_PAD := 10.0
## Pole pieczątki po przegranej: `torn` – odcisk skreślenia (gra, autor 24.12.2026); próbki z sondy
## (`--fail-stamp=`): `none` – puste, `void` – pole przekreślone piórem i podpis maszynowy.
const FAIL_STAMPS: Array[StringName] = [&"none", &"torn", &"void"]
const VOID_STROKES := &"report_void_strokes"
const VOID_BASE_Y := 861.0  # linia podpisu, nad dolną kreską pola
const STATS_ICON := Rect2(0, 168, 46, 50)  # ikona licznika
const STATS_NUM_Y := 193.0
const STATS_CAP_Y := 221.0
const STATS_GAP := 10.0
const BONUS_Y := 286.0  # tytuł PREMIA nad kreską druku
const RULE_Y := 340.0  # wiersze premii: pierwszy i co RULE_H
const RULE_H := 32.0
const ROWS_MAX := 6  # tyle wierszy co drugą linijkę; więcej – co linijkę
const NEWS_Y := 696.0  # odblokowane piętra: nad kreską, pod którą stoi RAZEM
const TOTAL_CAP_Y := 758.0
const TOTAL_Y := 834.0
const NEXT_MID := Vector2(738, 946)  # środek przycisku „dalej” w stopce
const NEXT_WAIT_A := 0.35  # przycisk, gdy premia czeka na decyzję
## Pismo: rozmiar, gruby odcisk
const T_TITLE := [44, false]
const T_LABEL := [26, true]
const T_CAP := [22, false]
const T_ROW := [26, false]
const T_NEWS := [30, true]
const T_NOTE := [20, false]
const T_AMOUNT := [28, true]
const T_STAT := [36, true]
const T_BIG := [58, true]
const T_REASON := [38, true]
## s na element raportu – cała kartka (z wygraną) ok. 3 s
const SLOT_CAP_S := 0.12
const SLOT_TIME_S := 0.55
const SLOT_STAT_S := 0.08
const SLOT_ROWS_S := 0.85  # wszystkie wiersze razem
const SLOT_ROW_MAX_S := 0.2
const SLOT_TOTAL_S := 0.16
const STAMP_WAIT_S := 0.06
const BossNote := preload("res://scripts/ui/summary_boss_note.gd")
const HrCall := preload("res://scripts/ui/summary_hr_call.gd")
const NOTE_POS := Vector2(404, 300)  # na lewo od raportu, pod sztandarem
const SHARES := &"icon_shares"  # waluta Akt przy RAZEM
const SHARES_BIG := Vector2(66, 66)
const DOTS := SummaryTypewriter.DOTS
const ROW_SUB := {"minutes": "UI_ROW_SUB_MINUTES"}
## [klucz, pole summary, ikona]
const STATS := [["UI_STAT_KILLED", "kills", &"icon_kill"],
	["UI_STAT_MACHINES", "machines_built", &"cog_gear_normal_installed"]]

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
var _note: BossNote  # tylko po odblokowaniu głębi
var _call: HrCall  # tylko przy pierwszym odblokowaniu w całej grze
var _total_num: Label
var _total_icon: Control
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
	if _note != null:
		_note.play()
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
	_build_note(page)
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
	_typed(tr("UI_SUMMARY_BONUS"), T_TITLE, SummarySheet.TEXT_X, BONUS_Y)
	_typed(tr("UI_SOURCES_FMT").format({"n": rows.size()}), T_CAP, SummarySheet.TEXT_X + SummarySheet.TEXT_W, BONUS_Y,
		Pal.SCAB, true)
	_time()
	_stats()
	var step := 2 if rows.size() <= ROWS_MAX else 1
	var first := 1 if rows.size() < ROWS_MAX else 0
	for i in rows.size():
		_row(RULE_Y + RULE_H * (first + i * step), rows[i], minf(SLOT_ROW_MAX_S, SLOT_ROWS_S / rows.size()))
	_news()
	_total()
	_build_next()
	if drum:
		_use_gamble(SummaryGambleDrum.new(_offer(), _decider(), self, _sheet))
		paper.add_child(_gamble)
	elif _won():
		_sheet.add_stamp(LevelPaper.stamp(SummarySheet.FIELD.grow(-STAMP_PAD), STAMP_TILT), STAMP_WAIT_S, 0.0)
	elif fail_stamp == &"torn":
		var torn := LevelPaper.stamp(SummarySheet.FIELD.grow(-STAMP_PAD), STAMP_TILT, &"stamp_denied")
		torn.name = "TornStamp"
		_sheet.add_stamp(torn, STAMP_WAIT_S, 0.0)
	elif fail_stamp == &"void":
		_void_field()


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


## Czas zlecenia od zera.
func _time() -> void:
	_sheet.type([_typed(tr("UI_SUMMARY_TIME"), T_LABEL, SummarySheet.TEXT_X, TIME_CAP_Y)], SLOT_CAP_S)
	_sheet.count(_typed("", T_BIG, SummarySheet.TEXT_X, TIME_Y), float(summary.get("time_s", 0.0)), _mmss, SLOT_TIME_S)
	_reason()


## Kartka o bossie, gdy ta postać właśnie otworzyła sobie głębię (`summary.unlocked_floors`, {} = nic nowego).
func _build_note(page: Control) -> void:
	var floors: Dictionary = summary.get("unlocked_floors", {})
	if floors.is_empty():
		return
	_note = BossNote.new(floors)
	_note.position = NOTE_POS
	ScreenFit.mark(_note, &"end", &"center")
	page.add_child(_note)


## Jeden punkt nad Udziałami: pierwsze w całej grze odblokowanie niższych pięter.
func _news() -> void:
	if not bool(summary.get("floors_news", false)):
		return
	var l := _typed(tr("UI_SUMMARY_FLOORS_OPEN_FMT").format(summary["unlocked_floors"]), T_NEWS, SummarySheet.TEXT_X,
		NEWS_Y, Pal.SCAB)
	l.name = "FloorsNews"
	_sheet.type([l], SLOT_TOTAL_S)


## Powód przegranej z prawej strony czasu – tylko gdy ma nazwę (`WHY_<powód>`, np. „Maszyny zniszczone”).
func _reason() -> void:
	var key := "WHY_%s" % str(summary.get("reason", "")).to_upper()
	if _won() and not _unfinished() or _abandoned() or tr(key) == key:
		return
	var x := SummarySheet.TEXT_X + SummarySheet.TEXT_W
	_sheet.type([_typed(tr("UI_SUMMARY_REASON"), T_LABEL, x, TIME_CAP_Y, Pal.INK, true),
		_typed(tr(key), T_REASON, x, TIME_Y - 6.0, Pal.SCAB, true)], SLOT_CAP_S)


## Pole pieczątki skreślone piórem, w dole podpis maszynowy.
func _void_field() -> void:
	var f := SummarySheet.FIELD
	var tex := UiAssets.texture(VOID_STROKES)
	var px := tex.get_size()
	var strokes := LevelPaper.art(tex, Rect2((f.get_center() - px * 0.5).round(), px))
	strokes.name = "VoidStrokes"
	_sheet.body().add_child(strokes)
	_sheet.mark(strokes)
	var l := _typed(tr("UI_SUMMARY_VOID"), T_LABEL, f.position.x, VOID_BASE_Y, Pal.SCAB)
	l.position.x = roundf(f.get_center().x - l.size.x * 0.5)
	_sheet.type([l], SLOT_TOTAL_S)


## Liczniki w równych kolumnach od lewego marginesu.
func _stats() -> void:
	var col := floorf(SummarySheet.TEXT_W / STATS.size())
	for i in STATS.size():
		var s: Array = STATS[i]
		var x := SummarySheet.TEXT_X + col * i
		_icon(s[2], Rect2(STATS_ICON.position + Vector2(x, 0), STATS_ICON.size))
		var tx := x + STATS_ICON.size.x + STATS_GAP
		_sheet.type([_typed(_stat(s), T_STAT, tx, STATS_NUM_Y), _typed(tr(s[0]), T_CAP, tx, STATS_CAP_Y, Pal.SCAB)],
			SLOT_STAT_S)


func _stat(s: Array) -> String:
	return str(int(summary.get(s[1], 0)))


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
	var step := DocFont.REGULAR.get_string_size(DOTS.repeat(10), HORIZONTAL_ALIGNMENT_LEFT, -1, int(T_NOTE[0])).x / 10.0
	var skip := ceilf((amount.size.x + 4.0) / step)
	var n := floori((end - from - 10.0) / step - skip)
	if n > 1:
		labels.append(_typed(DOTS.repeat(n), T_NOTE, end - (skip + n) * step, base, Pal.SCAB_DARK))
	labels.append(amount)
	_sheet.type(labels, slot_s)


func _total() -> void:
	var n := int(summary.get("scars_total", 0))
	var num := _typed("+%d" % n if n > 0 else "0", T_BIG, SummarySheet.TEXT_X, TOTAL_Y)
	_sheet.type([_typed(tr("UI_TOTAL"), T_LABEL, SummarySheet.TEXT_X, TOTAL_CAP_Y), num], SLOT_TOTAL_S)
	_total_num = num
	_total_icon = _icon(SHARES, Rect2(Vector2(_after_total(num), TOTAL_Y - 54.0), SHARES_BIG))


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
	_gamble.closed.connect(_show_next)
	_gamble.settled.connect(_settle)


## Decyzja w logice; odrzucona (oferty już nie ma) = premia bez zmian.
func _decide_gamble(stake: bool) -> Dictionary:
	var r := GameAPI.decide({"id": "gamble_shares", "params": {"accept": stake}})
	return {"accepted": stake and bool(r["ok"]),
		"won": str(r["result"].get("state", "")) == ShareGambleSystem.STATE_WON}


## Pieczątka wyniku uderzyła: RAZEM dostaje nową kwotę (wygrana) albo skreślenie i zero.
func _settle(value: int, won: bool) -> void:
	_total_num.modulate.a = 1.0
	if won:
		_pay_out(value)
	else:
		_write_off()


func _pay_out(value: int) -> void:
	var from := int(summary.get("scars_total", 0))
	var end := func() -> void:
		_total_num.text = "+%d" % value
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
			_total_num.text = "+%d" % roundi(lerpf(from, value, float(i + 1) / COINS))) \
			.set_delay(COIN_S + i * COIN_GAP_S)
	tw.tween_callback(end)


func _write_off() -> void:
	var x := _after_total(_total_num) + 4.0
	var strike := Control.new()  # skreślenie piórem przez starą kwotę
	strike.name = "Strike"
	strike.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strike.set_meta(&"k", 1.0)
	var a := Vector2(_total_num.position.x - 8.0, TOTAL_Y - 8.0)
	var b := Vector2(_total_num.position.x + _total_num.size.x + 8.0, TOTAL_Y - 32.0)
	strike.draw.connect(func() -> void:
		var tip := a.lerp(b, float(strike.get_meta(&"k")))
		strike.draw_line(a, tip, Pal.BLOOD, 6.0, true)
		strike.draw_circle(a, 3.0, Pal.BLOOD, true, -1.0, true)
		strike.draw_circle(tip, 3.0, Pal.BLOOD, true, -1.0, true))
	_sheet.body().add_child(strike)
	var zero := _typed("0", T_BIG, x, TOTAL_Y, Pal.BLOOD)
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
