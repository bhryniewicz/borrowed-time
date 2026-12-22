# StaffFileSheet – segregator w AKTACH PRACOWNIKA: stos kartek (StaffFilePage), widać jedną. Oczka segregatora są
# przybite do okładki i nigdy się nie ruszają; kartka ma w ich miejscu otwory i jeździ sam papier. `show_page`:
# w przód kartki zsuwają się z oczek w prawo i odsłaniają następną, w tył nowa wsuwa się z prawej aż do oczek.
# Daleki skok przesuwa najwyżej RIFFLE kartek jedna za drugą. „Ogranicz ruch” – natychmiastowa podmiana.
# Tylko wygląd – treść kartek podaje ekran (scar_tree_screen.gd).
class_name StaffFileSheet
extends Control

signal turned(key: String)  # kartka leży na wierzchu

const TURN_S := 0.36  # ROBOCZE
const STAGGER_S := 0.07
const RIFFLE := 3
const OUT := Vector2(1470, -26)  # zsunięta kartka: cała poza prawym brzegiem ekranu
const TILT := 0.022  # przekos puszczonej kartki (rad)
const SHADE := 0.3
const SPINE_X := 20.0  # oś oczek i otworów kartki (px kartki; gen_staff_file.py: HOLES)
const EYELETS: Array[float] = [150.0, 430.0, 710.0]
const EYELET := Vector2(26, 26)

var key := ""
var keys: Array[String] = []
var pages: Dictionary = {}  # klucz → StaffFilePage
var _stack: Control
var _eyelets: Control
var _tw: Tween


func _init() -> void:
	name = "Page"
	size = StaffFilePage.SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stack = Control.new()
	_stack.name = "Stack"
	_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stack)
	_eyelets = Control.new()
	_eyelets.name = "Eyelets"
	_eyelets.z_index = 3  # nad kartką w ruchu
	_eyelets.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_eyelets)
	for y in EYELETS:
		var e := UiAssets.boxed(&"staff_file_eyelet", EYELET)
		e.position = Vector2(SPINE_X, y) - EYELET * 0.5
		_eyelets.add_child(e)


func add_page(sheet: StaffFilePage) -> void:
	sheet.visible = false
	_stack.add_child(sheet)
	keys.append(sheet.key)
	pages[sheet.key] = sheet


func page() -> StaffFilePage:
	return pages.get(key)


func moving() -> bool:
	return _tw != null and _tw.is_valid()


func show_page(to: String, animate := true) -> void:
	if not pages.has(to) or to == key:
		return
	_settle()
	var from := key
	key = to
	if from == "" or not animate or Settings.reduce_motion:
		_finish()
	elif keys.find(to) > keys.find(from):
		_forward(from)
	else:
		_back(from)


## Kończy ruch: na wierzchu tylko bieżąca kartka, na oczkach i w pełnym świetle.
func _settle() -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_tw = null
	for k: String in pages:
		var p: StaffFilePage = pages[k]
		p.visible = k == key
		p.z_index = 0
		p.set_lifted(false)
		p.set_shade(0.0)
		_pose(0.0, k)


func _finish() -> void:
	_settle()
	turned.emit(key)


## Kartki od bieżącej do poprzedzającej cel zsuwają się po kolei; cel leży na spodzie.
func _forward(from: String) -> void:
	var fly := _trim(keys.slice(keys.find(from), keys.find(key)), true)
	for i in range(fly.size() - 1, -1, -1):
		_raise(fly[i])
	_fly(fly, 0.0, 1.0, key)


## Kartki wsuwają się z prawej, ostatnia – cel – kładzie się na wierzchu.
func _back(from: String) -> void:
	var list := keys.slice(keys.find(key), keys.find(from))
	list.reverse()
	var fly := _trim(list, false)
	_raise(from)
	for k in fly:
		_raise(k)
		_pose(1.0, k)
	_fly(fly, 1.0, 0.0, from)


## Najwyżej RIFFLE kartek: zawsze ta z wierzchu (w przód) albo docelowa (w tył) + najbliższe drugiego końca.
func _trim(list: Array, keep_first: bool) -> Array[String]:
	var out: Array[String] = []
	out.assign(list if list.size() <= RIFFLE else ([list[0]] + list.slice(1 - RIFFLE) if keep_first
		else list.slice(0, RIFFLE - 1) + [list[-1]]))
	return out


func _raise(k: String) -> void:
	(pages[k] as StaffFilePage).visible = true
	_stack.move_child(pages[k], -1)


func _fly(fly: Array[String], a: float, b: float, under: String) -> void:
	var below: StaffFilePage = pages[under]
	below.visible = true
	if a < b:
		_stack.move_child(below, 0)
	_tw = create_tween().set_parallel(true)
	for i in fly.size():
		var p: StaffFilePage = pages[fly[i]]
		p.z_index = 2  # nad otwartą zakładką
		p.set_lifted(true)
		if i > 0:
			_tw.tween_callback(AudioHub.play.bind("card_flip")).set_delay(i * STAGGER_S)
		_tw.tween_method(_pose.bind(fly[i]), a, b, TURN_S).set_delay(i * STAGGER_S) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN if a < b else Tween.EASE_OUT)
	_tw.tween_method(below.set_shade, SHADE if a < b else 0.0, 0.0 if a < b else SHADE,
		TURN_S + STAGGER_S * (fly.size() - 1))
	_tw.chain().tween_callback(_finish)


## Kartka wysunięta z segregatora: 0 – na oczkach, 1 – poza ekranem.
func _pose(off: float, k: String) -> void:
	var p: StaffFilePage = pages[k]
	p.position = OUT * off
	p.rotation = TILT * off
