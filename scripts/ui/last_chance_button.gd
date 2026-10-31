# Przycisk Ostatniej Szansy w Piwnicy (M7, D-067): widoczny tylko w alarmie, raz na zycie
# (Events.last_chance_available / GambleSystem.can_last_chance). Puls 2 stany ~4 FPS (ALARM / BLOOD) jak ramka
# HUD; reduce_motion – bez pulsu. Pod napisem szansa z last_chance_odds (uczciwy hazard – liczba juz na przycisku).
# Klik -> GambleSystem.open_last_chance(). Nakladka CanvasLayer (warstwa 4). Spec: docs/grafika/ekrany/gamble.md.
extends CanvasLayer

## Podloga Piwnicy przy prawej kolumnie (nad HELPERS/HAND, pod gniazdem 4) – jedyne wolne miejsce obok HUD
## (u gory stoi panel AUTOMATYZACJA). Uklad cellar.tscn bez zmian.
const POS := Vector2(330, 252)
const SIZE := Vector2(146, 30)
const PULSE := 0.25

var _button: Button
var _odds: Label
var _pulse: Timer
var _on: bool = true


func _ready() -> void:
	layer = 4
	visible = false
	_button = Button.new()
	_button.name = "LastChance"
	_button.theme_type_variation = &"DangerButton"
	_button.focus_mode = Control.FOCUS_NONE
	_button.text = ""
	_button.position = POS
	_button.size = SIZE
	_button.pressed.connect(func() -> void: GambleSystem.open_last_chance())
	add_child(_button)
	var t := UiUtil.caption(tr("LAST_CHANCE_BUTTON"), Pal.BONE)
	t.position = Vector2(0, 5)
	t.size = Vector2(SIZE.x, 8)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button.add_child(t)
	_odds = UiUtil.caption("", Pal.BONE_SHADE)
	_odds.position = Vector2(0, 16)
	_odds.size = Vector2(SIZE.x, 8)
	_odds.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button.add_child(_odds)
	_pulse = Timer.new()
	_pulse.wait_time = PULSE
	_pulse.timeout.connect(_on_pulse)
	add_child(_pulse)
	Events.last_chance_available.connect(func(_a: bool) -> void: _refresh())
	Events.alarm_started.connect(_refresh)
	Events.alarm_ended.connect(_refresh)
	Events.life_started.connect(_refresh)
	Events.scars_changed.connect(func(_s: int) -> void: _refresh())
	Events.gamble_opened.connect(func(_k: StringName, _c: Dictionary) -> void: _refresh())
	Events.gamble_closed.connect(func(_k: StringName) -> void: _refresh())
	Settings.changed.connect(_refresh)
	_refresh()


## Stan z bramki GambleSystem.last_chance_block_reason() (alarm, raz na zycie, brak okna decyzji – window_open);
## Events.last_chance_available przelicza sie przy otwarciu/zamknieciu kazdego okna.
func _refresh() -> void:
	if not is_inside_tree():
		return
	visible = GambleSystem.last_chance_block_reason() == GambleMath.BLOCK_OK
	if not visible:
		_pulse.stop()
		return
	var o := GambleSystem.last_chance_odds()
	_odds.text = tr("LAST_CHANCE_BUTTON_ODDS") % [GambleUi.pct(float(o.get("chance", 0.0))), int(o.get("scars_now", 0))]
	_button.tooltip_text = tr("LAST_CHANCE_TIP")
	_on = true
	_apply()
	if Settings.reduce_motion:
		_pulse.stop()
	elif _pulse.is_stopped():
		_pulse.start()


func _on_pulse() -> void:
	_on = not _on
	_apply()


func _apply() -> void:
	var bg := Pal.ALARM if _on else Pal.BLOOD
	for st: StringName in [&"normal", &"hover"]:
		_button.add_theme_stylebox_override(st, UiUtil.box(bg, Pal.VOID, 2, 2))
	_button.add_theme_stylebox_override(&"pressed", UiUtil.box(Pal.BLOOD, Pal.BONE, 2, 2))
