# CoinTossView – rzut monetą firmy (autor 26.12.2026) w miejsce kręcącego się bębna: Dział Umów i premia na raporcie.
# Ekran przygasa, ciężka moneta leci w górę, obraca się, uderza w druk, odbija się, przewraca na drugą stronę i staje:
# awers – samo „×2” (wygrana), rewers – sam rogaty demon (przegrana; autor 27.12.2026).
# Pod monetą stoi skutek (`caption`).
# Wynik przychodzi z zewnątrz (logika rozstrzyga przed startem, scripts/systems/coin_toss.gd) – tu nic się nie losuje.
# Przebieg: run(won) → lot, uderzenie, odbicie, wynik → `finished`. Klik / Enter – od razu wynik. „Ogranicz ruch” –
# bez lotu, moneta od razu leży. Taśma `coin_toss`: 16 klatek pełnego obrotu (0 = ×2, 8 = demon) i cień.
extends Control

signal finished

const ART := &"coin_toss"
const TURN := 16  # klatek na pełny obrót
const SHADOW := 16  # klatka cienia
const Z := 20  # nad sztandarem ekranu
const DIM_A := 0.64
## czasy (s)
const DIM_S := 0.2
const FLY_S := 1.0
const HOP_S := 0.34  # odbicie z ostatnim przewrotem
const ROCK_S := 0.16  # dosiada
const SHOW_S := 1.0  # wynik stoi
const OUT_S := 0.22
const STILL_SHOW_S := 1.4  # „Ogranicz ruch”
## lot (px, skala)
const FROM := Vector2(-150, 330)
const FLY_H := 430.0
const FLY_ZOOM := 0.45
const HOP_H := 74.0
const HOP_ZOOM := 0.12
const SPINS := 4  # pełnych obrotów w locie
const REST_DEG := -5.0
const SHADOW_OFF := Vector2(10, 14)
const CAPTION_Y := 178.0
const CAPTION_PX := 40
const CAPTION_PAD := Vector2(28, 12)

var _at := Vector2.ZERO
var _won := false
var _t := -1.0  # < 0 – jeszcze nie ruszyła
var _end := -1.0  # chwila wyniku; < 0 – moneta jeszcze nie leży
var _hit := false
var _done := false
var _dim: ColorRect
var _group: Control
var _coin: Sprite2D
var _shadow: Sprite2D
var _plate: ColorRect  # ciemna tabliczka pod napisem
var _caption: Label


## `at` – punkt upadku (środek druku) we współrzędnych rodzica.
func _init(at: Vector2) -> void:
	name = "CoinToss"
	_at = at.round()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = Z
	_dim = ColorRect.new()
	_dim.color = Pal.VOID_DEEP
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.modulate.a = 0.0
	add_child(_dim)
	_group = Control.new()
	_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_group.modulate.a = 0.0
	add_child(_group)
	_shadow = _sprite(SHADOW)
	_coin = _sprite(0)
	_plate = ColorRect.new()
	_plate.color = Pal.VOID
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.visible = false
	_group.add_child(_plate)
	_caption = LevelPaper.ink("", CAPTION_PX, Pal.BONE, Rect2(), HORIZONTAL_ALIGNMENT_CENTER)
	_caption.add_theme_font_override(&"font", DocFont.BOLD)
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.visible = false
	_group.add_child(_caption)


func _sprite(at_frame: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = UiAssets.texture(ART, Vector2i(340, 340))
	s.hframes = maxi(1, int(UiAssets.entry(ART).get("frames", 1)))
	s.frame = mini(at_frame, s.hframes - 1)
	UiAssets.apply_filter(s, ART)
	_group.add_child(s)
	return s


## Start: wynik już jest – moneta leci tak, żeby stanąć na jego stronie.
func run(won: bool, caption := "") -> void:
	_won = won
	_caption.text = caption
	var px := (_caption.get_minimum_size() + CAPTION_PAD * 2.0).ceil()
	_plate.position = (_at + Vector2(-px.x * 0.5, CAPTION_Y)).round()
	_plate.size = px
	_caption.position = _plate.position
	_caption.size = px
	_t = 0.0
	if Settings.reduce_motion:
		_land()
	else:
		AudioHub.play("skill_blood_rain_cast", {"pitch": 0.9})
	_pose()


## Klik w trakcie: od razu wynik, potem zwykła chwila na przeczytanie.
func skip() -> bool:
	if _done or _t < 0.0:
		return false
	if not landed():
		_land()
		_pose()
	return true


## Moneta leży.
func landed() -> bool:
	return _end >= 0.0


## Strona, na którą moneta spada / na której leży.
func front_won() -> bool:
	return _won


## Klatka obrotu na wierzchu (0–15).
func face() -> int:
	return _coin.frame


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		skip()


func _process(delta: float) -> void:
	if _t < 0.0 or _done:
		return
	_t += delta
	if not landed():
		if not _hit and _t >= FLY_S:
			_hit = true
			AudioHub.play("reel_stop_2_v3", {"pitch": 1.1})
		if _t >= FLY_S + HOP_S + ROCK_S:
			_land()
	_pose()
	var left := INF
	if landed():
		left = _end + (STILL_SHOW_S if Settings.reduce_motion else SHOW_S) + OUT_S - _t
	var a := clampf(minf(_t / DIM_S, left / OUT_S), 0.0, 1.0)
	_dim.modulate.a = DIM_A * a
	_group.modulate.a = clampf(left / OUT_S, 0.0, 1.0) if not Settings.reduce_motion else a
	if left <= 0.0:
		_done = true
		visible = false
		finished.emit()


## Położenie monety w chwili `_t`: lot („×2” na wierzchu na starcie), uderzenie stroną przeciwną do wyniku, przewrót.
func _pose() -> void:
	var home := 0 if _won else TURN / 2
	if landed():
		_place(_at, 0.0, 0.0, home, REST_DEG)
		return
	if _t < FLY_S:
		var u := _t / FLY_S
		var frames := SPINS * TURN + (home + TURN / 2) % TURN
		_place((_at + FROM).lerp(_at, u), 4.0 * u * (1.0 - u) * FLY_H, 4.0 * u * (1.0 - u) * FLY_ZOOM,
			int(u * frames), lerpf(14.0, REST_DEG * 2.0, u))
		return
	var h := (_t - FLY_S) / HOP_S
	if h < 1.0:
		_place(_at, 4.0 * h * (1.0 - h) * HOP_H, 4.0 * h * (1.0 - h) * HOP_ZOOM,
			home + TURN / 2 + int(h * TURN / 2.0), REST_DEG * (2.0 - h))
		return
	# dosiada: krawędź to z jednej, to z drugiej strony
	var k := (_t - FLY_S - HOP_S) / ROCK_S
	_place(_at, 0.0, 0.0, home + (1 if k < 0.35 else (-1 if k < 0.7 else 0)), REST_DEG)


func _place(ground: Vector2, height: float, zoom: float, at_frame: int, deg: float) -> void:
	_coin.frame = posmod(at_frame, TURN)
	_coin.position = ground - Vector2(0, height)
	_coin.scale = Vector2.ONE * (1.0 + zoom)
	_coin.rotation_degrees = deg
	var up := height / FLY_H
	_shadow.position = ground + SHADOW_OFF * (1.0 + up * 3.0)
	_shadow.scale = Vector2.ONE * (1.0 - 0.3 * up)
	_shadow.modulate.a = 1.0 - 0.6 * up


func _land() -> void:
	_end = _t
	_caption.visible = _caption.text != ""
	_plate.visible = _caption.visible
	AudioHub.play("streak_up", {"pitch": 1.0 if _won else 0.7, "volume_db": 6.0})
	AudioHub.play("reel_payout_v3" if _won else "backfire")
