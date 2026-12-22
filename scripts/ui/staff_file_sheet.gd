# StaffFileSheet – segregator w AKTACH PRACOWNIKA: stos kartek (StaffFilePage), widać jedną. `show_page` wertuje:
# w przód kartki odwracają się wokół oczek przy lewej krawędzi i odsłaniają następną, w tył wracają na wierzch.
# Daleki skok przerzuca najwyżej RIFFLE kartek jedna za drugą. Oczka
# segregatora leżą na kartce, a na czas wertowania znikają. „Ogranicz ruch” – krótkie przenikanie.
# Tylko wygląd – treść kartek podaje ekran (scar_tree_screen.gd).
class_name StaffFileSheet
extends Control

signal turned(key: String)  # kartka leży na wierzchu

const TURN_S := 0.30  # ROBOCZE
const STAGGER_S := 0.07
const FADE_S := 0.15
const RIFFLE := 3
const SPINE := Vector2(20, 418)  # oś obrotu: środkowe oczko (px kartki)
const LIFT := 0.14  # skos – uniesiony brzeg kartki
const SHADE := 0.45
const EYELETS: Array[float] = [150.0, 418.0, 686.0]
const EYELET := Vector2(26, 26)

var key := ""
var keys: Array[String] = []
var pages: Dictionary = {}  # klucz → StaffFilePage
var _hinges: Dictionary = {}  # klucz → Node2D (oś obrotu kartki)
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
	_eyelets.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_eyelets)
	for y in EYELETS:
		var e := UiAssets.boxed(&"staff_file_eyelet", EYELET)
		e.position = Vector2(SPINE.x, y) - EYELET * 0.5
		_eyelets.add_child(e)


func add_page(page: StaffFilePage) -> void:
	var h := Node2D.new()
	h.name = "Hinge_" + page.key
	h.position = SPINE
	h.visible = false
	page.position = -SPINE
	h.add_child(page)
	_stack.add_child(h)
	keys.append(page.key)
	pages[page.key] = page
	_hinges[page.key] = h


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
	if from == "" or not animate:
		_settle()
		turned.emit(key)
		return
	if Settings.reduce_motion:
		_crossfade(from)
	elif keys.find(to) > keys.find(from):
		_forward(from)
	else:
		_back(from)


## Kończy ruch: na wierzchu tylko bieżąca kartka, prosto i w pełnym świetle.
func _settle() -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_tw = null
	_eyelets.visible = true
	for k: String in _hinges:
		(_hinges[k] as Node2D).visible = k == key
		(_hinges[k] as Node2D).modulate.a = 1.0
		_pose(0.0, k)
		(pages[k] as StaffFilePage).set_shade(0.0)


func _finish() -> void:
	_settle()
	turned.emit(key)


func _crossfade(from: String) -> void:
	var h: Node2D = _hinges[key]
	(_hinges[from] as Node2D).visible = true
	h.visible = true
	_stack.move_child(h, -1)
	h.modulate.a = 0.0
	_tw = create_tween()
	_tw.tween_property(h, "modulate:a", 1.0, FADE_S)
	_tw.tween_callback(_finish)


## Kartki od bieżącej do poprzedzającej cel odwracają się po kolei; cel leży na spodzie.
func _forward(from: String) -> void:
	var fly := _trim(keys.slice(keys.find(from), keys.find(key)), true)
	for i in range(fly.size() - 1, -1, -1):
		_raise(fly[i])
	_fly(fly, 0.0, PI * 0.5, key)


## Kartki wracają zza oczek, ostatnia – cel – kładzie się na wierzchu.
func _back(from: String) -> void:
	var list := keys.slice(keys.find(key), keys.find(from))
	list.reverse()
	var fly := _trim(list, false)
	_raise(from)
	for k in fly:
		_raise(k)
		_pose(PI * 0.5, k)
	_fly(fly, PI * 0.5, 0.0, from)


## Najwyżej RIFFLE kartek: zawsze ta z wierzchu (w przód) albo docelowa (w tył) + najbliższe drugiego końca.
func _trim(list: Array, keep_first: bool) -> Array[String]:
	var out: Array[String] = []
	out.assign(list if list.size() <= RIFFLE else ([list[0]] + list.slice(1 - RIFFLE) if keep_first
		else list.slice(0, RIFFLE - 1) + [list[-1]]))
	return out


func _raise(k: String) -> void:
	(_hinges[k] as Node2D).visible = true
	_stack.move_child(_hinges[k], -1)


func _fly(fly: Array[String], a: float, b: float, under: String) -> void:
	_eyelets.visible = false
	(_hinges[under] as Node2D).visible = true
	if a < b:
		_stack.move_child(_hinges[under], 0)
	_tw = create_tween().set_parallel(true)
	for i in fly.size():
		if i > 0:
			_tw.tween_callback(AudioHub.play.bind("card_flip")).set_delay(i * STAGGER_S)
		_tw.tween_method(_pose.bind(fly[i]), a, b, TURN_S).set_delay(i * STAGGER_S) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN if a < b else Tween.EASE_OUT)
	var below: StaffFilePage = pages[under]
	_tw.tween_method(below.set_shade, SHADE if a < b else 0.0, 0.0 if a < b else SHADE,
		TURN_S + STAGGER_S * (fly.size() - 1))
	_tw.chain().tween_callback(_finish)


## Kartka obrócona o `angle` wokół grzbietu (0 – leży, π/2 – stoi pionowo): zwężenie, uniesiony brzeg, cień.
func _pose(angle: float, k: String) -> void:
	var h: Node2D = _hinges[k]
	h.transform = Transform2D(Vector2(maxf(cos(angle), 0.004), -sin(angle) * LIFT), Vector2(0, 1), SPINE)
	(pages[k] as StaffFilePage).set_shade(sin(angle) * SHADE)
