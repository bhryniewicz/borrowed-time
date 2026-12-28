# Postój walki na decyzję gracza (28.12.2026): czas, stwory i Maszyny stoją, a gracz albo kręci automatem bojowym
# (wajcha działa), albo klika „Odpuść” (akcja `boss_pass`) i zapowiedź bossa idzie dalej. Bez limitu czasu i bez skrótu
# klawiszowego. Przycisk stoi pod zdaniem zapowiedzi (_told.gd). Dziecko PhaseHud, tworzy je _hub.gd.
extends Control

const ACTION := &"boss_pass"
const SIZE := Vector2(300, 64)
const GAP := 14.0
const LATE_S := 1.5  # zdania jeszcze nie ma: tyle czeka, zanim stanie sam
const EDGE := 14.0

var told: Control
var button: PlaqueButton
var _t := 0.0


static func make(p_told: Control) -> Control:
	var h: Control = (load("res://scripts/ui/boss_fx/_hold.gd") as GDScript).new()
	h.told = p_told
	return h


func _init() -> void:
	name = "BossHold"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 1


func _ready() -> void:
	button = PlaqueButton.make_plain(tr("UI_BOSS_PASS"), SIZE, true)
	button.focus_mode = Control.FOCUS_NONE
	button.visible = false
	button.pressed.connect(func() -> void: GameAPI.decide({"id": ACTION}))
	add_child(button)


func _process(delta: float) -> void:
	var on := Run.is_alive and Hourglass.is_paused_by(Hourglass.PAUSE_BOSS_HOLD) and not GameAPI.menu_open \
		and Run.screen() == &""
	_t = _t + delta if on else 0.0
	var box: Rect2 = told.global_box()
	button.visible = on and (box.has_area() or _t >= LATE_S)
	if not button.visible:
		return
	var hud := get_parent() as Control
	var back := hud.get_global_transform().affine_inverse()
	var at := Vector2(hud.size.x * 0.5, hud.call(&"told_y"))
	if box.has_area():
		var r := back * box
		at = Vector2(r.get_center().x, r.end.y + GAP)
	var half := button.size.x * 0.5
	button.position = Vector2(clampf(at.x - half, EDGE, hud.size.x - EDGE - half * 2.0), at.y).round()
