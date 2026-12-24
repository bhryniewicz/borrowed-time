# GambleDraw – losowanie „wszystko albo nic” (autor 24.12.2026): ekran gaśnie, a obok druku kręci się sam bęben – ten
# sam StoneDrum co w Alembiku i bonusie, w swojej ramie i z zapadką, bez szafy, wajchy i napisów. Używają go Dział Umów
# (kajdany zerwane / czaszka ×2) i premia na raporcie (×2 / wykuty X). Pól jest tyle, ile wynosi szansa z danych.
# Wynik przychodzi z zewnątrz (logika rozstrzyga przed startem) – tu nic się nie losuje: taśma ma stały układ, a bęben
# staje na najbliższym możliwym polu z wynikiem. Przebieg: run(won) → przyciemnienie, obrót, wynik → `finished`.
# Klik / Enter – od razu wynik. „Ogranicz ruch” – bez obrotu, krótkie przenikanie z gotowym wynikiem.
class_name GambleDraw
extends Control

signal finished

const Z := 20  # nad sztandarem ekranu
const DIM_A := 0.9
## Kratka bębna 4 px ekranu zamiast 3 (= 1,33 rozmiaru z Alembiku): większy, a kratki dalej równe, z całych pikseli.
const CELL_PX := 4.0
const RING := 20  # pól na taśmie – podziałka szansy co 5%
const WIN := 1
const LOSE := 0
## czasy (s)
const DIM_S := 0.25
const START_AT := 0.35  # bęben rusza sam
const SHOW_S := 0.8  # wynik stoi
const OUT_S := 0.22
const STILL_SHOW_S := 1.2  # „Ogranicz ruch”

var _won := false
var _t := -1.0  # < 0 – jeszcze nie ruszyło
var _end := -1.0  # chwila wyniku; < 0 – bęben jeszcze nie stanął
var _done := false
var _stop := 0  # pole z wynikiem
var _cross := false  # przegrana to wykuty X zamiast znaku
var _seq := PackedByteArray()
var _dim: ColorRect
var _group: CanvasGroup  # bęben znika jako całość
var _drum: StoneDrum
var _beside: Control


## `chance` – szansa wygranej 0…1; `win` / `lose` – znaki pól (id z assets.json), pusty `lose` – wykuty X.
## `beside` – druk po prawej: bęben staje pośrodku pola na lewo od niego (bez druku – na środku ekranu).
func _init(chance: float, win: StringName, lose := &"", beside: Control = null) -> void:
	name = "GambleDraw"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = Z
	_seq = strip(chance)
	_beside = beside
	_cross = lose == &""
	_dim = ColorRect.new()
	_dim.color = Pal.VOID_DEEP
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.modulate.a = 0.0
	add_child(_dim)
	_group = CanvasGroup.new()
	_group.self_modulate.a = 0.0
	add_child(_group)
	_drum = StoneDrum.new()
	_drum.scale = Vector2.ONE * CELL_PX / StoneDrum.CELL
	var signs: Array[Texture2D] = [null if _cross else UiAssets.texture(lose), UiAssets.texture(win)]
	_drum.set_symbols(signs)
	_drum.field_of = _field
	_drum.landed.connect(_land)
	_drum.peg.connect(func(slow: float) -> void:
		AudioHub.play("tick", {"pitch": lerpf(1.5, 0.72, slow), "volume_db": lerpf(-2.0, 4.0, slow)}))
	_group.add_child(_drum)
	_drum.push()


## Taśma: tyle pól wygranej, ile wynosi szansa (co najmniej po jednym polu obu rodzajów), rozłożone równo.
static func strip(chance: float) -> PackedByteArray:
	var wins := clampi(roundi(chance * RING), 1, RING - 1)
	var out := PackedByteArray()
	for i in RING:
		out.append(WIN if (i + 1) * wins / RING > i * wins / RING else LOSE)
	return out


## Start: wynik już jest – bęben prowadzi do najbliższego pola z tym znakiem.
func run(won: bool) -> void:
	_won = won
	_stop = _drum.least()
	while _kind(_stop) != (WIN if won else LOSE):
		_stop += 1
	_t = 0.0
	_center()
	if Settings.reduce_motion:
		_drum.rest(_stop)
		_land()


## Klik w trakcie: od razu wynik, potem zwykła chwila na przeczytanie.
func skip() -> bool:
	if _done or _t < 0.0:
		return false
	if _end < 0.0:
		_drum.rest(_stop)
		_land()
	return true


## Bęben stanął.
func landed() -> bool:
	return _end >= 0.0


func front_won() -> bool:
	return _kind(roundi(_drum.turn)) == WIN


func _kind(at: int) -> int:
	return _seq[posmod(at, _seq.size())]


func _field(at: int) -> Vector2i:
	var k := _kind(at)
	return Vector2i(StoneDrum.EMPTY, StoneDrum.CROSS) if k == LOSE and _cross else Vector2i(k, StoneDrum.PLAIN)


func _center() -> void:
	var room := size
	if _beside != null:
		room.x = (get_global_transform().affine_inverse() * _beside.global_position).x
	_drum.position = (room * 0.5).round()


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		skip()


func _process(delta: float) -> void:
	if _t < 0.0 or _done:
		return
	var was := _t
	_t += delta
	if was < START_AT and _t >= START_AT and not landed():
		_drum.roll(_stop)
		AudioHub.play("reel_bonus_spin", {"pitch": 0.85})
	_drum.advance(delta)
	_center()
	_drum.position += _drum.shake()
	var left := INF
	if landed():
		left = _end + (STILL_SHOW_S if Settings.reduce_motion else SHOW_S) + OUT_S - _t
	var a := clampf(minf(_t / DIM_S, left / OUT_S), 0.0, 1.0)
	_dim.modulate.a = DIM_A * a
	_group.self_modulate.a = a
	if left <= 0.0:
		_done = true
		visible = false
		finished.emit()


func _land() -> void:
	_end = _t
	_drum.strike(Pal.GRACE if _won else Pal.ALARM, 0.6, 6.0, _won)
	AudioHub.play("stone_press", {"pitch": 1.0 if _won else 0.7})
	AudioHub.play("reel_payout_v3" if _won else "backfire")
