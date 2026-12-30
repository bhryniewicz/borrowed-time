# SummaryGambleDrum – „wszystko albo nic” wprost na raporcie, bez drugiego dokumentu (autor 24.12.2026). W dziale
# UDZIAŁY, pod kwotą (autor 30.12.2026), dwa równe pola wyboru ze znakami na całą szerokość druku, jak w Dziale
# Umów: z lewej moneta – WSZYSTKO ALBO NIC, z prawej dłoń – BIORĘ (premia bez zmian), bez szans i kwot (decyzja
# autora, jak w Alembiku). WSZYSTKO ALBO NIC rzuca monetą firmy na środek ekranu (CoinTossView: korona albo demon),
# a jedyna pieczątka spada na stałe pole na dole druku (`SummarySheet.field`): worek (premia razy win_mult), demon
# (premia przepadła) albo – po BIORĘ – zwykła pieczątka firmy, także po przegranej. Wybrany znak zostaje czarny,
# drugi blednie. „Ogranicz ruch” – moneta od razu leży, pieczątka bez spadania.
class_name SummaryGambleDrum
extends SummaryGamble

const BOX := Vector2(369, 142)
const STAKE := Rect2(Vector2(28, 0), BOX)
const TAKE := Rect2(Vector2(409, 0), BOX)  # prawy brzeg = brzeg paska druku
const IN_S := 0.2
const STAMP_PAD := 10.0
const REST_S := 0.15  # od powrotu raportu do pieczątki
const SignField := preload("res://scripts/ui/paper_sign_field.gd")
const CoinTossView := preload("res://scripts/ui/coin_toss_view.gd")

var coin: CoinTossView  # moneta – tylko na czas rzutu
var _host: Control
var _sheet: SummarySheet
var _take: SignField
var _stake: SignField
var _tilt: float


## `host` – cały ekran (nad nim leci moneta), `tilt` – przechył pieczątki; wysokość na druku ustala SummaryFlow.
func _init(offer: Dictionary, decide: Callable, host: Control, sheet: SummarySheet, tilt: float) -> void:
	_offer = offer
	_decide = decide
	_host = host
	_sheet = sheet
	name = "GambleDrum"
	_tilt = tilt
	size = Vector2(SummarySheet.SIZE.x, BOX.y)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_stake = SignField.new(STAKE, SignField.COIN, "UI_ALL_OR_NOTHING")
	_stake.name = "Stake"
	_stake.pressed.connect(choose.bind(true))
	add_child(_stake)
	_take = SignField.new(TAKE, SignField.HAND, "UI_SUMMARY_GAMBLE_TAKE")
	_take.name = "Take"
	_take.pressed.connect(choose.bind(false))
	add_child(_take)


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
	var picked := _stake if accepted else _take  # odrzucony zakład = premia bez zmian
	for f: SignField in [_take, _stake]:
		f.close(false)
	picked.modulate.a = 1.0
	picked.icon.self_modulate = Pal.VOID
	if not accepted:
		_drop(SignField.FIRM, closed.emit)
		return
	coin = CoinTossView.new()
	coin.finished.connect(_verdict)
	_host.add_child(coin)
	coin.run(_won)


func skip() -> bool:
	return coin != null and coin.skip()


func focus_first() -> void:
	if _state == &"open" and not _stake.has_focus():
		_take.grab_focus()


func verdict_mid() -> Vector2:
	return _sheet.field().get_center() - position


func _verdict() -> void:
	coin.queue_free()
	coin = null
	_drop(VERDICT_WON if _won else VERDICT_LOST, func() -> void:
		settled.emit(int(_offer["win"]) if _won else 0, _won))


## Jedyna pieczątka raportu spada na pole na dole druku.
func _drop(id: StringName, done: Callable) -> void:
	var st := LevelPaper.stamp(_sheet.field().grow(-STAMP_PAD), _tilt, id)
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
