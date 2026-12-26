# Tykacz (26.12.2026, wstępna wersja): plakietka nad stworem z bombą zegarową – ile sekund zabiera jego śmierć;
# klik w stwora albo plakietkę = akcja spare_enemy (przepuść / cofnij), wtedy plakietka odlicza do odejścia.
# Dziecko figury (Damned), stopy w (0,0). Dane: pole `bomb` wpisu stwora w snapshot. `pop` – „−N s” po wybuchu.
extends Control

const GAP := 8.0
const RISE := 26.0

var _id := -1
var _box: PanelContainer
var _label: Label
var _spared := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	z_index = 1


func sync(v: Dictionary, fig_h: float) -> void:
	var bomb: Dictionary = v["bomb"]
	_id = int(v["id"])
	var spared := bool(bomb["spared"])
	if _box == null or spared != _spared:
		_spared = spared
		_build()
	var n := ceili(float(bomb["leave_s"])) if spared else roundi(float(bomb["kill_time_s"]))
	var text := tr("UI_BOMB_SPARED" if spared else "UI_BOMB_LOSS").format({"n": n})
	if _label.text != text:
		_label.text = text
		_box.reset_size()
	var w := maxf(_box.size.x, fig_h * 0.5)
	size = Vector2(w, fig_h + _box.size.y + GAP)
	position = Vector2(-w * 0.5, -size.y).round()
	_box.position = Vector2((w - _box.size.x) * 0.5, 0).round()
	tooltip_text = "" if spared else tr("ACTION_SPARE_ENEMY")


func _build() -> void:
	if _box != null:
		_box.free()
	_box = SchemBits.box(Pal.VOID_2, 3, Vector4(8, 2, 8, 2), Pal.BONE if _spared else Pal.ALARM)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = UiBits.label("", &"LabelLabel", Pal.BONE)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_label)
	add_child(_box)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		GameAPI.decide({"id": &"spare_enemy", "params": {"victim": _id}})
		accept_event()


## „−N s” nad miejscem wybuchu (`at` = środek góry figury w układzie `host`).
static func pop(host: Control, at: Vector2, lost_s: float) -> void:
	var l := UiBits.label(host.tr("UI_BOMB_LOSS").format({"n": roundi(lost_s)}), &"LabelTitle", Pal.ALARM)
	l.add_theme_color_override(&"font_outline_color", Pal.VOID)
	l.add_theme_constant_override(&"outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.z_index = 2
	host.add_child(l)
	l.reset_size()
	l.position = (at - Vector2(l.size.x * 0.5, l.size.y)).round()
	var t := l.create_tween()
	if not Settings.reduce_motion:
		t.tween_property(l, "position:y", l.position.y - RISE, float(DB.balance.get_value("ui.loot_pop_s", 0.0)))
	else:
		t.tween_interval(float(DB.balance.get_value("ui.loot_pop_s", 0.0)))
	t.tween_callback(l.queue_free)
