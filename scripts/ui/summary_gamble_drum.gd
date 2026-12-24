# SummaryGambleDrum – „wszystko albo nic” wprost na raporcie, bez drugiego dokumentu (autor 24.12.2026). W dolnym
# pasie raportu, obok RAZEM, dwa pola: BIORĘ (premia bez zmian) i – w polu pieczątki – WSZYSTKO ALBO NIC z zasadą
# liczbami z danych. Wybór gasi ekran i kręci samym bębnem (GambleDraw: ×2 albo wykuty X), a na pole z prawej spada
# jedna pieczątka: worek (premia razy win_mult), pęknięta moneta (premia przepadła) albo – po BIORĘ – zwykła pieczątka
# raportu. „Ogranicz ruch” – bez obrotu i spadania.
class_name SummaryGambleDrum
extends SummaryGamble

const TAKE := Rect2(302, 672, 164, 146)
const STAKE := SummarySheet.FIELD
const WORD := Rect2(0, 13, 0, 86)
const RULE := Rect2(0, 102, 0, 30)
const WORD_PX := 34
const RULE_PX := 22
const STAMP_PAD := 10.0
const TILT := -4.0
const IN_S := 0.2
const REST_S := 0.15  # od powrotu raportu do pieczątki
const WIN_SIGN := &"gamble_sign_times2"

var drum: GambleDraw  # bęben – tylko na czas losowania
var _host: Control
var _sheet: SummarySheet
var _plain := &""
var _take: PaperChoice
var _stake: PaperChoice


## `host` – cały ekran (na nim staje bęben), `plain` – pieczątka raportu bez losowania.
func _init(offer: Dictionary, decide: Callable, host: Control, sheet: SummarySheet, plain: StringName) -> void:
	_offer = offer
	_decide = decide
	_host = host
	_sheet = sheet
	_plain = plain
	name = "GambleDrum"
	size = SummarySheet.SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_take = PaperChoice.new(TAKE, Rect2(0, 0, 0, TAKE.size.y), WORD_PX, Rect2(), RULE_PX, true)
	_take.name = "Take"
	_take.word.text = PaperChoice.two_lines(_tr("UI_SUMMARY_GAMBLE_TAKE_FMT").format({"n": int(offer["stake"])}))
	_take.pressed.connect(choose.bind(false))
	add_child(_take)
	_stake = PaperChoice.new(STAKE, WORD, WORD_PX, RULE, RULE_PX)
	_stake.name = "Stake"
	_stake.word.text = PaperChoice.two_lines(_tr("UI_ALL_OR_NOTHING"))
	_stake.say(_tr("UI_SUMMARY_GAMBLE_ODDS_FMT").format({"p": roundi(float(offer["chance"]) * 100.0),
		"w": int(offer["win"])}))
	_stake.pressed.connect(choose.bind(true))
	add_child(_stake)
	for l: Label in [_take.word, _stake.word]:
		l.add_theme_constant_override(&"line_spacing", 1)


static func _tr(key: String) -> String:
	return String(TranslationServer.translate(key))


func open() -> void:
	if _state != &"":
		return
	_state = &"open"
	visible = true
	if not Settings.reduce_motion:
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, IN_S)


func choose(stake: bool) -> void:
	if _state != &"open":
		return
	get_viewport().gui_release_focus()  # Enter w trakcie losowania ma je pominąć
	var accepted := _settle_in_logic(stake)
	visible = false
	if not accepted:
		_drop(_plain, closed.emit)
		return
	drum = GambleDraw.new(float(_offer["chance"]), WIN_SIGN)
	drum.finished.connect(_verdict)
	_host.add_child(drum)
	drum.run(_won)


func skip() -> bool:
	return drum != null and drum.skip()


func focus_first() -> void:
	if _state == &"open" and not _stake.has_focus():
		_take.grab_focus()


func verdict_mid() -> Vector2:
	return STAKE.get_center()


func _verdict() -> void:
	drum.queue_free()
	drum = null
	_drop(VERDICT_WON if _won else VERDICT_LOST, func() -> void:
		settled.emit(int(_offer["win"]) if _won else 0, _won))


## Jedyna pieczątka raportu spada na pole z prawej.
func _drop(id: StringName, done: Callable) -> void:
	var st := LevelPaper.stamp(STAKE.grow(-STAMP_PAD), TILT, id)
	st.name = "Verdict"
	st.visible = false
	_sheet.body().add_child(st)
	var hit := func() -> void: SummaryGambleField.fall(st, func() -> void:
		_state = &"done"
		_sheet.jolt()
		done.call())
	if Settings.reduce_motion:
		hit.call()
	else:
		create_tween().tween_callback(hit).set_delay(REST_S)
