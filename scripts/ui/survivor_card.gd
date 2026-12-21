# Karta Ocalonego przy Maszynie (M6; od 21.12.2026 bez zielonej ramki z przyciskami – decyzja zapada na drukach
# UNDEVIL INC., SurvivorPick): mały świstek papieru nad płytą Maszyny – ofiara z opaską, rodzaj, pasek i czas do
# domyślnej trasy (`left_s / total_s`), pod spodem `DECIDE`. Klik gdziekolwiek → `open_requested`. Rzadki: pasek
# `MeterStreak`, obrys świstka pulsuje `alarm` ↔ `scab` co PULSE_S („Ogranicz ruch” → stale `alarm`). Nic nie liczy.
class_name SurvivorCard
extends Control

signal open_requested(survivor_id: int)

const SIZE := Vector2(156, 150)
const PULSE_S := 0.5
const VICTIM_SCALE := 2
const TEXT_X := 12.0

var survivor: Dictionary = {}
var survivor_id := -1

var _kind: Label
var _time: Label
var _hint: Label
var _victim: Control
var _bar: ProgressBar
var _pulse_t := 0.0
var _pulse_on := true
var _victim_key := ""
var _hover := false
var _page: Texture2D


func _ready() -> void:
	TutorialHint.tag(self, "survivor_card")
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_page = UiAssets.texture(&"form_list_page", Vector2i(344, 684))
	_victim = Control.new()
	_victim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_victim.position = Vector2(TEXT_X, 34)
	add_child(_victim)
	_kind = _label(&"LabelLabel", Pal.VOID, Rect2(TEXT_X, 8, SIZE.x - TEXT_X * 2.0, 22))
	_time = _label(&"LabelTitle", Pal.SCAB_DEEP, Rect2(68, 48, SIZE.x - 78, 32))
	_hint = _label(&"LabelLabel", Pal.SCAB, Rect2(TEXT_X, SIZE.y - 28, SIZE.x - TEXT_X * 2.0, 22))
	_hint.text = tr("UI_DECIDE")
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.max_value = 1.0
	_bar.position = Vector2(TEXT_X, SIZE.y - 42)
	_bar.size = Vector2(SIZE.x - TEXT_X * 2.0, 12)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar)
	mouse_entered.connect(_set_hover.bind(true))
	mouse_exited.connect(_set_hover.bind(false))
	if not survivor.is_empty():
		sync(survivor)


func _label(variation: StringName, col: Color, r: Rect2) -> Label:
	var l := UiBits.label("", variation, col)
	l.uppercase = true
	l.clip_text = true
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = r.position
	l.size = r.size
	add_child(l)
	return l


func _set_hover(on: bool) -> void:
	_hover = on
	queue_redraw()


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		AudioHub.play("ui_click")
		open_requested.emit(survivor_id)


## Dane Ocalonego (wpis `run.survivors.cards[]`).
func sync(s: Dictionary) -> void:
	survivor = s
	survivor_id = int(s.get("id", -1))
	if not is_node_ready():
		return
	_kind.text = SurvivorBits.kind_text(s)
	var vkey := "%s|%s" % [SurvivorBits.weight_of(s), s.get("kind", "")]
	if vkey != _victim_key:
		_victim_key = vkey
		UiBits.clear(_victim)
		_victim.add_child(SurvivorBits.victim_view(s, VICTIM_SCALE))
	var total := float(s.get("total_s", 0.0))
	var left := float(s.get("left_s", 0.0))
	_time.text = SurvivorBits.mmss(left)
	_bar.theme_type_variation = &"MeterStreak" if SurvivorBits.is_rare(s) else &"MeterGrace"
	_bar.value = clampf(left / total, 0.0, 1.0) if total > 0.0 else 0.0
	tooltip_text = SurvivorBits.route_text(s)


func _process(delta: float) -> void:
	if not SurvivorBits.is_rare(survivor) or Settings.reduce_motion:
		_pulse_on = true
		return
	_pulse_t += delta
	if _pulse_t >= PULSE_S:
		_pulse_t = 0.0
		_pulse_on = not _pulse_on
		queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, SIZE)
	draw_rect(Rect2(Vector2(5, 5), SIZE), Pal.INK)
	draw_rect(r.grow(3.0 if _hover else 2.0), Pal.BONE if _hover else Pal.INK)
	draw_texture_rect_region(_page, r, Rect2(80, 160, SIZE.x, SIZE.y))
	draw_rect(Rect2(0, 0, SIZE.x, 4), Pal.SCAB)
	if SurvivorBits.is_rare(survivor):
		draw_rect(r.grow(-1.0), Pal.ALARM if _pulse_on else Pal.SCAB, false, 3.0)
