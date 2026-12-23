# MenuTitle – ZNAK FIRMOWY „UNDEVIL INC.” na menu głównym (21.12.2026, decyzja autora: czerwony tusz jak pieczątki,
# bez tła, „nabity” na ekran; nazwa robocza gry). Tekstury `menu_logo_s2` i `_glow` (blend ADD) z gen_menu_logo.py.
# Nabicie (`stamp()`): gest pieczątki z wejścia do poziomu (LevelEnterStamp – stamtąd czas spadania, krzywa, skala,
# zatrzymanie, odskok i tabela wstrząsu): znak spada z dużej skali, lekko obrócony, z gęstniejącym cieniem, uderza –
# klatka stoi FREEZE_S z dociśniętym znakiem – potem odskok i wstrząs kadru, a odcisk zostaje i przez WET_S schnie
# (jaśniejszy tusz → zwykły). Bez rozbryzgów, pyłu, iskier i błysku (decyzja autora). `landed` w chwili uderzenia.
# `place()` – znak od razu na miejscu (powrót do menu, „Ogranicz ruch”); wołane w trakcie nabicia = kończy je od razu.
# Spoczynek: co EMBER_EVERY s żar spod znaku.
class_name MenuTitle
extends Node2D

signal landed

const K := preload("res://scripts/ui/j4/reel_win_fx_kit.gd")
const LOGO := &"menu_logo_s2"
const SCALE := 0.64
const TILT := -0.022  # rad – odcisk lekko nierówny
## Oś czasu menu (s): zaczyna się od START_AT, żeby tabliczki (BTN_AT menu) ruszały tuż po uderzeniu, a cały start
## trwał ok. 1 s.
const START_AT := 0.44
const HIT_AT := 0.74
const FALL_AT := HIT_AT - (LevelEnterStamp.HIT_AT - LevelEnterStamp.FALL_AT)
const FREEZE_S := LevelEnterStamp.HIT_STOP
const LIFT_S := LevelEnterStamp.LIFT_S
const END_AT := 1.4  # koniec ruchu znaku (= INTRO_S menu)
const FALL_POW := 2.4
const FROM_SCALE := LevelEnterStamp.FALL_SCALE
const FROM_TILT := deg_to_rad(LevelEnterStamp.STAMP_ROT)
const FROM_OFF := Vector2(0, 150)  # w dół – powiększony znak mieści się w kadrze
const PRESS := 0.055  # docisk w zatrzymanej klatce (ułamek skali)
const BOUNCE := 0.025  # odskok ponad rozmiar końcowy
const SHAKE_GAIN := 1.5  # tło większe niż kartka zlecenia
const WET := 0.55  # o ile jaśniejszy świeży tusz
const WET_S := 0.45
const EMBER_EVERY := 0.45
const EMBER_DELAY := 1.2  # pierwszy żar dopiero po wyschnięciu odcisku

## Dźwięk uderzenia (data/audio.json; 23.12.2026: własny stempel tytułu, warianty `title_stamp`, `title_stamp_2`).
static var sfx_hit := "title_stamp"

## Przesunięcie kadru w tej klatce (menu przekazuje je tłu).
var shake := Vector2.ZERO

var _t := 0.0  # z zatrzymaną klatką
var _playing := false
var _hit := false
var _logo: Sprite2D
var _shadow: Sprite2D
var _parts: ReelWinFxParts
var _next_ember := 0.0
var _n := 0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_shadow = _sprite(LOGO, "Shadow")
	_logo = _sprite(LOGO, "Logo")
	_parts = ReelWinFxParts.new()
	_parts.name = "Parts"
	_parts.salt = 7
	add_child(_parts)
	place()


func _sprite(id: StringName, n: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.name = n
	s.texture = UiAssets.texture(id, Vector2i(1240, 400))
	add_child(s)
	return s


## Rozmiar znaku na ekranie (px).
func letters() -> Vector2:
	return _logo.texture.get_size() * SCALE


func playing() -> bool:
	return _playing


## Czas osi menu (s, od START_AT; stoi w zatrzymanej klatce) – menu wsuwa po nim przyciski.
func time() -> float:
	return _t if _t < HIT_AT else maxf(HIT_AT, _t - FREEZE_S)


## Uderzenie od nowa. „Ogranicz ruch” – od razu na miejscu.
## `lead` – tyle sekund ciemnego kadru przed lotem znaku (sygnał startu gry).
func stamp(lead := 0.0) -> void:
	if Settings.reduce_motion:
		place()
		return
	_t = START_AT - lead
	_hit = false
	_playing = true
	_parts.clear()
	_apply()


## Logo na miejscu bez ruchu; przerwane w locie nabicie kończy się od razu (z dźwiękiem).
func place() -> void:
	if _playing and not _hit:
		_impact()
	_hit = true
	_t = END_AT + FREEZE_S
	_rest()


func _rest() -> void:
	_playing = false
	_next_ember = _t + EMBER_DELAY
	shake = Vector2.ZERO
	_shadow.visible = false
	_logo.visible = true
	_logo.modulate = Color.WHITE
	_logo.position = Vector2.ZERO
	_logo.scale = Vector2.ONE * SCALE
	_logo.rotation = TILT


func _process(delta: float) -> void:
	_t += minf(delta, 1.0 / 20.0)  # zacięcie przy wczytaniu nie zjada animacji
	if not _playing:
		_idle()
	elif time() >= END_AT:
		_rest()
	else:
		_apply()


func _apply() -> void:
	if _t < HIT_AT:
		_fall(pow(K.seg(_t, FALL_AT, HIT_AT), FALL_POW))
		return
	if not _hit:
		_hit = true
		_impact()
	var after := time() - HIT_AT  # 0 przez całą zatrzymaną klatkę
	_shadow.visible = false
	_logo.visible = true
	_logo.position = Vector2.ZERO
	_logo.rotation = TILT
	# docisk → odskok → rozmiar końcowy
	var u := K.seg(after, 0.0, LIFT_S)
	_logo.scale = Vector2.ONE * SCALE * (1.0 - PRESS * pow(1.0 - u, 3.0) + BOUNCE * sin(u * PI) * (1.0 - u))
	var wet := 1.0 + WET * (1.0 - smoothstep(0.0, WET_S, after))
	_logo.modulate = Color(wet, wet, wet)
	shake = _shake(after)


## Lot: `f` 0 → 1 (już po krzywej przyspieszenia).
func _fall(f: float) -> void:
	_logo.visible = _t > FALL_AT
	_logo.scale = Vector2.ONE * SCALE * lerpf(FROM_SCALE, 1.0, f)
	_logo.rotation = lerpf(FROM_TILT, TILT, f)
	_logo.position = FROM_OFF * (1.0 - f)
	_logo.modulate = Color(1, 1, 1, K.seg(_t, FALL_AT, FALL_AT + 0.05))
	_shadow.visible = _logo.visible
	_shadow.scale = _logo.scale * lerpf(1.15, 1.0, f)
	_shadow.rotation = _logo.rotation
	_shadow.position = _logo.position + Vector2(20, 50) * (1.0 - f)
	_shadow.modulate = Color(Pal.INK, 0.6 * f)
	shake = Vector2.ZERO


## Wstrząs dopiero po zatrzymaniu klatki (tabela LevelEnterStamp).
func _shake(after: float) -> Vector2:
	var i := int(after / LevelEnterStamp.SHAKE_STEP)
	if _t < HIT_AT + FREEZE_S or i >= LevelEnterStamp.SHAKE.size():
		return Vector2.ZERO
	return LevelEnterStamp.SHAKE[i] * SHAKE_GAIN


func _impact() -> void:
	landed.emit()
	AudioHub.play(sfx_hit)


func _idle() -> void:
	if Settings.reduce_motion or _t < _next_ember:
		return
	_next_ember = _t + EMBER_EVERY
	_n += 1
	var h := letters() * 0.5
	var x := (K.hash01(_n, 3) * 2.0 - 1.0) * h.x * 0.9
	_parts.burst(&"ember", Vector2(x, h.y * 0.9), 2, Vector2.UP, 0.6, Vector2(25, 80), Vector2(1.4, 2.6),
		Vector2(3, 7), Vector2(60, 4))
