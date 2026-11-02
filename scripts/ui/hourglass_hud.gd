# HourglassHud (prawy panel Piwnicy, makieta ScreenCellar .cl-hg + .cl-cap): klepsydra ×5, timer `m:ss` (hd-timer),
# tempo i numer życia, pasek KILLS (+n / limit na minutę). Alarm: klepsydra i timer `alarm` + drganie 1 px
# (okres `ui.hourglass_shake_s`; wyłączone przy reduce_motion albo bez screen_shake).
# Pauza: tło w paski 45° + `SAND · PAUSED`.
# UI tylko czyta stan (Run, Hourglass, Settings) i słucha EventBus – nic nie liczy, nic nie zapisuje.
# Klepsydra: taśma `hourglass` (flow / alarm_flow / empty) przez UiAnim; pauza = stop na bieżącej klatce.
extends MarginContainer

const PAD_X := 18  # .cl-hg padding

var _shake_t := 0.0
var _shake_on := false
var _glass_anim := UiAnim.new()

@onready var _stripes: Control = %StripesBox
@onready var _content: MarginContainer = %Content
@onready var _glass: TextureRect = %Glass
@onready var _sand_label: Label = %SandLabel
@onready var _timer: Label = %Timer
@onready var _rate: Label = %RateLabel
@onready var _kills_label: Label = %KillsLabel
@onready var _kills_bar: ProgressBar = %KillsBar
@onready var _kills_value: Label = %KillsValue


func _ready() -> void:
	_glass_anim.target = _glass
	add_child(_glass_anim)
	EventBus.sand_changed.connect(_on_any)
	EventBus.sand_rate_changed.connect(_on_any)
	EventBus.alarm_started.connect(_on_any)
	EventBus.alarm_ended.connect(_on_any)
	EventBus.pause_changed.connect(_on_any)
	EventBus.life_started.connect(_on_any)
	EventBus.settings_changed.connect(_on_any)
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh()


func _process(delta: float) -> void:
	var shaking := Hourglass.alarm and not Settings.reduce_motion and Settings.screen_shake
	if not shaking:
		if _shake_on:
			_shake_on = false
			_set_shake(false)
		return
	# Q-035: okres drgania z danych (balance.json → ui.hourglass_shake_s, ROBOCZE 0,5 s)
	var period := float(DB.balance.get_value("ui.hourglass_shake_s", 0.0))
	if period <= 0.0:
		return
	_shake_t += delta
	if _shake_t >= period:
		_shake_t = fmod(_shake_t, period)
		_shake_on = not _shake_on
		_set_shake(_shake_on)


func _on_any(_payload: Dictionary) -> void:
	refresh()


func refresh() -> void:
	var alarm := Hourglass.alarm
	var paused := Hourglass.is_paused()
	UiAssets.set_sprite(_glass, &"ui_hourglass_alarm" if alarm else &"ui_hourglass")
	var glass_anim: StringName = &"hourglass_empty" if Run.sand_ticks <= 0 \
			else (&"hourglass_alarm_flow" if alarm else &"hourglass_flow")
	_glass_anim.play(glass_anim)
	_glass_anim.paused = paused
	_timer.text = Hourglass.format_mmss(Run.sand_ticks)
	if alarm:
		_timer.add_theme_color_override(&"font_color", Pal.ALARM)
	else:
		_timer.remove_theme_color_override(&"font_color")
	_stripes.visible = paused
	_sand_label.text = tr("HUD_SAND_PAUSED") if paused else tr("HUD_SAND_LEFT")
	_rate.text = tr("HUD_RATE_LIFE").format({"rate": format_rate(Hourglass.rate()), "life": Run.life_index})
	_refresh_kills()


func _refresh_kills() -> void:
	var cap := _kill_cap_s()
	var given := Hourglass.kill_bonus_given_s()
	_kills_label.text = tr("HUD_KILLS")
	_kills_bar.value = clampf(given / cap, 0.0, 1.0) if cap > 0.0 else 0.0
	var cap_txt := Hourglass.format_seconds(roundi(cap))
	_kills_value.text = tr("HUD_KILLS_CAP").format({"given": Hourglass.format_seconds(roundi(given)), "cap": cap_txt})
	tooltip_text = tr("HUD_KILLS_TIP").format({"cap": cap_txt})


## Limit piasku z zabójstw na minutę – stat (z modyfikatorami), przed startem życia wartość z balance.json.
func _kill_cap_s() -> float:
	if Run.effects != null:
		return Run.effects.stat(&"kill_bonus_cap_s_per_min")
	return float(DB.balance.get_value("hourglass.kill_bonus_cap_s_per_min", 0.0))


## Tempo bez zbędnych zer: 1.0, 0.95, 0.9, 2.0 (AC M1: „1.0 S/S”).
static func format_rate(rate: float) -> String:
	var t := "%.2f" % rate
	if t.ends_with("0"):
		t = t.substr(0, t.length() - 1)
	return t


func _set_shake(on: bool) -> void:
	_content.add_theme_constant_override(&"margin_left", PAD_X + (1 if on else 0))
	_content.add_theme_constant_override(&"margin_right", PAD_X - (1 if on else 0))
