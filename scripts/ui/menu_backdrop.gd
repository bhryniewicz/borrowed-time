# MenuBackdrop – tło ekranu startowego (Z16, D211). Od 21.11.2026 (ROBOCZE, próba autora): pętla „cmentarz”
# (`menu_graveyard_loop`, 48 klatek z art/menu/cmentarz-petla.gif) w skali „cover” na cały ekran (aspect expand),
# filtr z manifestu. Poprzednia wersja (rozmyta Piwnica + klepsydry + shader `menu_backdrop`) – w historii git.
# `kick()` – wstrząs kadru przy nabiciu znaku (MenuTitle); w spoczynku kadr bez zmian.
# Od 22.12.2026 nieruchoma grafika autora `menu_office` (biuro firmy); pętla i shader `menu_green_dim` odłożone.
# Od 1.01.2027 (autor: „leciutko animowana, ale dalej ta sama grafika”) menu główne włącza `alive`: shader
# menu_alive.gdshader porusza samą ilustrację (świece, światło okien, mgła, chorągwie, żyrandol, oddech urzędników,
# paralaksa za myszą), a nad świecami lecą iskry. Liczby: balance.json → ui.menu_anim. Ustawienia itp. – obraz stoi.
# „Ogranicz ruch”: obraz bez materiału, dokładnie jak plik.
# Nic nie liczy, nie czyta stanu gry.
class_name MenuBackdrop
extends Control

const LOOP := &"menu_graveyard_loop"
## Tło od autora (22.12.2026): nieruchome biuro firmy; pętla cmentarza zostaje w zasobach.
const STILL := &"menu_office"
const SHADER := preload("res://shaders/menu_alive.gdshader")
const FOG := &"boss_splash_fog"
const CFG := "ui.menu_anim."
## Czubki świec (px ilustracji), wielkość ich iskier i głębia (jak w mapie – iskry idą za świecą w paralaksie).
const EMBERS: Array[Vector4] = [
	Vector4(323, 690, 1.0, 0.55), Vector4(1006, 805, 1.25, 0.9), Vector4(1790, 646, 1.0, 0.4)]
const DEPTH_REST := 0.3  # ta głębia stoi w miejscu (shader: dm.r - 0.3)
const EMBER_RISE := 92.0
const EMBER_S := 5.0
const EMBER_A := 0.55

## Zegar pętli wspólny dla całej gry – po powrocie do menu ruch idzie dalej.
static var _clock := 0.0

## Lekki ruch ilustracji (tylko menu główne).
var alive := false

var _art: TextureRect
var _off := Vector2.ZERO
var _zoom := 1.0
var _mat: ShaderMaterial
var _sparks: Control
var _amount := 0.0
var _look := Vector2.ZERO
var _shift := Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	var base := ColorRect.new()
	base.color = Pal.VOID
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)
	_art = TextureRect.new()
	_art.name = "Graveyard"
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.texture = UiAssets.texture(STILL)
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	UiAssets.apply_filter(_art, STILL)
	add_child(_art)
	resized.connect(_layout)
	_layout()
	if alive and bool(DB.balance.get_value(CFG + "on", false)):
		_build_motion()
	set_process(_mat != null)


func _build_motion() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	for m: String in ["depth", "sway", "light"]:
		_mat.set_shader_parameter(StringName(m + "_map"), UiAssets.texture(StringName("%s_%s" % [STILL, m])))
	_mat.set_shader_parameter(&"fog", UiAssets.texture(FOG))
	for k: String in ["loop_s", "sway_px", "sway_s", "clerk_s", "flame_px", "candle", "mist", "dust", "vignette"]:
		_mat.set_shader_parameter(StringName(k), _num(k))
	_mat.set_shader_parameter(&"window_light", _num("window"))
	_mat.set_shader_parameter(&"clerk_px", _pair("clerk_px"))
	_sparks = Control.new()
	_sparks.name = "Embers"
	_sparks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sparks.draw.connect(_draw_embers)
	_art.add_child(_sparks)


static func _num(key: String) -> float:
	return float(DB.balance.get_value(CFG + key, 0.0))


static func _pair(key: String) -> Vector2:
	var a: Array = DB.balance.get_value(CFG + key, [0.0, 0.0])
	return Vector2(float(a[0]), float(a[1]))


## Ruch narasta od nieruchomego obrazu (`fade_s`), więc nic nie przeskakuje przy wejściu do menu.
func _process(delta: float) -> void:
	if Settings.reduce_motion:
		_art.material = null
		_sparks.hide()
		_amount = 0.0
		return
	_art.material = _mat
	_sparks.show()
	var loop_s := maxf(_num("loop_s"), 1.0)
	_clock = fposmod(_clock + delta, loop_s)
	_amount = minf(_amount + delta / maxf(_num("fade_s"), 0.01), 1.0)
	var view := get_viewport_rect().size
	var mouse := (get_viewport().get_mouse_position() / view * 2.0 - Vector2.ONE).clampf(-1.0, 1.0)
	_look = _look.lerp(-mouse, 1.0 - exp(-delta * _num("look_ease")))
	var turn := TAU * _clock / loop_s * maxf(roundf(loop_s / maxf(_num("drift_s"), 1.0)), 1.0)
	var drift := Vector2(sin(turn), sin(turn * 2.0 + 0.8)) * _pair("drift_px")
	_mat.set_shader_parameter(&"loop", _clock / loop_s)
	_mat.set_shader_parameter(&"amount", smoothstep(0.0, 1.0, _amount))
	_shift = _look * _pair("look_px") + drift
	_mat.set_shader_parameter(&"look", _shift)
	_mat.set_shader_parameter(&"push", _num("push") * (0.5 - 0.5 * cos(turn)))
	_sparks.queue_redraw()


## Iskry ze świec: każda leci własnym torem, gaśnie w górze; całkowita liczba lotów na pętlę.
func _draw_embers() -> void:
	var loop_s := maxf(_num("loop_s"), 1.0)
	var n := int(_num("embers"))
	for c in EMBERS.size():
		var at := EMBERS[c]
		var move := _shift * (at.w - DEPTH_REST) * _amount
		for i in n:
			var id := float(c * n + i)
			var trips := roundf(loop_s / (EMBER_S + fposmod(id * 1.7, 3.0)))
			var p := fposmod(_clock / loop_s * trips + id * 0.381, 1.0)
			var bend := sin(p * (5.0 + fposmod(id, 3.0)) + id * 2.1) * 9.0 * p
			var pos := Vector2(at.x + bend, at.y - EMBER_RISE * at.z * p * (0.7 + 0.1 * fposmod(id * 1.3, 4.0)))
			var a := EMBER_A * smoothstep(0.0, 0.12, p) * pow(1.0 - p, 1.5) * _amount
			_sparks.draw_circle(pos + move, at.z * (1.5 - 0.6 * p), Color(Pal.ALARM, a), true, -1.0, true)


## Kadr przy uderzeniu: przesunięcie (px) i przybliżenie (1 = spoczynek; w ruchu tyle, by brzeg nie wyjechał).
func kick(off: Vector2, zoom: float) -> void:
	_off = off
	_zoom = maxf(zoom, 1.0 + 2.0 * maxf(absf(off.x) / maxf(size.x, 1.0), absf(off.y) / maxf(size.y, 1.0)))
	_layout()


## „Cover”: jedna skala, kadr wyśrodkowany, nadmiar przycięty (clip_contents).
func _layout() -> void:
	if _art == null:
		return
	var fs := Vector2(_art.texture.get_size())
	var k := maxf(size.x / fs.x, size.y / fs.y) * _zoom
	_art.custom_minimum_size = Vector2.ZERO
	_art.size = (fs * k).round()
	_art.position = ((size - _art.size) * 0.5 + _off).round()
	if _sparks != null:
		_sparks.scale = _art.size / fs
