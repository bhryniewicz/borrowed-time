# NEXT WAVE w lewym górnym rogu pola (Piwnica v3 J4, pakiet J4-F): ramka `ink` 3 + `panel` 2, tło `void-2`, cień 6;
# `NEXT WAVE` (Silkscreen 16 `bone`) + `0:06` (`bone-shade`), pod spodem pasek `flesh` w ramce `ink` 2.
# Stany jak w ścianie (wall_view): po fali `FALLING +n` przez FALLING_S, pełny Zsyp `CHUTE FULL +n`.
# Odczyt: `run.cellar_panel.next_wave` {left_s, interval_s} (API.md §4.11), `run.chute.gutter_count` + `wave_fell`.
# Na ekranie (76, 12) 202×54. Nic nie liczy.
class_name J4WaveBadge
extends Control

const AT := Vector2(76, 12)
const W := 202
const FALLING_S := 1.5
const BAR_H := 10
const BAR_EDGE := 2

var _box: J4Box
var _label: Label
var _time: Label
var _bar: Control
var _frac := 0.0
var _falling_t := 0.0
var _falling_n := 0


func _ready() -> void:
	position = AT
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box = J4Box.make([[Pal.INK, 3], [Pal.PANEL, 2]], Pal.VOID_2, 6, Vector4(10, 6, 10, 8))
	_box.custom_minimum_size = Vector2(W, 0)
	var col := UiBits.vbox(6)
	var row := UiBits.hbox(8)
	_label = J4Bits.label(tr("UI_NEXT_WAVE"), &"LabelLabel", Pal.BONE)
	_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_time = J4Bits.label("", &"LabelLabel", Pal.BONE_SHADE)
	row.add_child(_label)
	row.add_child(_time)
	col.add_child(row)
	_bar = Control.new()
	_bar.custom_minimum_size = Vector2(0, BAR_H)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar)
	col.add_child(_bar)
	_box.add_child(col)
	add_child(_box)
	EventBus.wave_fell.connect(func(p: Dictionary) -> void:
		if bool(p.get("start", false)):
			return
		_falling_n = int(p.get("n", (p.get("victims", []) as Array).size()))
		_falling_t = 0.0 if Settings.reduce_motion else FALLING_S)


## Co klatkę z warstwy Piwnicy J4: snapshot `run`.
func sync(snap: Dictionary, delta: float) -> void:
	var chute: Dictionary = snap.get("chute", {})
	var cp: Variant = snap.get("cellar_panel", {})
	var nw: Dictionary = (cp as Dictionary).get("next_wave", {}) if cp is Dictionary else {}
	var interval := float(nw.get("interval_s", chute.get("wave_interval_s", 0.0)))
	var left := float(nw.get("left_s", chute.get("wave_left_s", 0.0)))
	var gutter := int(chute.get("gutter_count", 0))
	if _falling_t > 0.0:
		_falling_t -= delta
		_show_wave(tr("UI_FALLING"), "+%d" % _falling_n, 1.0)
	elif gutter > 0:
		_show_wave(tr("UI_CHUTE_FULL"), "+%d" % gutter, 1.0)
	else:
		var frac := 1.0 - left / interval if interval > 0.0 else 0.0
		_show_wave(tr("UI_NEXT_WAVE"), Hourglass.format_seconds(ceili(left)), frac)


func _show_wave(label: String, time: String, frac: float) -> void:
	if _label.text != label:
		_label.text = label
	if _time.text != time:
		_time.text = time
	frac = clampf(frac, 0.0, 1.0)
	if not is_equal_approx(frac, _frac):
		_frac = frac
		_bar.queue_redraw()


func _draw_bar() -> void:
	var r := Rect2(Vector2.ZERO, _bar.size)
	_bar.draw_rect(r, Pal.INK)
	var inner := r.grow(-BAR_EDGE)
	_bar.draw_rect(inner, Pal.VOID)
	_bar.draw_rect(Rect2(inner.position, Vector2(roundf(inner.size.x * _frac), inner.size.y)), Pal.FLESH)
