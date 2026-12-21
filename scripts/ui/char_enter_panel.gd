# CharEnterPanel – ruch sztandaru i tabliczki cech przy zmianie postaci (warianty a / b / c, CharEnterFx): stara
# treść szybko wyjeżdża za lewą krawędź, po podmianie nowa wjeżdża z lewej z wyhamowaniem, a wiersze tabliczki
# dojeżdżają jeden po drugim (razem najwyżej ROWS_S). Rusza tylko pozycję x – układ liczą kontenery.
class_name CharEnterPanel
extends RefCounted

const OUT_S := 0.09
const IN_S := 0.3
const BANNER_LEAD_S := 0.04  # sztandar wyprzedza tabliczkę
const ROW_S := 0.24
const ROWS_S := 0.12  # rozrzut startu wierszy
const ROW_DX := 150.0

var _banner: Control
var _info: Control
var _body: Control
var _info_x := 0.0
var _tw: Tween


func _init(banner: Control, info: Control, body: Control, info_x: float) -> void:
	_banner = banner
	_info = info
	_body = body
	_info_x = info_x


func hide_out() -> void:
	_restart()
	_tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.tween_property(_banner, "position:x", _off(_banner), OUT_S)
	_tw.tween_property(_info, "position:x", _off(_info), OUT_S)


func slide_in() -> void:
	_restart()
	_info.clip_contents = true  # wiersze wychodzą spod krawędzi tabliczki
	_banner.position.x = _off(_banner)
	_info.position.x = _off(_info)
	_tw.set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	_tw.tween_property(_banner, "position:x", 0.0, IN_S)
	_tw.tween_property(_info, "position:x", _info_x, IN_S).set_delay(BANNER_LEAD_S)
	var rows := _body.get_children()
	for i in rows.size():
		var row := rows[i] as Control
		var delay := BANNER_LEAD_S + ROWS_S * float(i) / maxf(1.0, rows.size() - 1.0)
		_set_x(-ROW_DX, row)
		_tw.tween_method(_set_x.bind(row), -ROW_DX, 0.0, ROW_S).set_delay(delay)
	_tw.chain().tween_callback(settle)


## Stan spoczynku od razu (pominięcie, „Ogranicz ruch”).
func settle() -> void:
	if _tw != null:
		_tw.kill()
	_banner.position.x = 0.0
	_info.position.x = _info_x
	_info.clip_contents = false
	for row: Control in _body.get_children():
		row.position.x = 0.0


func _restart() -> void:
	if _tw != null:
		_tw.kill()
	_tw = _info.create_tween().set_parallel(true)


func _off(c: Control) -> float:
	return -c.size.x - 24.0


func _set_x(x: float, row: Control) -> void:
	if is_instance_valid(row):
		row.position.x = x
