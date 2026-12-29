# PanelHood – głowa w kapturze w łuku nad bębnami (24.12.2026, autor: zamiast czaszki). Grafika z three.js
# (art/v3/three/panel_hood/) zakrywa czaszkę wpieczoną w ramę; światło z pustki twarzy: `panel_hood_fx` + shader
# panel_hood_glow. Poziom i barwę podaje PanelCrest (`level`, `kind`). Barwy są cztery, jak kamienie na wyborze postaci,
# każda z innym efektem w środku: biała – równe światło z bladymi promieniami, czerwona – ogień, zielona – wijące się
# opary, niebieska – te same opary. Chwilowe błyski maszyny (kręcenie, wygrana, „prawie trafione”) świecą w barwie
# klasy – `feed_class()`, start bonusu zawsze czerwony – `feed_alarm()`. „Ogranicz ruch”: efekt stoi.
class_name PanelHood
extends Control

const RECT := Rect2(160, 40, 200, 160)  # kadr grafiki (px panelu)
## środek pustki twarzy (px panelu) – stąd biją snopy na bębny
const VOID_C := Vector2(260, 124)
const FX_ID := &"panel_hood_fx"
const FADE_S := 0.12  # wygładzenie zmian poziomu i barwy
const CELL_B := 2.0
## „prawie trafione”: żar zostaje w głębi pustki (shader wylewa światło na kaptur dopiero powyżej ~0.55)
const NEAR_LVL := 0.5
## barwy klasy: [głębia, barwa, żar]; kolejność = `style` shadera: red, white, green, blue
const STYLES: Array[StringName] = [&"red", &"white", &"green", &"blue"]
const RAMPS := {
	&"red": [Pal.BLOOD, Pal.ALARM, Pal.BONE],
	&"white": [Pal.FLESH_DARK, Pal.BONE_SHADE, Pal.BONE],
	&"green": [Pal.GRACE_DARK, Pal.GRACE, Pal.BONE],
	&"blue": [Pal.VOLT_DARK, Pal.VOLT, Pal.BONE],
}

## wygląd: a – gładki render, b – piksele panelu
static var variant := &"a"

## światło własne (stan mocy klasy)
var level := 0.0
var kind: StringName = &"white"

var _fed := 0.0
var _fed_kind: StringName = &""
var _lvl := 0.0
var _style := 0
var _cols: Array[Color] = []
var _t := 0.0
var _light: TextureRect
var _cloth: TextureRect
var _worn: Array[StringName] = []
var _mat: ShaderMaterial


func _init() -> void:
	name = "Hood"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = RECT.size


func _ready() -> void:
	var id := StringName("panel_hood_%s" % variant)
	_worn = [id, FX_ID]
	_cloth = _rect(id)
	add_child(_cloth)
	_light = _rect(FX_ID)
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/panel_hood_glow.gdshader")
	_mat.set_shader_parameter(&"cell", CELL_B if variant == &"b" else 0.0)
	_mat.set_shader_parameter(&"size_px", RECT.size)
	_light.material = _mat
	add_child(_light)


func _rect(id: StringName) -> TextureRect:
	var r := TextureRect.new()
	r.texture = UiAssets.texture(id)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.size = RECT.size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiAssets.apply_filter(r, id)
	return r


## Podmiana grafiki tej samej bryły (kaptur w niszy panelu bojowego); pusta lista – zwykły.
func dress(ids: Array[StringName] = []) -> void:
	var want := ids if not ids.is_empty() else ([StringName("panel_hood_%s" % variant), FX_ID] as Array[StringName])
	if want == _worn:
		return
	_worn = want
	for i in 2:
		var r: TextureRect = [_cloth, _light][i]
		r.texture = UiAssets.texture(want[i])
		UiAssets.apply_filter(r, want[i])


## Światło maszyny na jedną klatkę w barwie klasy (najmocniejsze wygrywa); wołać co klatkę, dopóki trwa.
func feed_class(lvl: float) -> void:
	_feed(&"", lvl)


## Jak feed_class, ale zawsze czerwone – sama maszyna (start bonusu), nie moc klasy.
func feed_alarm(lvl: float) -> void:
	_feed(&"red", lvl)


func _feed(k: StringName, lvl: float) -> void:
	if lvl > _fed:
		_fed = lvl
		_fed_kind = k


## Poziom światła na ekranie (sondy, testy).
func shown_level() -> float:
	return _lvl


func _process(delta: float) -> void:
	if not Settings.reduce_motion:
		_t += delta
	var fed := _fed > level
	var target := maxf(_fed, level)
	var now := _fed_kind if fed and _fed_kind != &"" else kind
	var cols := _ramp(now)
	_fed = 0.0
	var k := 1.0 - exp(-delta / FADE_S * 3.0)
	_lvl = lerpf(_lvl, target, k)
	if _cols.is_empty() or _lvl < 0.02:
		_cols = cols
		_style = STYLES.find(now)
	elif target > 0.0:  # gaśnięcie zostaje w swojej barwie
		_style = STYLES.find(now)
		for i in 3:
			_cols[i] = _cols[i].lerp(cols[i], k)
	_light.visible = _lvl > 0.004
	_mat.set_shader_parameter(&"level", _lvl)
	_mat.set_shader_parameter(&"style", _style)
	_mat.set_shader_parameter(&"time_s", _t)
	_mat.set_shader_parameter(&"deep", _cols[0])
	_mat.set_shader_parameter(&"mid", _cols[1])
	_mat.set_shader_parameter(&"hot", _cols[2])


## Rampa światła: głębia, barwa, żar (zgaszony do połowy, żeby barwa została czytelna).
func _ramp(k: StringName) -> Array[Color]:
	var r: Array = RAMPS[k]
	if k == &"white":  # token kości jest różowawy – światło ma być czystą bielą tej samej jasności
		return [_grey(r[0]), _grey(r[1]), _grey(r[2])]
	return [r[0], r[1], (r[1] as Color).lerp(r[2], 0.5)]


func _grey(c: Color) -> Color:
	return Color.from_hsv(c.h, c.s * 0.15, c.v)
