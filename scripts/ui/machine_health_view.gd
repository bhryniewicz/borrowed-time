# MachineHealthView – życie Maszyny w pętli piętra (25.12.2026; dziecko MachineView, dane `hp`, `hp_max`, `broken`
# ze snapshotu): cienki pasek NAD bryłą i tylko, gdy ubyło życia (autor 25.12.2026), drgnięcie i iskry po `machine_hit`.
# Zniszczona – bez paska, szara i przekrzywiona (sadza, dym, trójkątny znak: machine_damage_fx.gd). W fazach naprawy
# (tylko przygotowanie, nigdy walka) nad bryłą mała kamienna tabliczka-przycisk w farbie paska trasy (`route_tag`,
# 30.12.2026): klucz na kole zaworu i cena w Zaworach krojem zegara (akcja `repair_machine`, przekazuje ją
# FloorView); najechana ma jasną otoczkę jak bieżące okienko trasy. Naprawiona – krótki błysk; gdy salę zasłania
# karta, błysk czeka na jej zamknięcie. „Ogranicz ruch”: bez drgań, iskier i błysku.
# Nic nie liczy.
class_name MachineHealthView
extends Control

const U := 3.0
const SHADER := preload("res://shaders/machine_state.gdshader")
const BAR := Vector2(92, 8)  # z obrysem 1 px
const BAR_CUT := 3  # ścięte rogi
const BAR_TICKS := 4  # podziałka co ćwierć
const TICK_A := 0.55
const BAR_UP := 4.0  # od góry bryły (rząd wyżej stoi 64 px nad nią: pasek i przycisk naprawy się mieszczą)
const LAG_MAX := 0.15  # najdłuższa smuga (część paska)
const LAG_SPEED := 0.4  # część paska na sekundę
const LAG_S := 0.35  # ubytek zostaje jasny, potem znika
const HIT_S := 0.28
const HIT_GAP_S := 0.3  # częstsze ciosy nie zaczynają drgania od nowa
const SHAKE: Array[float] = [3.0, -2.5, 2.0, -1.0]  # stopnie
const FLASH_S := 0.07
const HIT_FLASH := 0.14  # ledwo widoczny: pięć bitych Maszyn naraz nie może migać na biało
const FIX_FLASH := 0.95
const SPARKS := 11
const DEAD_TILT := 5.0
const FIX_S := 0.35
const FIX_WAIT_S := 0.25  # po zamknięciu karty: zasłona musi najpierw zjechać z sali
const OFF_S := 0.18  # gaśnięcie i zapalanie wyłączonej
const TAG := &"route_tag"
const TAG_HOT := &"route_tag_hot"
const TAG_H := 34.0  # tabliczka naprawy
const TAG_PAD := 10.0  # od brzegu do ikony i od liczby do brzegu (rama kamienia ma 3)
const TAG_GAP := 3.0  # między ikoną a polem cyfry (z luzem pola widać ok. 5–6 px)
const DIGIT_K := 0.5  # cena w skali cyfr zegara
const TAG_UP := 8.0  # nad paskiem życia, a u zniszczonej (bez paska) nad bryłą
const ICON := 20.0
const REPAIR := &"icon_repair"

var hp := 0
var hp_max := 0
var broken := false
var off := 0.0  # 0…1 zgaszenie wyłączonej (`disabled_s`)

var _art: TextureRect
var _mat := ShaderMaterial.new()
var _lag := 0.0  # część paska przed ostatnim ciosem (0…1)
var _lag_t := 0.0
var _hit_t := INF
var _hits := 0
var _fix_t := INF
var _bar := Rect2(Vector2.ZERO, BAR)  # w układzie MachineView
var _id := -1
var _button := Control.new()
var _icon: TextureRect
var _plate := {}  # grafika płytki → StyleBoxTexture
var _action: Dictionary = {}
var _hot := false
var _dark := false  # stwór ją wyłączył


func _init() -> void:
	name = "Health"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_button.name = "Repair"
	_button.visible = false
	_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_button.draw.connect(_draw_button)
	_button.gui_input.connect(_on_button)
	_button.mouse_entered.connect(_set_hot.bind(true))
	_button.mouse_exited.connect(_set_hot.bind(false))
	_icon = UiAssets.boxed(REPAIR, Vector2(ICON, ICON))
	_icon.position = Vector2(TAG_PAD, (TAG_H - ICON) * 0.5)
	_button.add_child(_icon)
	_button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for id: StringName in [TAG, TAG_HOT]:
		var s := StyleBoxTexture.new()
		s.texture = UiAssets.texture(id)
		s.set_texture_margin_all(float(UiAssets.entry(id)["margin"]))
		_plate[id] = s
	add_child(_button)
	_mat.shader = SHADER
	_mat.set_shader_parameter(&"dead_tint", Pal.ASH_LIGHT)


func _ready() -> void:
	EventBus.machine_hit.connect(func(p: Dictionary) -> void:
		if int(p.get("machine", -1)) == _id:
			_on_hit())
	EventBus.machine_repaired.connect(func(p: Dictionary) -> void:
		if int(p.get("machine", -1)) == _id:
			_fix_t = 0.0)


## `art` – bryła Maszyny (szarość, drgnięcie), `top` – góra bryły (spoczynek) w układzie MachineView.
func sync(m: Dictionary, art: TextureRect, top: float) -> void:
	_art = art
	_id = int(m.get("id", -1))
	hp_max = int(m.get("hp_max", 0))
	var now := int(m.get("hp", 0))
	if now < hp and hp_max > 0:
		if _lag <= float(now) / hp_max:
			_lag_t = 0.0
		_lag = minf(maxf(_lag, float(hp) / hp_max), float(now) / hp_max + LAG_MAX)
	hp = now
	broken = bool(m.get("broken", false))
	_dark = not broken and float(m.get("disabled_s", 0.0)) > 0.0
	visible = hp_max > 0
	_bar.position = Vector2((MachineView.SIZE.x - BAR.x) * 0.5, top - BAR_UP - BAR.y).round()
	_place_button()


## Na osi Maszyny, w stałym odstępie nad paskiem albo wrakiem.
func _place_button() -> void:
	_button.position = Vector2(roundf((MachineView.SIZE.x - _button.size.x) * 0.5),
		(_bar.end.y if broken else _bar.position.y) - TAG_UP - TAG_H)


func bar_visible() -> bool:
	return hp_max > 0 and hp < hp_max and not broken


## Miejsce paska w układzie MachineView.
func bar_rect() -> Rect2:
	return _bar


func button() -> Control:
	return _button


## Akcja `repair_machine` tej Maszyny; {} albo zła faza / pełne życie – bez przycisku.
func set_repair(a: Dictionary) -> void:
	var why := StringName(str(a.get("why_disabled", "")))
	_button.visible = not a.is_empty() and not why in [PhaseSystem.WHY_WRONG_PHASE, MachineHealth.WHY_FULL_HP]
	if a == _action:
		return
	_action = a
	if not _button.visible:
		return
	var tip := tr("ACTION_REPAIR_MACHINE") + "\n" + tr("UI_REPAIR_TIP_FMT").format({"hp": hp, "max": hp_max})
	if not bool(a.get("enabled", false)):
		tip += "\n" + SurvivorBits.why(a)
	_button.tooltip_text = tip
	_button.size = Vector2(snappedf(TAG_PAD * 2.0 + ICON + TAG_GAP + _price_w(), 2.0), TAG_H)
	_place_button()
	_button.queue_redraw()


func _price() -> String:
	return str(int((_action.get("cost", {}) as Dictionary).get("scrap", 0)))


func _price_w() -> float:
	return HourglassNiche.time_width(_price()) * DIGIT_K


func _set_hot(on: bool) -> void:
	_hot = on
	_button.queue_redraw()


func _on_button(e: InputEvent) -> void:
	var b := e as InputEventMouseButton
	if b == null or b.button_index != MOUSE_BUTTON_LEFT:
		return
	_button.accept_event()  # także dwuklik – panel Maszyny się nie otwiera
	if not b.pressed:
		return
	if not bool(GameAPI.decide({"id": _action["id"], "params": _action["params"]}).get("ok", false)):
		AudioHub.play("ui_error")


func _on_hit() -> void:
	if _hit_t >= HIT_GAP_S:
		_hit_t = 0.0
		_hits += 1


func _process(delta: float) -> void:
	if not visible or _art == null:
		return
	_hit_t += delta
	if _fix_t <= 0.0 and PanelTabs.is_open():
		_fix_t = -FIX_WAIT_S
	else:
		_fix_t += delta
	_lag_t += delta
	if broken or hp_max <= 0:
		_lag = 0.0
	elif _lag_t >= LAG_S:  # schodzi także pod ciągłymi ciosami – smuga nie może udawać życia
		_lag = maxf(float(hp) / hp_max, _lag - LAG_SPEED * delta)
	off = move_toward(off, float(_dark), 1.0 if Settings.reduce_motion else delta / OFF_S)
	_pose_art()
	queue_redraw()


func _pose_art() -> void:
	var calm := Settings.reduce_motion
	var deg := DEAD_TILT if broken else 0.0
	var i := int(_hit_t / HIT_S * SHAKE.size()) if _hit_t < HIT_S else SHAKE.size()
	if not calm and not broken and i < SHAKE.size():
		deg = SHAKE[i] * (1.0 if _hits % 2 == 0 else -1.0)
	_art.pivot_offset = Vector2(_art.size.x * 0.5, _art.size.y)
	_art.rotation_degrees = deg
	var flash := 0.0
	if not calm:
		if _hit_t < FLASH_S:
			flash = HIT_FLASH
		elif _fix_t >= 0.0 and _fix_t < FIX_S:
			flash = FIX_FLASH * (1.0 - _fix_t / FIX_S)
	if broken or flash > 0.0 or off > 0.0:
		_art.material = _mat
		_mat.set_shader_parameter(&"dead", 1.0 if broken else 0.0)
		_mat.set_shader_parameter(&"off", off)
		_mat.set_shader_parameter(&"flash", flash)
		_mat.set_shader_parameter(&"flash_color", Pal.BONE)
	elif _art.material == _mat:
		_art.material = null


func _draw() -> void:
	if not Settings.reduce_motion and _hit_t < HIT_S:
		_draw_sparks()
	if bar_visible():
		_draw_bar()


## Gładki miernik: obrys void, koryto w ciemnej krwi, jasna kość z blikiem od góry, świeży ubytek czerwony, podziałka.
func _draw_bar() -> void:
	draw_style_box(_box(Color(Pal.INK, 0.5), BAR_CUT), Rect2(_bar.position + Vector2(0, 2), BAR))
	draw_style_box(_box(Pal.VOID, BAR_CUT), _bar)
	var box := _bar.grow(-1.0)
	draw_style_box(_box(Pal.SCAB_DARK, BAR_CUT - 1), box)
	var k := float(hp) / hp_max
	if _lag > k:
		draw_style_box(_box(Pal.ALARM, BAR_CUT - 1), Rect2(box.position, Vector2(box.size.x * _lag, box.size.y)))
	var w := clampf(box.size.x * k, BAR_CUT, box.size.x - 1.0)  # choć px ubytku, inaczej wygląda na pełny
	draw_style_box(_box(Pal.BONE_SHADE, BAR_CUT - 1), Rect2(box.position, Vector2(w, box.size.y)))
	draw_rect(Rect2(box.position + Vector2(1, 1), Vector2(w - 2.0, 2)), Pal.BONE)
	for i in range(1, BAR_TICKS):
		draw_rect(Rect2(box.position.x + roundf(box.size.x * i / BAR_TICKS), box.position.y, 1, box.size.y),
			Color(Pal.VOID, TICK_A))


static func _box(col: Color, cut: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(cut)
	s.corner_detail = 1
	return s


## Iskry spod uderzenia: krótkie kreski na boki i w górę, w kratce 3 px.
func _draw_sparks() -> void:
	var u := _hit_t / HIT_S
	var side := 1.0 if _hits % 2 == 0 else -1.0
	var from := Vector2(48.0 + side * 30.0, 40.0)
	for i in SPARKS:
		var a := -PI * (0.1 + 0.8 * _rnd(i)) + (0.0 if side > 0.0 else -0.2)
		var v := Vector2(cos(a), sin(a)) * (44.0 + 54.0 * _rnd(i + 20)) * u + Vector2(0, 46.0 * u * u)
		var big := U * (3.0 if u < 0.3 else (2.0 if u < 0.7 else 1.0))
		draw_rect(Rect2((from + v).snapped(Vector2(U, U)), Vector2(big, big)),
			Pal.BONE if i % 3 == 0 else (Pal.ALARM if u < 0.6 else Pal.BLOOD))


func _draw_button() -> void:
	var ok := bool(_action.get("enabled", false))
	var id := TAG_HOT if _hot and ok else TAG
	var e := UiAssets.entry(id)
	var k := float(e["display_scale"])
	_button.draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))  # płytka ×2: brzegi 9-patcha w px pliku
	_button.draw_style_box(_plate[id], Rect2(Vector2.ZERO, _button.size / k).grow(float(e["pad"])))
	_button.draw_set_transform(Vector2.ZERO)
	_icon.modulate = Color.WHITE if ok else Color.WHITE.darkened(0.45)
	HourglassNiche.paint_time(_button, _price(), Vector2(TAG_PAD + ICON + TAG_GAP + _price_w() * 0.5, TAG_H * 0.5),
		DIGIT_K, Pal.BONE if ok else Pal.ALARM)


## Stały „los” iskry / kłębu (bez Rng – tylko obraz).
static func _rnd(i: int) -> float:
	return fposmod(sin(i * 12.9898) * 43758.5453, 1.0)
