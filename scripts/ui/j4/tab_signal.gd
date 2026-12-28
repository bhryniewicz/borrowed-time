# TabSignal – sygnał „coś tu czeka” na IKONIE zakładki prawego panelu (24.12.2026, decyzja autora: tła na zakładkach
# wypadają – sygnałem jest wyłącznie ikona: kolor, poświata przy sylwetce i RUCH). Kolor (KIND): ALEMBIK – zieleń
# łaski (naczynie gotowe), MASZYNY – kość (nowy schemat), DZIENNIK – złoto (odkryty stwór).
# Ruch (autor: „lekko potrząsa się butelka, kółko się kręci”): butelka kołysze się wokół dna, zębatka przeskakuje
# o ząb, księga tylko świeci (autor 28.12.2026). Liczy go shader na siatce pikseli ikony (próbkowanie Nearest, kąty
# skokowe) – bez rozmycia i bez nowych tekstur. Wspólny zegar i fazy – zakładki nie ruszają razem.
# Kiedy świeci – PanelTabs (`PanelTabButton.fresh`); OTWARTA zakładka (`open` w `place`): ten sam kolor, ale bez ruchu
# i pulsu, poświata stale słaba (OPEN_GLOW).
# 24.12.2026 (autor: otwarta i „czeka coś nowego” były identyczne) sygnałem był przez chwilę czerwony kamień w rogu
# tabliczki, a ikona była szara. Autor: czerwone „do wyrzucenia… coś nowego powinno się świecić” – dziś ikona ma pełny
# kolor i wyraźny puls poświaty (PULSE_LOW … 1) z ruchem, a otwartą odróżnia bezruch, słaba stała poświata, wciśnięta
# płyta i kreska w rowku.
# `hop()` – reakcja na zdobycz: ikona podskakuje i błyska (MASZYNY przy lądowaniu schematu, ReelBonusPrize).
# Rysuje ikonę ZAMIAST przycisku (przycisk podaje teksturę i miejsce). „Ogranicz ruch” – stały kolor i pełna poświata.
class_name TabSignal
extends Control

const SHADER := preload("res://shaders/tab_signal.gdshader")
const PAD := 12
const PULSE_LOW := 0.2  # najciemniejszy punkt pulsu poświaty (część siły)
const OPEN_GLOW := 0.3  # stała poświata otwartej zakładki (część siły sygnału)
const STEPS := 0.1  # skok siły – bez płynnego rozmywania koloru
## okres pulsu poświaty (s) – różny, żeby zakładki nie pulsowały razem
const PULSE_S := {&"alembic": 2.4, &"machines": 2.9, &"journal": 3.3}

# --- ruch ikony: parametry wyglądu (s, stopnie, px, części wysokości ikony) ---
## ALEMBIK: co SHAKE_EVERY butelka robi SHAKE_SWINGS wahnięcia w SHAKE_S, gasnące od SHAKE_DEG, kąt co SHAKE_SNAP
const SHAKE_EVERY := 2.8
const SHAKE_PHASE := 0.4
const SHAKE_S := 0.95
const SHAKE_SWINGS := 3.0
const SHAKE_DEG := 7.0
const SHAKE_SNAP := 1.0
## MASZYNY: co GEAR_EVERY skok o ząb (GEAR_TOOTH – 12 zębów) w GEAR_S, kąt co GEAR_SNAP
const GEAR_EVERY := 1.1
const GEAR_TOOTH := 30.0
const GEAR_S := 0.36
const GEAR_SNAP := 5.0

## podskok: [czas (s), wysokość (px)] – dwa łuki, błysk gaśnie przez FLASH_S
const HOPS := [[0.28, 18.0], [0.18, 6.0]]
const FLASH_S := 0.4
## oś obrotu na płótnie ikony 64×72 (px): środek zębatki, dno butelki
const GEAR_PIVOT := Vector2(32, 36)
const BASE_PIVOT := Vector2(32, 68)
## rampa: ciemny kontur, cień, światło, blik, poświata
const KIND := {
	&"alembic": [Pal.VOID, Pal.GRACE_DARK, Pal.GRACE, Pal.BONE, Pal.GRACE],
	&"machines": [Pal.VOID, Pal.BONE_SHADE, Pal.BONE, Pal.BONE, Pal.BONE],
	&"journal": [Pal.VOID, Pal.GOLD_DARK, Pal.GOLD, Pal.BONE, Pal.GOLD],
}

## wspólny zegar ruchu wszystkich zakładek (fazy trzymają się razem) i klatka, w której go posunięto
static var _clock := 0.0
static var _clock_frame := -1

var tab: StringName = &""
var _tex: Texture2D
var _at := Vector2.ZERO
var _t := 0.0
var _hop := -1.0
var _open := false  # otwarta zakładka – sam kolor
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


## Ikona `tex` w miejscu `at` (układ przycisku); `open` – otwarta zakładka: kolor bez ruchu.
## Woła PanelTabButton._draw.
func place(tex: Texture2D, at: Vector2, open := false) -> void:
	if _open and not open:
		_t = 0.0
	_open = open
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
	if _clock_frame != Engine.get_process_frames():
		_clock_frame = Engine.get_process_frames()
		_clock += delta
	if _hop >= 0.0:
		_hop += delta
		if _hop >= maxf(FLASH_S, float(HOPS[0][0]) + float(HOPS[1][0])):
			_hop = -1.0
			_t = 0.0
			(get_parent() as CanvasItem).queue_redraw()  # przycisk decyduje, czy sygnał dalej świeci
	_apply()


func _apply() -> void:
	var ramp: Array = KIND.get(tab, KIND[&"machines"])
	for i in 5:
		_mat.set_shader_parameter([&"low", &"mid", &"high", &"top", &"halo"][i], ramp[i])
	var k := snappedf(_power(), STEPS)
	_mat.set_shader_parameter(&"amount", 1.0)  # kolor stale pełny – pulsuje sama poświata
	_mat.set_shader_parameter(&"glow", k)
	_mat.set_shader_parameter(&"flash", snappedf(clampf(1.0 - _hop / FLASH_S, 0.0, 1.0), STEPS) if hopping() else 0.0)
	var m := 0.0 if _open or Settings.reduce_motion or hopping() else motion(tab, _clock)
	_mat.set_shader_parameter(&"angle", deg_to_rad(m))
	_mat.set_shader_parameter(&"pivot", GEAR_PIVOT if tab == &"machines" else BASE_PIVOT)
	position = (_at - Vector2(PAD, PAD) - Vector2(0, _lift())).round()


## Kąt ikony zakładki `id` w chwili `t` (stopnie).
static func motion(id: StringName, t: float) -> float:
	match id:
		&"alembic":
			var u := fposmod(t - SHAKE_PHASE, SHAKE_EVERY) / SHAKE_S
			if u < 1.0:
				return snappedf(SHAKE_DEG * (1.0 - u) * sin(u * SHAKE_SWINGS * TAU), SHAKE_SNAP)
		&"machines":
			var tooth := floorf(t / GEAR_EVERY)
			var part := smoothstep(0.0, GEAR_S, t - tooth * GEAR_EVERY)
			return snappedf(fposmod((tooth + part) * GEAR_TOOTH, 360.0), GEAR_SNAP)
	return 0.0


## Siła sygnału 0…1 (poświata).
func _power() -> float:
	if _open:
		return OPEN_GLOW
	if Settings.reduce_motion or hopping():
		return 1.0
	return lerpf(PULSE_LOW, 1.0, 0.5 + 0.5 * cos(_t / float(PULSE_S.get(tab, PULSE_S[&"machines"])) * TAU))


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
