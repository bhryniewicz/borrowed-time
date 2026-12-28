# ReelLeftPipes – skrzynia rozdzielcza z rurami po lewej stronie automatu (autor 26.12.2026: wariant B). Dziecko górnej
# ramy panelu (`Frame`), więc leży na murze pod bębnami, licznikiem, walutami i wajchą, a rama bonusowa i bitewna
# zasłaniają ją razem ze zwykłą. Autor 28.12.2026: bez rury i dźwigni przy zegarze.
# Spoczynek = klatka 0; gdy jadą bębny – pętla `_spin` (po zatrzymaniu dochodzi do końca obiegu), każdy pokaz
# wygranej – raz `_win`. Tempo i miejsce z data/assets.json. „Ogranicz ruch”: stoi.
extends Control

const REST := &"reel_left_pipes_b"
const SPIN := &"reel_left_pipes_b_spin"
const WIN := &"reel_left_pipes_b_win"

var grid: ReelGrid

var _anim := REST
var _t := 0.0
var _frame := 0


func _init() -> void:
	name = "LeftPipes"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var at: Array = UiAssets.entry(REST)["at"]
	position = Vector2(float(at[0]), float(at[1]))
	size = _cell()
	UiAssets.apply_filter(self, REST)


func _ready() -> void:
	set_process(false)  # tu, nie w _init: silnik włącza _process przy wejściu do drzewa
	grid.spin_started.connect(_play.bind(SPIN))
	grid.cue.connect(func(n: StringName, _d: Dictionary) -> void:
		if n == &"show":
			_play(WIN))


## Trwająca taśma (REST – spoczynek) i jej klatka – dla testów.
func anim() -> StringName:
	return _anim


func frame() -> int:
	return _frame


func _play(id: StringName) -> void:
	if Settings.reduce_motion:
		id = REST
	_anim = id
	_t = 0.0
	_frame = 0
	set_process(id != REST)
	queue_redraw()


func _process(delta: float) -> void:
	if _anim == REST:
		return
	var e := UiAssets.entry(_anim)
	_t += delta
	var k := int(_t * float(e["fps"]))
	var n := int(e["frames"])
	if Settings.reduce_motion or (k >= n and not (_anim == SPIN and grid.spinning)):
		_play(REST)
		return
	if k >= n:
		_t -= float(n) / float(e["fps"])
		k %= n
	if k != _frame:
		_frame = k
		queue_redraw()


func _draw() -> void:
	draw_texture_rect_region(UiAssets.texture(_anim), Rect2(Vector2.ZERO, size), Rect2(Vector2(size.x * _frame, 0), size))


static func _cell() -> Vector2:
	var c: Array = UiAssets.entry(REST)["cell_size"]
	return Vector2(float(c[0]), float(c[1]))
