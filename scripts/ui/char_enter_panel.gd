# CharEnterPanel – karta pracownika przekładana jak kartki w aktach (CharInfoBody.card). Następna postać: stara kartka
# unosi się i odlatuje w lewo z obrotem, nowa leży już pod nią i wyrównuje się. Poprzednia postać: nowa kartka wraca z
# lewej na wierzch, stara zostaje pod spodem. Potem dobijają się liczby (ładunki, zalety, wady) i na końcu pieczątka
# UNDEVIL INC. – kartka drga. „Ogranicz ruch” – przenikanie kartek FADE_S.
# Nic się nie kolejkuje: przy następnej zmianie bieżąca kartka rusza z miejsca, w którym jest, a wcześniejsze dolatują
# same i znikają. Rusza się tylko kartka w środku węzła karty (`position` karty należy do ScreenFit).
class_name CharEnterPanel
extends RefCounted

const FADE_S := 0.2
const FLY_S := 0.26  # odlot starej kartki
const LAND_S := 0.32  # powrót kartki na wierzch
const SETTLE_AT := 0.05  # nowa pod spodem zaczyna się wyrównywać
const SETTLE_S := 0.3
const TUCK_S := 0.14  # stara pod wierzchnią: wysuwa się i chowa z powrotem
const AWAY := Vector2(-740, -46)  # poza lewą krawędzią ekranu
const AWAY_ROT := -0.17
const UNDER := Vector2(20, 16)
const UNDER_ROT := 0.028
const UNDER_DIM := 0.4  # przyciemnienie kartki pod spodem
const PUNCH_AT := 0.25  # pierwsza liczba
const PUNCH_STEP := 0.055
const PUNCH_S := 0.09
const PUNCH_SCALE := 1.7
const STAMP_AT := 0.44
const STAMP_S := 0.07
const STAMP_SCALE := 1.9
const JOLT := Vector2(2, 5)  # drgnięcie kartki pod pieczątką
const JOLT_ROT := -0.006
const JOLT_S := 0.12

var _info: Control
var _page: Control


func _init(info: Control) -> void:
	_info = info
	_page = info.get_node(^"Page") as Control


## Treść kartki na wierzchu.
func body() -> Control:
	return _page.get_node(^"Body") as Control


## Przekłada na kartkę postaci `c`; `dir` 1 – następna, -1 – poprzednia.
func swap(dir: int, c: Dictionary) -> void:
	var old := _page
	_stop(old)
	_finish_marks()  # przerwana kartka odchodzi z kompletem liczb i pieczątką
	old.name = "PageOut"
	_page = CharInfoBody.page()
	_info.add_child(_page)
	CharInfoBody.fill(body(), c)
	if Settings.reduce_motion:
		_info.move_child(_page, old.get_index())
		var fade := _tween(old)
		fade.tween_property(old, "modulate:a", 0.0, FADE_S)
		fade.tween_callback(old.queue_free)
		return
	if dir >= 0:
		_info.move_child(_page, old.get_index())
		_fly_off(old)
		_settle_from_under()
	else:
		_info.move_child(_page, old.get_index() + 1)
		_tuck_under(old)
		_land()
	_mark()


## Pierwsze wejście: kartka spada na wierzch z lewej, potem liczby i pieczątka.
func enter() -> void:
	if Settings.reduce_motion:
		settle()
		return
	_land()
	_mark()


## Stan spoczynku od razu.
func settle() -> void:
	for p: Node in _info.get_children():
		if p != _page:
			p.queue_free()
	_stop(_page)
	_page.position = Vector2.ZERO
	_page.rotation = 0.0
	_page.modulate = Color.WHITE
	_lift(0.0, _page)
	_finish_marks()


func _finish_marks() -> void:
	for l in _numbers():
		l.scale = Vector2.ONE
		l.modulate.a = 1.0
	var stamp := _page.get_node(^"Stamp") as Control
	stamp.scale = Vector2.ONE
	stamp.modulate.a = CharInfoBody.STAMP_A


# --- ruch kartek ---

func _fly_off(p: Control) -> void:
	var tw := _tween(p).set_parallel(true)
	tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(p, "position", AWAY, FLY_S)
	tw.tween_property(p, "rotation", AWAY_ROT, FLY_S)
	tw.tween_property(p, "modulate", Color.WHITE, FLY_S * 0.5)
	tw.tween_method(_lift.bind(p), _lift_of(p), 1.0, FLY_S * 0.6).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(p.queue_free)


func _settle_from_under() -> void:
	_page.position = UNDER
	_page.rotation = UNDER_ROT
	_page.modulate = _dim()
	var tw := _tween(_page).set_parallel(true)
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_page, "position", Vector2.ZERO, SETTLE_S).set_delay(SETTLE_AT)
	tw.tween_property(_page, "rotation", 0.0, SETTLE_S).set_delay(SETTLE_AT)
	tw.tween_property(_page, "modulate", Color.WHITE, SETTLE_S * 0.7).set_delay(SETTLE_AT).set_trans(Tween.TRANS_QUAD)


func _land() -> void:
	_page.position = AWAY
	_page.rotation = AWAY_ROT
	_lift(1.0, _page)
	var tw := _tween(_page).set_parallel(true)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(_page, "position", Vector2.ZERO, LAND_S).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(_page, "rotation", 0.0, LAND_S).set_trans(Tween.TRANS_BACK)
	tw.tween_method(_lift.bind(_page), 1.0, 0.0, LAND_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## Stara kartka daje się przykryć: wychyla się spod nowej i chowa równo pod nią.
func _tuck_under(p: Control) -> void:
	_lift(0.0, p)
	var tw := _tween(p)
	tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "position", UNDER, TUCK_S)
	tw.parallel().tween_property(p, "rotation", UNDER_ROT, TUCK_S)
	tw.parallel().tween_property(p, "modulate", _dim(), TUCK_S)
	tw.set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(p, "position", Vector2.ZERO, LAND_S - TUCK_S)
	tw.parallel().tween_property(p, "rotation", 0.0, LAND_S - TUCK_S)
	tw.tween_callback(p.queue_free)


## Liczby jedna po drugiej, potem pieczątka i drgnięcie kartki.
func _mark() -> void:
	var tw := _tween(_page, &"tw_mark").set_parallel(true)
	var at := PUNCH_AT
	for l in _numbers():
		_press(tw, l, 1.0, PUNCH_SCALE, at, PUNCH_S)
		at += PUNCH_STEP
	_press(tw, _page.get_node(^"Stamp") as Control, CharInfoBody.STAMP_A, STAMP_SCALE, STAMP_AT, STAMP_S)
	var hit := STAMP_AT + STAMP_S
	tw.tween_property(_page, "position", Vector2.ZERO, JOLT_S).from(JOLT).set_delay(hit)
	tw.tween_property(_page, "rotation", 0.0, JOLT_S).from(JOLT_ROT).set_delay(hit)


static func _press(tw: Tween, c: Control, alpha: float, big: float, at: float, s: float) -> void:
	c.scale = Vector2.ONE * big
	c.modulate.a = 0.0
	tw.tween_property(c, "scale", Vector2.ONE, s).set_delay(at).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(c, "modulate:a", alpha, s * 0.6).set_delay(at)


# --- pomocnicze ---

func _numbers() -> Array[Control]:
	var out: Array[Control] = []
	for l: Control in body().find_children("*", "Label", true, false):
		if l.has_meta(CharInfoBody.PUNCH):
			out.append(l)
	return out


## Tween należy do kartki – znika razem z nią.
static func _tween(p: Control, key := &"tw_move") -> Tween:
	var tw := p.create_tween()
	p.set_meta(key, tw)
	return tw


static func _stop(p: Control) -> void:
	for key: StringName in [&"tw_move", &"tw_mark"]:
		if p.has_meta(key):
			(p.get_meta(key) as Tween).kill()


static func _dim() -> Color:
	return Color.WHITE.lerp(Pal.VOID, UNDER_DIM)


static func _paper(p: Control) -> Control:
	return p.get_node(^"Paper") as Control


static func _lift_of(p: Control) -> float:
	return float(_paper(p).get_meta(CharInfoBody.LIFT, 0.0))


static func _lift(v: float, p: Control) -> void:
	_paper(p).set_meta(CharInfoBody.LIFT, v)
	_paper(p).queue_redraw()
