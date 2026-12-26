# SummaryGambleDrum – „wszystko albo nic” wprost na raporcie, bez drugiego dokumentu (autor 24.12.2026). W dolnym
# pasie raportu, obok RAZEM, dwa równe pola: BIORĘ (premia bez zmian) i WSZYSTKO ALBO NIC – same napisy, bez szans
# i kwot (decyzja autora, jak w Alembiku). Na czas wyboru druk nie ma pola pieczątki (`SummarySheet.show_field`);
# po wyborze pola znikają, wraca pole pieczątki. WSZYSTKO ALBO NIC rzuca na raport monetą firmy (CoinTossView:
# demon ×2 albo kontroler), a na pole spada jedna pieczątka: worek (premia razy win_mult), pęknięta moneta (premia
# przepadła) albo – po BIORĘ – zwykła pieczątka raportu. „Ogranicz ruch” – moneta od razu leży, pieczątka bez spadania.
class_name SummaryGambleDrum
extends SummaryGamble

const BOX := Vector2(248, 146)
const STAKE := Rect2(Vector2(530, 724), BOX)  # prawy brzeg = brzeg kresek druku
const TAKE := Rect2(Vector2(270, 724), BOX)
const WORD := Rect2(Vector2(0, 6), BOX)  # wielkie litery optycznie na środku pola
const WORD_PX := 36
const STAMP_PAD := 10.0
const TILT := -4.0
const IN_S := 0.2
const REST_S := 0.15  # od powrotu raportu do pieczątki
const CoinTossView := preload("res://scripts/ui/coin_toss_view.gd")

var coin: CoinTossView  # moneta – tylko na czas rzutu
var _host: Control
var _sheet: SummarySheet
var _plain := &""
var _take: PaperChoice
var _stake: PaperChoice


## `host` – cały ekran (nad nim leci moneta), `plain` – pieczątka raportu bez losowania.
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
	_take = PaperChoice.new(TAKE, WORD, WORD_PX, Rect2(), 0, true)
	_take.name = "Take"
	_take.word.text = _tr("UI_SUMMARY_GAMBLE_TAKE")
	_take.pressed.connect(choose.bind(false))
	add_child(_take)
	_stake = PaperChoice.new(STAKE, WORD, WORD_PX)
	_stake.name = "Stake"
	_stake.word.text = PaperChoice.two_lines(_tr("UI_ALL_OR_NOTHING"))
	_stake.pressed.connect(choose.bind(true))
	add_child(_stake)
	_stake.word.add_theme_constant_override(&"line_spacing", 1)
	_sheet.show_field(false)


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
	_sheet.show_field(true)
	if not accepted:
		_drop(_plain, closed.emit)
		return
	coin = CoinTossView.new(land_at())
	coin.finished.connect(_verdict)
	_host.add_child(coin)
	coin.run(_won, "+%d" % int(_offer["win"]) if _won else "0")


func skip() -> bool:
	return coin != null and coin.skip()


func focus_first() -> void:
	if _state == &"open" and not _stake.has_focus():
		_take.grab_focus()


## Środek druku na ekranie – tu spada moneta.
func land_at() -> Vector2:
	var to_host := _host.get_global_transform().affine_inverse() * _sheet.get_global_transform()
	return to_host * (SummarySheet.SIZE * 0.5)


func verdict_mid() -> Vector2:
	return SummarySheet.FIELD.get_center()


func _verdict() -> void:
	coin.queue_free()
	coin = null
	_drop(VERDICT_WON if _won else VERDICT_LOST, func() -> void:
		settled.emit(int(_offer["win"]) if _won else 0, _won))


## Jedyna pieczątka raportu spada na jej pole.
func _drop(id: StringName, done: Callable) -> void:
	var st := LevelPaper.stamp(SummarySheet.FIELD.grow(-STAMP_PAD), TILT, id)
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
