# MenuTitle – tytuł menu głównego w stylu okrzyków wygranych automatu (autor 18.12.2026: „napis fancy jak przy
# animacjach wygranych”). Wypieczona tekstura `menu_title` (+ lico `menu_title_face`; generator
# art/menu/gen_menu_title.py, krój „ostrze” wygranych v2) na ekranie przez ReelWinFxText (shader reel_winfx_text):
# kość z zaciekami krwi. Wejście (raz): wbicie z głębi ze smugą `scab` i rozżarzeniem przy uderzeniu + wyrzut żaru;
# potem spokojna pętla: oddech poświaty `blood` (heartbeat), połysk po skosie co SWEEP_EVERY s, żar i popiół
# unoszące się spod liter (ReelWinFxParts – CPUParticles2D, stałe ziarno). Kolory tylko tokeny i przejścia między nimi.
# „Ogranicz ruch”: statyczny tytuł z zanikiem (bez wbicia, połysku i cząstek).
class_name MenuTitle
extends Node2D

const K := preload("res://scripts/ui/j4/reel_win_fx_kit.gd")
const ID := &"menu_title"
const ID_FACE := &"menu_title_face"
const DELAY_S := 0.25  # ekran widać chwilę przed wbiciem
const LAND_S := 0.16  # czas wbicia
const FADE_S := 0.4  # zanik przy „Ogranicz ruch”
const SWEEP_EVERY := 4.5
const SWEEP_S := 0.9
const EMBER_EVERY := 0.3
const ASH_EVERY := 1.1
const MAX_W := 1240.0

var _t := 0.0
var _word: ReelWinFxText
var _parts: ReelWinFxParts
var _landed := false
var _next_ember := 0.0
var _next_ash := 0.0
var _n := 0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_word = ReelWinFxText.new()
	_word.name = "Word"
	_word.colors(Pal.BONE, Pal.BONE_SHADE, Pal.BLOOD, Pal.BLOOD, Pal.ALARM)
	add_child(_word)
	_parts = ReelWinFxParts.new()
	_parts.name = "Embers"
	_parts.salt = 7
	add_child(_parts)
	var face: Texture2D = UiAssets.texture(ID_FACE) if UiAssets.has_file(ID_FACE) else null
	_word.set_texture(UiAssets.texture(ID, Vector2i(1209, 168)), face)
	_word.set_burn(11.0, 0.0)
	_apply()


## Rozmiar liter na ekranie (px).
func letters() -> Vector2:
	return _word.letters() * _fit() if _word != null else Vector2.ZERO


func _fit() -> float:
	var l := _word.letters()
	return minf(1.0, MAX_W / l.x) if l.x > 0.0 else 1.0


## Od nowa (np. powrót na menu): wbicie jeszcze raz.
func restart() -> void:
	_t = 0.0
	_landed = false
	_next_ember = 0.0
	_next_ash = 0.0
	if _parts != null:
		_parts.clear()


func _process(delta: float) -> void:
	_t += delta
	_apply()


func _apply() -> void:
	if _word == null:
		return
	var fit := _fit()
	var ts := _t - DELAY_S
	_word.ghosts = []
	_word.main_off = Vector2.ZERO
	if Settings.reduce_motion:
		_word.main_scale = fit
		_word.alpha = K.seg(_t, 0.0, FADE_S)
		_word.look(0.0, -1.0, 0.45)
		return
	if ts < 0.0:
		_word.alpha = 0.0
		_word.main_scale = fit
		return
	# wbicie z głębi: skala 1.9 → 1 (out_expo), smuga sylwetek `scab`, uderzenie (punch) przy LAND_S
	var p := K.out_expo(ts / LAND_S)
	_word.main_scale = fit * (1.0 + 0.9 * (1.0 - p)) * (1.0 + K.punch(ts, LAND_S, 0.06, 0.09))
	_word.alpha = K.seg(ts, 0.0, 0.05)
	for g in range(4, 0, -1):
		var pg := K.out_expo((ts - 0.022 * g) / LAND_S)
		if ts >= 0.022 * g and pg < 0.999:
			_word.ghosts.append({"pos": Vector2.ZERO, "sc": fit * (1.0 + 0.9 * (1.0 - pg) + 0.12 * g),
				"col": Color(Pal.SCAB, 0.28 * (1.0 - pg))})
	var hot := K.punch(ts, LAND_S, 1.0, 0.12)
	var half := letters() * 0.5
	if not _landed and ts >= LAND_S:
		_landed = true
		_parts.burst(&"ember", Vector2(0, half.y * 0.4), 26, Vector2.UP, 1.4, Vector2(90, 320), Vector2(0.5, 1.2),
			Vector2(3, 7), Vector2(half.x * 0.9, 10))
		_parts.burst(&"ash", Vector2(0, half.y * 0.2), 14, Vector2.UP, 1.2, Vector2(40, 140), Vector2(0.8, 1.6),
			Vector2(3, 6), Vector2(half.x * 0.8, 12))
	# pętla: połysk co SWEEP_EVERY s, oddech poświaty, żar i popiół spod liter
	var sw := -1.0
	var lt := ts - 0.9
	if lt > 0.0:
		var ph := fmod(lt, SWEEP_EVERY)
		if ph < SWEEP_S:
			sw = ph / SWEEP_S
	_word.look(hot, sw, 0.5 + 0.22 * K.heartbeat(ts) + 0.6 * minf(hot, 1.0))
	if ts > LAND_S:
		if ts >= _next_ember:
			_next_ember = ts + EMBER_EVERY
			_n += 1
			var x := (K.hash01(_n, 3) * 2.0 - 1.0) * half.x * 0.85
			_parts.burst(&"ember", Vector2(x, half.y * 0.55), 3, Vector2.UP, 0.5, Vector2(30, 90), Vector2(1.4, 2.6),
				Vector2(3, 7), Vector2(60, 4))
		if ts >= _next_ash:
			_next_ash = ts + ASH_EVERY
			_n += 1
			var x2 := (K.hash01(_n, 5) * 2.0 - 1.0) * half.x * 0.8
			_parts.burst(&"ash", Vector2(x2, half.y * 0.5), 2, Vector2.UP, 0.7, Vector2(15, 45), Vector2(1.8, 3.0),
				Vector2(3, 5), Vector2(80, 4))
