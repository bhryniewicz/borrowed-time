# MachineHealthView – życie Maszyny w pętli piętra (25.12.2026; dziecko MachineView, dane `hp`, `hp_max`, `broken`
# ze snapshotu): pasek NAD bryłą i tylko, gdy ubyło życia (autor 25.12.2026), drgnięcie i iskry po `machine_hit`,
# zepsuta – szara, przekrzywiona, dymi i ma znak klucza; w fazach naprawy nad paskiem kamienny przycisk:
# klucz i cena w Złomie (akcja `repair_machine`, przekazuje ją FloorView). „Ogranicz ruch”: bez drgań, iskier i dymu
# w ruchu. Nic nie liczy.
class_name MachineHealthView
extends Control

const U := 3.0
const SHADER := preload("res://shaders/machine_state.gdshader")
const BAR := Vector2(102, 15)
const BAR_UP := 4.0  # od góry bryły (rząd wyżej stoi 64 px nad nią: pasek i przycisk naprawy się mieszczą)
const LOW := 0.35  # od tylu życia pasek jest czerwony
const LAG_MAX := 0.15  # najdłuższa smuga (część paska)
const LAG_SPEED := 0.4  # część paska na sekundę
const LAG_S := 0.35  # ubytek zostaje jasny, potem znika
const HIT_S := 0.28
const HIT_GAP_S := 0.3  # częstsze ciosy nie zaczynają drgania od nowa
const SHAKE: Array[float] = [3.0, -2.5, 2.0, -1.0]  # stopnie
const FLASH_S := 0.07
const HIT_FLASH := 0.14  # ledwo widoczny: pięć bitych Maszyn naraz nie może migać na biało
const FIX_FLASH := 0.6
const SPARKS := 11
const DEAD_TILT := 5.0
const FIX_S := 0.4
const OFF_S := 0.18  # gaśnięcie i zapalanie wyłączonej
const PUFF_S := 1.8
const PUFFS := 6
const PUFF_RISE := 66.0
const BADGE := Vector2(36, 36)
const BUTTON_H := 36.0
const GAP := 3.0  # przycisk naprawy nad paskiem
const ICON := 24.0
const WRENCH := &"icon_repair"
const SCRAP := &"icon_scrap_s"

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
var _t := 0.0
var _bar := Rect2(Vector2.ZERO, BAR)  # w układzie MachineView
var _id := -1
var _button := Control.new()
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
	_button.position = Vector2(roundf((MachineView.SIZE.x - _button.size.x) * 0.5), _bar.position.y - GAP - BUTTON_H)


func bar_visible() -> bool:
	return hp_max > 0 and hp < hp_max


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
	var f := get_theme_font(&"font", &"LabelTitle")
	var w := f.get_string_size(_price(), HORIZONTAL_ALIGNMENT_LEFT, -1, _px()).x
	_button.size = Vector2(snappedf(ICON * 2.0 + w + 30.0, U), BUTTON_H)
	_button.queue_redraw()


func _price() -> String:
	return str(int((_action.get("cost", {}) as Dictionary).get("scrap", 0)))


func _px() -> int:
	return get_theme_font_size(&"font_size", &"LabelTitle")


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
	_t += delta
	_hit_t += delta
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
		elif _fix_t < FIX_S:
			flash = FIX_FLASH * (1.0 - floorf(_fix_t / FIX_S * 4.0) / 4.0)
	if broken or flash > 0.0 or off > 0.0:
		_art.material = _mat
		_mat.set_shader_parameter(&"dead", 1.0 if broken else 0.0)
		_mat.set_shader_parameter(&"off", off)
		_mat.set_shader_parameter(&"flash", flash)
		_mat.set_shader_parameter(&"flash_color", Pal.BONE)
	elif _art.material == _mat:
		_art.material = null


func _draw() -> void:
	if broken:
		_draw_smoke()
	if not Settings.reduce_motion and _hit_t < HIT_S:
		_draw_sparks()
	if bar_visible():
		_draw_bar()
	if broken and not _button.visible:
		_draw_badge()


func _draw_bar() -> void:
	draw_rect(Rect2(_bar.position + Vector2(U, U), BAR), Color(Pal.INK, 0.6))
	draw_rect(_bar, Pal.VOID)
	draw_rect(_bar.grow_individual(-U, 0, -U, 0), Pal.BLOOD if broken else Pal.FLESH_DARK)
	draw_rect(_bar.grow_individual(0, -U, 0, -U), Pal.BLOOD if broken else Pal.FLESH_DARK)
	var box := _bar.grow(-U)
	draw_rect(box, Pal.VOID_DEEP)
	var k := float(hp) / hp_max
	if _lag > k:
		draw_rect(Rect2(box.position, Vector2(_w(_lag), box.size.y)), Pal.ASH_LIGHT)
	if hp <= 0:
		return
	var low := k <= LOW
	var w := maxf(U, _w(k))
	if hp < hp_max:  # choć jedna kratka ubytku, inaczej pasek wygląda na pełny
		w = minf(w, box.size.x - U)
	draw_rect(Rect2(box.position, Vector2(w, box.size.y)), Pal.BLOOD if low else Pal.BONE_SHADE)
	draw_rect(Rect2(box.position, Vector2(w, U)), Pal.ALARM if low else Pal.BONE)


func _w(k: float) -> float:
	return snappedf((BAR.x - U * 2.0) * clampf(k, 0.0, 1.0), U)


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


## Dym z zepsutej: kłęby z kwadratów, wolno w górę; „Ogranicz ruch” – stoją.
func _draw_smoke() -> void:
	var t := 0.6 if Settings.reduce_motion else _t
	for i in PUFFS:
		var u := fposmod(t / PUFF_S + float(i) / PUFFS, 1.0)
		var at := Vector2(26.0 + 40.0 * _rnd(i + 3) + 26.0 * u, 16.0 - PUFF_RISE * u)
		var r := 6.0 + 12.0 * u
		var col := Color(Pal.FLESH_DARK if i % 2 == 0 else Pal.ASH_LIGHT, ceilf((1.0 - u) * 5.0) / 5.0 * 0.8)
		at = at.snapped(Vector2(U, U))
		r = snappedf(r, U)
		for k in range(-int(r / U), int(r / U) + 1):  # koło z rzędów kratek
			var half := snappedf(sqrt(maxf(0.0, r * r - k * k * U * U)), U)
			draw_rect(Rect2(at + Vector2(-half, k * U), Vector2(half * 2.0 + U, U)), col)


func _draw_badge() -> void:
	var r := Rect2(Vector2(roundf((MachineView.SIZE.x - BADGE.x) * 0.5), 34.0), BADGE)
	draw_rect(Rect2(r.position + Vector2(U, U), r.size), Pal.INK)
	draw_rect(r, Pal.VOID)
	draw_rect(r.grow(-U), Pal.ALARM)
	draw_rect(r.grow(-U * 2.0), Pal.SCAB_DARK)
	draw_texture_rect(UiAssets.texture(WRENCH), Rect2(r.position + (BADGE - Vector2(ICON, ICON)) * 0.5,
		Vector2(ICON, ICON)), false)


func _draw_button() -> void:
	var ok := bool(_action.get("enabled", false))
	var r := Rect2(Vector2.ZERO, _button.size)
	_button.draw_rect(Rect2(Vector2(U, U), r.size), Pal.INK)
	_button.draw_rect(r, Pal.VOID)
	_button.draw_rect(r.grow(-U), (Pal.BONE if _hot else Pal.FLESH) if ok else Pal.PANEL)
	_button.draw_rect(r.grow(-U * 2.0), (Pal.ASH_LIGHT if _hot else Pal.PANEL) if ok else Pal.VOID_2)
	var dim := Color.WHITE if ok else Color.WHITE.darkened(0.45)
	var y := (BUTTON_H - ICON) * 0.5
	_button.draw_texture_rect(UiAssets.texture(WRENCH), Rect2(9, y, ICON, ICON), false, dim)
	_button.draw_texture_rect(UiAssets.texture(SCRAP), Rect2(r.size.x - 9 - ICON, y, ICON, ICON), false, dim)
	PhaseBossBar.say(_button, get_theme_font(&"font", &"LabelTitle"), _px(), _price(), r.get_center(),
		Pal.BONE if ok else Pal.ALARM)


## Stały „los” iskry / kłębu (bez Rng – tylko obraz).
static func _rnd(i: int) -> float:
	return fposmod(sin(i * 12.9898) * 43758.5453, 1.0)
