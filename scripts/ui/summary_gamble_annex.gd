# SummaryGambleAnnex – ANEKS do raportu po zleceniu: „postaw premię” (decyzja autora 24.12.2026).
# Mały druk działu inwestycji wysuwa się spod raportu w lewo i zostaje przypięty dwiema zszywkami (`pins` – leżą nad
# raportem). Na nim notowanie premii (SummaryGambleChart: dwa możliwe wyniki z szansami) i dwa pola:
#   BIORĘ   – stempel, zszywki puszczają, aneks chowa się pod raport (`closed`), nic więcej się nie zmienia;
#   STAWIAM – stempel, kurs rusza, na końcu pieczątka: worek z monetami i obok dopisek „×2” albo pęknięta moneta
#             (`settled` w chwili uderzenia).
# Oferta: {stake, win, chance [%]}. Wynik daje `decide(stake: bool) -> {accepted, won}` (ekran: GameAPI
# gamble_shares) w chwili wyboru – tu nic się nie losuje. Klik w trakcie losowania – od razu wynik.
class_name SummaryGambleAnnex
extends Control

signal chosen(stake: bool)
signal settled(value: int, won: bool)
signal closed

const SHEET := &"summary_gamble_sheet"
const STAPLE := &"summary_gamble_staple"
const SIZE := Vector2(620, 560)  # gen_summary_gamble.py: SIZE; prawe 40 px leży pod raportem
const TEXT_X := 36.0
const TEXT_W := 520.0
const HEAD_ROW := Rect2(TEXT_X, 23, TEXT_W, 24)
const DEPT := Rect2(TEXT_X, 62, TEXT_W, 26)
const TITLE := Rect2(TEXT_X, 88, TEXT_W, 50)
const RULE := Rect2(TEXT_X, 378, TEXT_W, 30)
const PLOT := Vector2(TEXT_X, 160)
const PLOT_MID := Vector2(198, 262)
const TAKE := Rect2(36, 424, 254, 106)
const STAKE := Rect2(302, 424, 254, 106)
const DEPT_PX := 22
const TITLE_PX := 42
const RULE_PX := 20
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.6
const HIDDEN_X := 640.0  # cały pod raportem
const SLIDE_S := 0.42
const AWAY_S := 0.32
const STAPLES: Array[float] = [128.0, 420.0]  # wysokość zszywek na aneksie
const STAPLE_X := 588.0
const STAPLE_GAP_S := 0.13
const THINK_S := 0.28  # od stempla do ruszenia kursu
const VERDICT_S := 0.3  # od wyniku do pieczątki
const VERDICT_TILT := -7.0
const VERDICT := Vector2(300, 150)
const VERDICT_WON := &"stamp_paid"
const VERDICT_LOST := &"stamp_forfeit"  # premia przepadła – co innego niż umorzona kara (`stamp_waived`)
const MULT := Rect2(372, 226, 190, 72)  # dopisek obok pieczątki wygranej: ile razy premia
const MULT_PX := 58
const SHAKE_STEP_S := 0.034

var pins := Control.new()  # zszywki – ekran kładzie je nad raportem, w tym samym miejscu co aneks
var _offer: Dictionary = {}
var _decide: Callable
var _won := false
var _state := &""  # &"" schowany | &"open" czeka na decyzję | &"draw" losowanie | &"done"
var _body: Control
var _chart: SummaryGambleChart
var _take: SummaryGambleField
var _stake: SummaryGambleField


func _init(offer: Dictionary, doc_no: String, decide: Callable) -> void:
	_offer = offer
	_decide = decide
	name = "GambleAnnex"
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pins.name = "GamblePins"
	pins.size = SIZE
	pins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body = Control.new()
	_body.size = SIZE
	_body.visible = false
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_body)
	var tex := UiAssets.texture(SHEET, Vector2i(SIZE))
	var shadow := LevelPaper.art(tex, Rect2(SHADOW, SIZE))
	shadow.modulate = Color(Pal.VOID, SHADOW_A)
	_body.add_child(shadow)
	_body.add_child(LevelPaper.art(tex, Rect2(Vector2.ZERO, SIZE)))
	_head(_tr("UI_FORM_COMPANY"), HORIZONTAL_ALIGNMENT_LEFT)
	_head(doc_no, HORIZONTAL_ALIGNMENT_RIGHT)
	var n := {"n": int(offer.get("stake", 0)), "w": int(offer.get("win", 0))}
	_typed("UI_SUMMARY_GAMBLE_DEPT", DEPT_PX, Pal.SCAB, DEPT)
	_typed("UI_SUMMARY_GAMBLE_TITLE", TITLE_PX, Pal.INK, TITLE)
	_typed("UI_SUMMARY_GAMBLE_RULE_FMT", RULE_PX, Pal.SCAB_DEEP, RULE, n)
	_chart = SummaryGambleChart.new(offer)
	_chart.position = PLOT
	_chart.ended.connect(_verdict)
	_body.add_child(_chart)
	_take = SummaryGambleField.new(TAKE, _tr("UI_SUMMARY_GAMBLE_TAKE_FMT").format(n), _tr("UI_SUMMARY_GAMBLE_TAKE_SUB"))
	_stake = SummaryGambleField.new(STAKE, _tr("UI_SUMMARY_GAMBLE_STAKE"),
		_tr("UI_SUMMARY_GAMBLE_STAKE_SUB_FMT").format(n))
	_take.name = "Take"
	_stake.name = "Stake"
	for f: SummaryGambleField in [_take, _stake]:
		_body.add_child(f)
		f.pressed.connect(choose.bind(f == _stake))
	_take.hit.connect(_leave)
	_stake.hit.connect(func() -> void: _after(THINK_S, func() -> void: _chart.run(_won)))
	for y in STAPLES:
		var s := LevelPaper.art(UiAssets.texture(STAPLE, Vector2i(12, 44)), Rect2(STAPLE_X, y, 12, 44))
		s.visible = false
		pins.add_child(s)


static func _tr(key: String) -> String:
	return String(TranslationServer.translate(key))


func _head(s: String, align: HorizontalAlignment) -> void:
	var l := LevelPaper.ink(s, 16, Pal.BONE, HEAD_ROW, align)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_body.add_child(l)


func _typed(key: String, px: int, col: Color, r: Rect2, args := {}) -> void:
	var l := LevelPaper.body(_tr(key).format(args), col, r)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	DocFont.apply(l, px)
	_body.add_child(l)


## Czeka na decyzję albo losuje – strzałka „dalej” jeszcze się nie pokazuje.
func pending() -> bool:
	return _state != &"done"


func open() -> void:
	if _state != &"":
		return
	_state = &"open"
	_body.visible = true
	if Settings.reduce_motion:
		_pin(true)
		_ready_to_choose()
		return
	_body.position.x = HIDDEN_X
	AudioHub.play("order_pick")
	var tw := create_tween()
	tw.tween_property(_body, "position:x", 0.0, SLIDE_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for s: Control in pins.get_children():
		tw.tween_callback(func() -> void:
			s.visible = true
			AudioHub.play("stamp_hit", {"volume_db": -8.0, "pitch": 1.7})
			_shake([Vector2(-2, 1), Vector2(1, 0)]))
		tw.tween_interval(STAPLE_GAP_S)
	tw.tween_callback(_ready_to_choose)


func _pin(on: bool) -> void:
	for s: Control in pins.get_children():
		s.visible = on


func _ready_to_choose() -> void:
	_take.active = true
	_stake.active = true


## `stake` – STAWIAM, inaczej BIORĘ.
func choose(stake: bool) -> void:
	if not _take.active:
		return
	_take.active = false
	_stake.active = false
	_state = &"draw"
	var r: Dictionary = _decide.call(stake)
	stake = bool(r.get("accepted", false))
	_won = bool(r.get("won", false))
	chosen.emit(stake)
	(_take if stake else _stake).reject()
	(_stake if stake else _take).stamp()


## Klawiatura / pad: pierwsze naciśnięcie wskazuje bezpieczne pole, dalej działa zwykły fokus.
func focus_first() -> void:
	if _take.active and not _stake.has_focus():
		_take.grab_focus()


## Klik w trakcie losowania – od razu wynik.
func skip() -> bool:
	if not _chart.running():
		return false
	_chart.finish()
	return true


# --- nie skorzystano ---

func _leave() -> void:
	_after(THINK_S, func() -> void:
		_pin(false)
		if Settings.reduce_motion:
			_gone()
			return
		AudioHub.play("order_pick", {"pitch": 0.85})
		var tw := create_tween()
		tw.tween_property(_body, "position:x", HIDDEN_X, AWAY_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.tween_callback(_gone))


func _gone() -> void:
	_body.visible = false
	_state = &"done"
	closed.emit()


# --- wynik ---

func _verdict() -> void:
	var won := _won
	if not Settings.reduce_motion:
		AudioHub.play("reel_payout_v3" if won else "backfire")
	var st := LevelPaper.stamp(Rect2(PLOT_MID - VERDICT * 0.5, VERDICT), VERDICT_TILT,
		VERDICT_WON if won else VERDICT_LOST)
	st.name = "Verdict"
	st.visible = false
	_body.add_child(st)
	_after(VERDICT_S, func() -> void: SummaryGambleField.fall(st, func() -> void:
		_chart.settle()
		if won:
			_write_mult()
		_shake(SummarySheet.SHEET_SHAKE)
		_state = &"done"
		settled.emit(int(_offer.get("win", 0)) if won else 0, won)))


## Dopisek pismem maszynowym obok pieczątki: „×2”.
func _write_mult() -> void:
	var times := float(DB.balance.get_value("share_gamble.win_mult", 0.0))
	var text := "×" + String.num(times, 2).trim_suffix(".0")
	var l := LevelPaper.ink(text, MULT_PX, Pal.SCAB, MULT, HORIZONTAL_ALIGNMENT_CENTER)
	l.name = "Mult"
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	DocFont.apply(l, MULT_PX, true)
	_body.add_child(l)


func _after(s: float, what: Callable) -> void:
	if Settings.reduce_motion:
		what.call()
		return
	create_tween().tween_callback(what).set_delay(s)


func _shake(steps: Array) -> void:
	if not ScreenFX.enabled():
		return
	var tw := create_tween()
	for d: Vector2 in steps + [Vector2.ZERO]:
		tw.tween_callback(func() -> void: _body.position = d)
		tw.tween_interval(SHAKE_STEP_S)
