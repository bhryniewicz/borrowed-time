# CreditWaiverAnnex – ANEKS „Umorzenie kary” obok druku „Przedłużenie terminu” (autor 24.12.2026: tak samo jak na
# raporcie zlecenia – SummaryGambleAnnex; ten sam papier, zszywki, pola i losowanie). Wysuwa się spod druku po stemplu:
#   PŁACĘ – stempel, aneks wraca pod druk (`closed`), kara bez zmian;
#   GRAM  – stempel, losowanie, czerwona pieczątka wyniku (`settled` w chwili uderzenia): umorzenie albo kara ×2.
# Szansa i obie kary stoją na aneksie liczbami. Gdy gracza nie stać na przegraną (`waiver.ok`), pole GRAM jest
# wyszarzone, a pod słowem stoi powód; PŁACĘ działa. Wynik daje `bet() -> {accepted, won}` (`credit_waiver_bet`) w
# chwili wyboru – tu nic się nie losuje.
class_name CreditWaiverAnnex
extends Control

signal settled(won: bool)
signal closed

const A := preload("res://scripts/ui/summary_gamble_annex.gd")  # wymiary i czasy wspólne z aneksem raportu
const VERDICT := Vector2(300, 150)
const VERDICT_WON := &"stamp_waived"  # rozpięte kajdany: kara darowana
const VERDICT_LOST := &"stamp_double"  # rogata czaszka ×2

var pins := Control.new()  # zszywki – ekran kładzie je nad drukiem, w tym samym miejscu co aneks
var pay: SummaryGambleField
var gamble: SummaryGambleField
var _bet: Callable
var _blocked := false  # nie ma z czego zapłacić przegranej
var _won := false
var _state := &""  # &"" schowany | &"open" | &"draw" | &"done"
var _body: Control
var _chart: CreditWaiverChart


## `term` – wiersz run.credit.terms[] z zaznaczoną karą, `chance` – szansa umorzenia 0…1.
func _init(term: Dictionary, chance: float, bet: Callable) -> void:
	_bet = bet
	var waiver: Dictionary = term.get("waiver", {})
	var amount := int(term.get("amount", 0))
	var loss := int(waiver.get("loss_amount", 0))
	_blocked = not bool(waiver.get("ok", false))
	name = "WaiverAnnex"
	size = A.SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pins.name = "WaiverPins"
	pins.size = A.SIZE
	pins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body = Control.new()
	_body.size = A.SIZE
	_body.visible = false
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_body)
	var tex := UiAssets.texture(A.SHEET, Vector2i(A.SIZE))
	var shadow := LevelPaper.art(tex, Rect2(A.SHADOW, A.SIZE))
	shadow.modulate = Color(Pal.VOID, A.SHADOW_A)
	_body.add_child(shadow)
	_body.add_child(LevelPaper.art(tex, Rect2(Vector2.ZERO, A.SIZE)))
	_head(_tr("UI_FORM_COMPANY"), HORIZONTAL_ALIGNMENT_LEFT)
	_head(_tr("UI_CREDIT_WAIVER_NO"), HORIZONTAL_ALIGNMENT_RIGHT)
	_typed(_tr("UI_CREDIT_WAIVER_DEPT"), A.DEPT_PX, Pal.SCAB, A.DEPT)
	_typed(_tr("UI_CREDIT_WAIVER_TITLE"), A.TITLE_PX, Pal.INK, A.TITLE)
	var rule := _tr("UI_CREDIT_WAIVER_RULE_FMT")
	_typed(rule.format({"price": CreditHourTerm.price(waiver)}), A.RULE_PX, Pal.SCAB_DEEP, A.RULE)
	_chart = CreditWaiverChart.new(amount, loss, roundi(chance * 100.0))
	_chart.position = A.PLOT
	_chart.ended.connect(_verdict)
	_body.add_child(_chart)
	pay = SummaryGambleField.new(A.TAKE, _tr("UI_CREDIT_WAIVER_PAY"), CreditHourTerm.price(term))
	gamble = SummaryGambleField.new(A.STAKE, _tr("UI_CREDIT_WAIVER_PLAY"),
		LevelPaper.why(waiver.get("why", {})) if _blocked
		else _tr("UI_CREDIT_WAIVER_PLAY_SUB_FMT").format({"n": loss}))
	pay.name = "Pay"
	gamble.name = "Gamble"
	for f: SummaryGambleField in [pay, gamble]:
		_body.add_child(f)
		f.pressed.connect(choose.bind(f == gamble))
	if _blocked:
		_block()
	pay.hit.connect(_leave)
	gamble.hit.connect(func() -> void: _after(A.THINK_S, func() -> void: _chart.run(_won)))
	for y in A.STAPLES:
		var s := LevelPaper.art(UiAssets.texture(A.STAPLE, Vector2i(12, 44)), Rect2(A.STAPLE_X, y, 12, 44))
		s.visible = false
		pins.add_child(s)


## Pole GRAM bez pokrycia: słowo wyszarzone, powód czytelny; klik – odmowa.
func _block() -> void:
	(gamble._words.get_child(0) as Label).modulate.a = SummaryGambleField.OFF_A
	gamble.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if pay.active and mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			LevelPaper.jolt(gamble))


static func _tr(key: String) -> String:
	return String(TranslationServer.translate(key))


func _head(s: String, align: HorizontalAlignment) -> void:
	var l := LevelPaper.ink(s, 16, Pal.BONE, A.HEAD_ROW, align)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_body.add_child(l)


func _typed(s: String, px: int, col: Color, r: Rect2) -> void:
	var l := LevelPaper.body(s, col, r)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	DocFont.apply(l, px)
	_body.add_child(l)


func open() -> void:
	if _state != &"":
		return
	_state = &"open"
	_body.visible = true
	if Settings.reduce_motion:
		_pin(true)
		_activate(true)
		return
	_body.position.x = A.HIDDEN_X
	AudioHub.play("order_pick")
	var tw := create_tween()
	tw.tween_property(_body, "position:x", 0.0, A.SLIDE_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for s: Control in pins.get_children():
		tw.tween_callback(func() -> void:
			s.visible = true
			AudioHub.play("stamp_hit", {"volume_db": -8.0, "pitch": 1.7}))
		tw.tween_interval(A.STAPLE_GAP_S)
	tw.tween_callback(_activate.bind(true))


func _pin(on: bool) -> void:
	for s: Control in pins.get_children():
		s.visible = on


func _activate(on: bool) -> void:
	pay.active = on
	gamble.active = on and not _blocked
	if on and _blocked:
		gamble.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN


func choose(play: bool) -> void:
	if not pay.active or (play and _blocked):
		return
	if play:
		var r: Dictionary = _bet.call()
		if not bool(r.get("accepted", false)):
			LevelPaper.jolt(gamble)
			return
		_won = bool(r.get("won", false))
	_activate(false)
	_state = &"draw"
	(pay if play else gamble).reject()
	(gamble if play else pay).stamp()


## Klawiatura / pad: pierwsze naciśnięcie wskazuje bezpieczne pole, dalej działa zwykły fokus.
func focus_first() -> void:
	if pay.active and not gamble.has_focus():
		pay.grab_focus()


## Klik w trakcie losowania – od razu wynik.
func skip() -> bool:
	if not _chart.running():
		return false
	_chart.finish()
	return true


func _leave() -> void:
	_after(A.THINK_S, func() -> void:
		_pin(false)
		if Settings.reduce_motion:
			_gone()
			return
		AudioHub.play("order_pick", {"pitch": 0.85})
		var tw := create_tween()
		tw.tween_property(_body, "position:x", A.HIDDEN_X, A.AWAY_S) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.tween_callback(_gone))


func _gone() -> void:
	_body.visible = false
	_state = &"done"
	closed.emit()


func _verdict() -> void:
	if not Settings.reduce_motion:
		AudioHub.play("reel_payout_v3" if _won else "backfire")
	var id := VERDICT_WON if _won else VERDICT_LOST
	var st := LevelPaper.stamp(Rect2(A.PLOT_MID - VERDICT * 0.5, VERDICT), A.VERDICT_TILT, id)
	st.name = "Verdict"
	st.visible = false
	_body.add_child(st)
	_after(A.VERDICT_S, func() -> void: SummaryGambleField.fall(st, func() -> void:
		_chart.settle()
		_state = &"done"
		settled.emit(_won)))


func _after(s: float, what: Callable) -> void:
	if Settings.reduce_motion:
		what.call()
		return
	create_tween().tween_callback(what).set_delay(s)
