# Timer fali nad Zsypem – Piwnica v4 (Z06/Z07, D222; makieta ScreenCellar-v4 `.wt`, `.lost`): sam czas do następnej
# fali, Silkscreen 32 `alarm` z obrysem i cieniem `ink` (bez `NEXT WAVE`, bez paska), wyśrodkowany nad Zsypem
# (środek łuku z WallView.chute_center_global – cellar.gd ustawia `anchor`). Pod nim szary licznik straconych
# z ostatniej fali `−N` (Silkscreen 16 `flesh-dark`): `run.chute.lost` (0 = ukryty; zeruje się po fali bez strat –
# API.md §4.12). Odczyt czasu: `run.cellar_panel.next_wave` {left_s, interval_s} albo `run.chute.wave_left_s`.
# Rynny nie ma (D204) – bez `CHUTE FULL` i `+N`. Nic nie liczy.
class_name J4WaveBadge
extends Control

const TIMER_DY := 22.0  # od górnej krawędzi Zsypu (makieta: top 22 we wnętrzu pola)
const LOST_DY := 62.0
const OUTLINE := 4  # obrys ink (2 px z każdej strony)
const SHADOW := 3

## Środek górnej krawędzi Zsypu w układzie rodzica (PlayField).
var anchor := Vector2(186, 4)
## false = bez czasu do następnej fali (autor 19.12.2026 – Piwnica.SHOW_WAVE_TIMER); licznik `−N` zostaje.
var show_timer := true:
	set(v):
		show_timer = v
		if _time != null:
			_time.visible = v

var _time: Label
var _lost: Label


func _ready() -> void:
	position = Vector2.ZERO
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_time = _label(&"LabelPlaque", Pal.ALARM, OUTLINE, SHADOW)
	_time.tooltip_text = tr("UI_NEXT_WAVE")
	_time.visible = show_timer
	TutorialHint.tag(_time, "wave_timer")  # samouczek modalny (D250)
	_lost = _label(&"LabelLabel", Pal.FLESH_DARK, 0, 2)
	_lost.visible = false
	_lost.tooltip_text = tr("UI_WAVE_LOST_TIP")


func _label(variation: StringName, col: Color, outline: int, shadow: int) -> Label:
	var l := J4Bits.label("", variation, col)
	l.add_theme_color_override(&"font_shadow_color", Pal.INK)
	l.add_theme_constant_override(&"shadow_offset_x", shadow)
	l.add_theme_constant_override(&"shadow_offset_y", shadow)
	if outline > 0:
		l.add_theme_color_override(&"font_outline_color", Pal.INK)
		l.add_theme_constant_override(&"outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	l.resized.connect(_place)
	add_child(l)
	return l


## Co klatkę z warstwy Piwnicy: snapshot `run`.
func sync(snap: Dictionary, _delta: float) -> void:
	var chute: Dictionary = snap.get("chute", {})
	var cp: Variant = snap.get("cellar_panel", {})
	var nw: Dictionary = (cp as Dictionary).get("next_wave", {}) if cp is Dictionary else {}
	var left := float(nw.get("left_s", chute.get("wave_left_s", 0.0)))
	var t := Hourglass.format_seconds(ceili(left))
	if _time.text != t:
		_time.text = t
	var n := int(chute.get("lost", 0))
	_lost.visible = n > 0
	var lt := "−%d" % n
	if n > 0 and _lost.text != lt:
		_lost.text = lt
	_place()


func _place() -> void:
	if _time == null or _lost == null:
		return
	_time.reset_size()
	_lost.reset_size()
	_time.position = Vector2(roundf(anchor.x - _time.size.x * 0.5), roundf(anchor.y + TIMER_DY))
	_lost.position = Vector2(roundf(anchor.x - _lost.size.x * 0.5), roundf(anchor.y + LOST_DY))
