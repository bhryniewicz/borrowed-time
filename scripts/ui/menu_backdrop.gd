# MenuBackdrop – tło ekranu startowego (Z16, D211). Od 21.11.2026 (ROBOCZE, próba autora): pętla „cmentarz”
# (`menu_graveyard_loop`, 48 klatek z art/menu/cmentarz-petla.gif) w skali „cover” na cały ekran (aspect expand),
# filtr z manifestu. Poprzednia wersja (rozmyta Piwnica + klepsydry + shader `menu_backdrop`) – w historii git.
# `kick()` – wstrząs kadru przy nabiciu znaku (MenuTitle); w spoczynku kadr bez zmian.
# Od 22.12.2026 nieruchoma grafika autora `menu_office` (biuro firmy); pętla i shader `menu_green_dim` odłożone.
# Od 1.01.2027 (autor: „leciutko animowana, ale dalej ta sama grafika”) menu główne włącza `alive`: shader
# menu_alive.gdshader porusza samą ilustrację (świece, światło okien, mgła, chorągwie, żyrandol, oddech urzędników,
# paralaksa za myszą), a nad świecami lecą iskry. Liczby: balance.json → ui.menu_anim. Ustawienia itp. – obraz stoi.
# 1.01.2027, 2. podejście (autor: „większe animacje”, „lampy żółte zamiast czerwonych”): świece są złote w samym pliku
# (art/v3/menu_anim/gen_menu_gold.py), więc także w Ustawieniach i Twórcach; ruch wyraźny: języki ognia, smugi z okien,
# gęsta mgła, płynący kadr i rzadkie zdarzenia (podmuch, mrugnięcie świecy, cień za oknem, lecąca kartka).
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
const ART_SIZE := Vector2(1920, 1080)
const BLINK_LAMP := 0  # lewa świeca – z dala od napisów
## Świece: knot (px ilustracji), wielkość ognia i głębia (jak w mapie – iskry idą za świecą w paralaksie).
const FLAMES: Array[Vector4] = [
	Vector4(323, 703, 1.0, 0.55), Vector4(1006, 821, 0.8, 0.9), Vector4(1790, 661, 1.0, 0.4),
	Vector4(914, 727, 0.7, 0.38)]
const PHASES: Array[float] = [0.05, 0.42, 0.79, 0.21]
const DEPTH_REST := 0.3  # ta głębia stoi w miejscu (shader: dm.r - 0.3)
const EMBER_S := 4.0
## Kartka: skąd i dokąd leci, pół boków (px ilustracji).
const SHEET_FROM := Vector2(640, 330)
const SHEET_TO := Vector2(250, 1010)
const SHEET_HALF := Vector2(20, 27)
## Cień za oknem idzie między tymi x.
const PASS_X := Vector2(210, 740)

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
var _pan := Vector2.ZERO
var _zoom_in := 1.0
var _gust := 0.0
var _dot: GradientTexture2D  # miękka kropka iskry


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
	for k: String in ["loop_s", "sway_px", "sway_s", "clerk_s", "flame_px", "flame_h", "candle", "halo", "mist", "dust",
			"beam", "over", "vignette"]:
		_mat.set_shader_parameter(StringName(k), _num(k))
	_mat.set_shader_parameter(&"window_light", _num("window"))
	_mat.set_shader_parameter(&"clerk_px", _pair("clerk_px"))
	_mat.set_shader_parameter(&"gold", Pal.GOLD)
	var wicks: Array[Vector4] = []
	for i in FLAMES.size():
		wicks.append(Vector4(FLAMES[i].x, FLAMES[i].y, FLAMES[i].z, PHASES[i]))
	_mat.set_shader_parameter(&"flames", wicks)
	for k: String in ["quiet", "quiet_logo"]:
		var box := _quiet(k)
		var mid := box.get_center()
		_mat.set_shader_parameter(StringName(k), Vector4(mid.x, mid.y, box.size.x * 0.5, box.size.y * 0.5))
	_sparks = Control.new()
	_sparks.name = "Embers"
	_sparks.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var soft := Gradient.new()
	soft.set_color(0, Color.WHITE)
	soft.set_color(1, Color(Color.WHITE, 0.0))
	_dot = GradientTexture2D.new()
	_dot.gradient = soft
	_dot.width = 32
	_dot.height = 32
	_dot.fill = GradientTexture2D.FILL_RADIAL
	_dot.fill_from = Vector2(0.5, 0.5)
	_dot.fill_to = Vector2(1.0, 0.5)
	_sparks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sparks.draw.connect(_draw_embers)
	_art.add_child(_sparks)


static func _num(key: String) -> float:
	return float(DB.balance.get_value(CFG + key, 0.0))


static func _pair(key: String) -> Vector2:
	var a: Array = DB.balance.get_value(CFG + key, [0.0, 0.0])
	return Vector2(float(a[0]), float(a[1]))


## Napisy menu (px ekranu 1920×1080): iskry, kurz i kartka omijają to miejsce.
static func _quiet(key := "quiet") -> Rect2:
	var a: Array = DB.balance.get_value(CFG + key, [0.0, 0.0, 0.0, 0.0])
	return Rect2(float(a[0]), float(a[1]), float(a[2]), float(a[3]))


## Rzadkie zdarzenie [co ile s, jak długo, pierwszy raz w pętli]: postęp 0…1 albo -1, gdy nic się nie dzieje.
static func _event(key: String) -> float:
	var a: Array = DB.balance.get_value(CFG + key, [0.0, 0.0, 0.0])
	if float(a[1]) <= 0.0:
		return -1.0
	var loop_s := maxf(_num("loop_s"), 1.0)
	var every := loop_s / maxf(roundf(loop_s / maxf(float(a[0]), 1.0)), 1.0)
	var t := fposmod(_clock - float(a[2]), every) / float(a[1])
	return t if t < 1.0 else -1.0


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
	var over := _num("over")
	var turn2 := turn + PI * 0.5
	var pan := Vector2(sin(turn2), sin(turn2 * 2.0)) * _pair("pan_px") + _look * _pair("pan_look_px")
	pan = pan.clamp(ART_SIZE * -0.5 * over, ART_SIZE * 0.5 * over)
	_mat.set_shader_parameter(&"pan", pan)
	_zoom_in = 1.0 / maxf(1.0 - over * _amount, 0.01)
	_pan = pan * _amount
	_pose_events()
	_mat.set_shader_parameter(&"look", _shift)
	_mat.set_shader_parameter(&"push", _num("push") * (0.5 - 0.5 * cos(turn)))
	_sparks.queue_redraw()


func _pose_events() -> void:
	var p := _event("gust")
	_gust = sin(p * TAU * 1.5) * sin(p * PI) if p >= 0.0 else 0.0
	_mat.set_shader_parameter(&"gust", _gust)
	p = _event("blink")
	var deep := 0.0
	if p >= 0.0:  # przygasa, łapie, przygasa mocniej, wraca
		deep = maxf(0.6 * smoothstep(0.0, 0.1, p) * (1.0 - smoothstep(0.15, 0.3, p)),
			smoothstep(0.35, 0.45, p) * (1.0 - smoothstep(0.6, 1.0, p)))
	_mat.set_shader_parameter(&"dim_lamp", Vector2(BLINK_LAMP, deep))
	p = _event("passer")
	_mat.set_shader_parameter(&"passer", Vector2(lerpf(PASS_X.x, PASS_X.y, p), 1.0 if p >= 0.0 else 0.0))
	p = _event("sheet")
	_mat.set_shader_parameter(&"sheet_a", smoothstep(0.0, 0.1, p) * (1.0 - smoothstep(0.85, 1.0, p)))
	if p < 0.0:
		return
	# liść na wietrze: w bok i w dół na przemian, kartka kładzie się w stronę lotu
	var rock := sin(p * TAU * 2.5)
	var at := SHEET_FROM.lerp(SHEET_TO, p) + Vector2(rock * 95.0, absf(rock) * -34.0)
	var ang := 0.8 * cos(p * TAU * 2.5) + 0.55
	var flip := cos(p * TAU * 1.5 + 0.6)
	var ax := Vector2.from_angle(ang) * SHEET_HALF.x
	var ay := Vector2.from_angle(ang + PI * 0.5) * SHEET_HALF.y * flip
	_mat.set_shader_parameter(&"sheet_at", at)
	_mat.set_shader_parameter(&"sheet_axes", Vector4(ax.x, ax.y, ay.x, ay.y))


## Iskry ze świec: każda leci własnym torem, gaśnie w górze; całkowita liczba lotów na pętlę.
func _draw_embers() -> void:
	var loop_s := maxf(_num("loop_s"), 1.0)
	var n := int(_num("embers"))
	var rise := _num("ember_rise")
	var px := _num("ember_px")
	var text := _quiet()
	_sparks.draw_set_transform(ART_SIZE * 0.5 * (1.0 - _zoom_in) + _pan * _zoom_in, 0.0, Vector2.ONE * _zoom_in)
	for c in FLAMES.size():
		var at := FLAMES[c]
		var move := _shift * (at.w - DEPTH_REST) * _amount
		for i in n:
			var id := float(c * n + i)
			var trips := roundf(loop_s / (EMBER_S + fposmod(id * 1.7, 3.0)))
			var p := fposmod(_clock / loop_s * trips + id * 0.381, 1.0)
			var bend := (fposmod(id * 0.618, 1.0) - 0.5) * 14.0 + sin(p * (5.0 + fposmod(id, 3.0)) + id * 2.1) * 26.0 * p \
				+ _gust * 60.0 * p
			var up := rise * at.z * p * (0.6 + 0.16 * fposmod(id * 1.3, 4.0))
			var pos := Vector2(at.x + bend, at.y - 24.0 * at.z - up) + move
			var a := smoothstep(0.0, 0.08, p) * pow(1.0 - p, 1.2) * _amount
			a *= 0.75 + 0.25 * sin(_clock * 11.0 + id * 1.9)
			var gap := (pos - text.get_center()).abs() - text.size * 0.5
			a *= smoothstep(0.0, 40.0, maxf(gap.x, gap.y))
			if a < 0.01:
				continue
			var r := px * at.z * (0.6 + 0.4 * fposmod(id * 0.77, 1.0)) * (1.0 - 0.5 * p)
			_spark(pos, r * 5.0, Color(Pal.GOLD, a * 0.3))
			_spark(pos, r * 1.9, Color(Pal.GOLD.lerp(Pal.BONE, 0.35 * (1.0 - p)), a))


func _spark(at: Vector2, r: float, c: Color) -> void:
	_sparks.draw_texture_rect(_dot, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, c)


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
