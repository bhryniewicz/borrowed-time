# TabSignal – sygnał „coś tu czeka” na IKONIE zakładki prawego panelu (24.12.2026, decyzja autora: tła na zakładkach
# wypadają – sygnałem jest wyłącznie ikona: kolor, poświata przy sylwetce i delikatne pulsowanie). Jeden wygląd dla
# trzech zakładek (KIND): ALEMBIK – zieleń łaski (naczynie gotowe), MASZYNY – kość (nowy schemat), SKLEP – nowy
# towar, 2 warianty do wyboru (`shop_variant`): 1 = czerwień krwi, ten sam puls; 2 = piasek, stały kolor i co BLINK_S
# krótkie podwójne mrugnięcie. Kiedy świeci – PanelTabs (`PanelTabButton.fresh`).
# `hop()` – reakcja na zdobycz: ikona podskakuje i błyska (MASZYNY przy lądowaniu schematu, ReelBonusPrize).
# Rysuje ikonę ZAMIAST przycisku (przycisk podaje teksturę i miejsce). „Ogranicz ruch” – stały kolor, bez podskoku.
class_name TabSignal
extends Control

const SHADER := preload("res://shaders/tab_signal.gdshader")
const PAD := 12
const PULSE_S := 2.4
const PULSE_LOW := 0.45  # najciemniejszy punkt pulsu (część siły)
const STEPS := 0.1  # skok siły – bez płynnego rozmywania koloru
const BLINK_S := 4.0
## mrugnięcia wariantu 2 (s w okresie BLINK_S: od, do)
const BLINKS := [[0.0, 0.09], [0.18, 0.27]]
const BLINK_REST := 0.7
## podskok: [czas (s), wysokość (px)] – dwa łuki, błysk gaśnie przez FLASH_S
const HOPS := [[0.28, 18.0], [0.18, 6.0]]
const FLASH_S := 0.4
## rampa: ciemny kontur, cień, światło, blik, poświata
const KIND := {
	&"alembic": [Pal.VOID, Pal.GRACE_DARK, Pal.GRACE, Pal.BONE, Pal.GRACE],
	&"machines": [Pal.VOID, Pal.BONE_SHADE, Pal.BONE, Pal.BONE, Pal.BONE],
	&"shop": [Pal.VOID, Pal.SCAB, Pal.BLOOD, Pal.BONE_SHADE, Pal.BLOOD],
	&"shop2": [Pal.VOID, Pal.FLESH_DARK, Pal.FLESH, Pal.BONE_SHADE, Pal.FLESH],
}

## wariant sygnału SKLEPU (1 – krew, 2 – piasek); sonda tab_signals_probe
static var shop_variant := 1

var tab: StringName = &""
var _tex: Texture2D
var _at := Vector2.ZERO
var _t := 0.0
var _hop := -1.0
var _mat := ShaderMaterial.new()


func _init() -> void:
	name = "Signal"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_mat.shader = SHADER
	_mat.set_shader_parameter(&"pad", float(PAD))
	material = _mat
	visible = false


func hopping() -> bool:
	return _hop >= 0.0


## Podskok z błyskiem (nic nie robi przy „Ogranicz ruch”).
func hop() -> void:
	if not Settings.reduce_motion:
		_hop = 0.0


## Ikona `tex` w miejscu `at` (układ przycisku) – woła PanelTabButton._draw.
func place(tex: Texture2D, at: Vector2) -> void:
	_tex = tex
	_at = at
	size = tex.get_size() + Vector2(PAD, PAD) * 2.0
	_mat.set_shader_parameter(&"px_size", size)
	_mat.set_shader_parameter(&"icon_tex", tex)
	if not visible:
		_t = 0.0
		visible = true
	_apply()
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	if _hop >= 0.0:
		_hop += delta
		if _hop >= maxf(FLASH_S, float(HOPS[0][0]) + float(HOPS[1][0])):
			_hop = -1.0
			_t = 0.0
			(get_parent() as CanvasItem).queue_redraw()  # przycisk decyduje, czy sygnał dalej świeci
	_apply()


func _apply() -> void:
	var kind := StringName("shop2") if tab == &"shop" and shop_variant == 2 else tab
	var ramp: Array = KIND.get(kind, KIND[&"machines"])
	for i in 5:
		_mat.set_shader_parameter([&"low", &"mid", &"high", &"top", &"halo"][i], ramp[i])
	var k := snappedf(_power(kind), STEPS)
	_mat.set_shader_parameter(&"amount", 1.0 if kind == &"shop2" else 0.5 + 0.5 * k)
	_mat.set_shader_parameter(&"glow", k)
	_mat.set_shader_parameter(&"flash", snappedf(clampf(1.0 - _hop / FLASH_S, 0.0, 1.0), STEPS) if hopping() else 0.0)
	position = (_at - Vector2(PAD, PAD) - Vector2(0, _lift())).round()


## Siła sygnału 0…1 (poświata; kolor ikony nie schodzi poniżej połowy).
func _power(kind: StringName) -> float:
	if Settings.reduce_motion or hopping():
		return 1.0
	if kind == &"shop2":
		var b := fmod(_t, BLINK_S)
		for r: Array in BLINKS:
			if b >= float(r[0]) and b < float(r[1]):
				return 0.0 if b > 0.0 else 1.0
		return BLINK_REST if b > float(BLINKS[1][1]) + 0.5 else 1.0
	return lerpf(PULSE_LOW, 1.0, 0.5 + 0.5 * cos(_t / PULSE_S * TAU))


func _lift() -> float:
	var t := _hop
	if t < 0.0 or Settings.reduce_motion:
		return 0.0
	for h: Array in HOPS:
		if t < float(h[0]):
			return float(h[1]) * sin(t / float(h[0]) * PI)
		t -= float(h[0])
	return 0.0


func _draw() -> void:
	if _tex != null:
		draw_texture_rect(_tex, Rect2(Vector2.ZERO, size), false)
