# Telefon z Kadr na raporcie (autor 29.12.2026): raz w całej grze, po pierwszym odblokowaniu niższych pięter
# (`summary.floors_news`). Dzwonek, potem ta sama kamerka i ten sam druk co w samouczku (live_window.tscn – grafiki
# `tut_*` po id z manifestu), jedna kwestia i czerwona słuchawka ROZŁĄCZ. Staje w wolnym polu na lewo od kartki
# o bossie, więc punkt na raporcie widać. Czeka, aż samouczek skończy mówić. Nic nie decyduje.
extends Control

signal hung_up

const LIVE := preload("res://scenes/ui/tutorial/live_window.tscn")
const HUB_GROUP := &"tutorial_hub"
const LINE := "UI_HR_FLOORS_OPEN"
const HANG_UP := "UI_TUT_HANG_UP"
const RING_SFX := "trans_lift_bell"
const AREA := Rect2(16, 292, 388, 640)  # między lewym brzegiem ekranu a kartką o bossie
const RING_AFTER_S := 1.0  # kartka o bossie zdąży zjechać i dostać pieczątkę
const TALK_AFTER_S := 0.9  # od dzwonka do obrazu
const OUT_S := 0.2

enum St { IDLE, WAIT, RING, TALK, DONE }

var live: Control
var _st := St.IDLE
var _t := 0.0


func _init() -> void:
	name = "HrCall"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	live = LIVE.instantiate() as Control
	add_child(live)
	live.next_pressed.connect(hang_up)


## Raport gotowy – można dzwonić (tylko pierwszy raz).
func ring() -> void:
	if _st != St.IDLE:
		return
	_st = St.WAIT
	_t = 0.0
	if Settings.reduce_motion and not _tutorial_talks():
		_talk()


func active() -> bool:
	return _st in [St.WAIT, St.RING, St.TALK]


func done() -> bool:
	return _st == St.DONE


## Klik poza drukiem: bez czekania na obraz, a gdy pani mówi – cała kwestia od razu.
func finish() -> void:
	if _st == St.TALK:
		live.bubble.finish()
	else:
		_talk()


## Enter / Esc: najpierw obraz i cała kwestia, potem odłożenie słuchawki.
func accept() -> void:
	if _st != St.TALK or live.bubble.typing():
		finish()
	else:
		live.bubble.next.press()


func hang_up() -> void:
	if _st != St.TALK:
		return
	_st = St.DONE
	hung_up.emit()
	if Settings.reduce_motion:
		live.hide_all()
		return
	var tw := create_tween()
	tw.tween_property(live, "modulate:a", 0.0, OUT_S)
	tw.tween_callback(live.hide_all)


func _process(delta: float) -> void:
	if _st != St.WAIT and _st != St.RING:
		return
	if _st == St.WAIT and _tutorial_talks():
		_t = 0.0
		return
	_t += delta
	if _st == St.WAIT and _t >= RING_AFTER_S:
		_st = St.RING
		_t = 0.0
		AudioHub.play(RING_SFX)
	elif _st == St.RING and _t >= TALK_AFTER_S:
		_talk()


func _talk() -> void:
	_st = St.TALK
	live.say(tr(LINE), {"next_enabled": true, "next_key": HANG_UP, "index": 0, "total": 0}, "", AREA, [], [])


func _tutorial_talks() -> bool:
	var hub := get_tree().get_first_node_in_group(HUB_GROUP)
	return hub != null and (hub.live as Control).visible
