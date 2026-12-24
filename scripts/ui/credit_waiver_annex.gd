# CreditWaiverAnnex – ANEKS „Umorzenie kary” obok druku „Przedłużenie terminu” (autor 24.12.2026: tak samo jak na
# raporcie zlecenia – SummaryGambleAnnex; ten sam papier, zszywki, pola i losowanie). MAKIETA: w grze wyłączony, dopóki
# logika nie losuje oferty (CreditHourScreen.mock_annex). Wysuwa się spod druku po stemplu:
#   PŁACĘ – stempel, aneks wraca pod druk (`closed`), kara bez zmian;
#   GRAM  – stempel, losowanie, czerwona pieczątka wyniku (`settled` w chwili uderzenia): umorzenie albo kara ×2.
# Wynik daje `decide(gamble: bool) -> {accepted, won}` w chwili wyboru – tu nic się nie losuje.
class_name CreditWaiverAnnex
extends Control

signal settled(won: bool)
signal closed

const A := preload("res://scripts/ui/summary_gamble_annex.gd")  # wymiary i czasy wspólne z aneksem raportu
const VERDICT := Vector2(300, 150)
const VERDICT_WON := &"undevil_stamp"  # ROBOCZE: stempel zawsze czerwony (autor 24.12.2026), docelowo znak bez słów
const VERDICT_LOST := "credit_double_"

var pins := Control.new()  # zszywki – ekran kładzie je nad drukiem, w tym samym miejscu co aneks
var pay: SummaryGambleField
var gamble: SummaryGambleField
var _decide: Callable
var _won := false
var _state := &""  # &"" schowany | &"open" | &"draw" | &"done"
var _body: Control
var _chart: CreditWaiverChart


## `amount` – kara (liczba), `price` – kara słownie („250 KRWI”), `chance` – szansa umorzenia w procentach.
func _init(amount: int, price: String, chance: int, decide: Callable) -> void:
	_decide = decide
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
	_typed(_tr("UI_CREDIT_WAIVER_RULE_FMT").format({"price": price}), A.RULE_PX, Pal.SCAB_DEEP, A.RULE)
	_chart = CreditWaiverChart.new(amount, chance)
	_chart.position = A.PLOT
	_chart.ended.connect(_verdict)
	_body.add_child(_chart)
	pay = SummaryGambleField.new(A.TAKE, _tr("UI_CREDIT_WAIVER_PAY"), price)
	gamble = SummaryGambleField.new(A.STAKE, _tr("UI_CREDIT_WAIVER_PLAY"), _tr("UI_CREDIT_WAIVER_PLAY_SUB"))
	pay.name = "Pay"
	gamble.name = "Gamble"
	for f: SummaryGambleField in [pay, gamble]:
		_body.add_child(f)
		f.pressed.connect(choose.bind(f == gamble))
	pay.hit.connect(_leave)
	gamble.hit.connect(func() -> void: _after(A.THINK_S, func() -> void: _chart.run(_won)))
	for y in A.STAPLES:
		var s := LevelPaper.art(UiAssets.texture(A.STAPLE, Vector2i(12, 44)), Rect2(A.STAPLE_X, y, 12, 44))
		s.visible = false
		pins.add_child(s)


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
	gamble.active = on


func choose(play: bool) -> void:
	if not pay.active:
		return
	_activate(false)
	_state = &"draw"
	var r: Dictionary = _decide.call(play)
	play = bool(r.get("accepted", false))
	_won = bool(r.get("won", false))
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
	var lang := "pl" if TranslationServer.get_locale().begins_with("pl") else "en"
	var id: StringName = VERDICT_WON if _won else StringName(VERDICT_LOST + lang)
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
