# HourglassHud (prawy panel Piwnicy, makieta ScreenCellar .cl-hg + .cl-cap): klepsydra ×5, timer `m:ss` (hd-timer),
# tempo i numer życia, pasek KILLS (+n / limit na minutę). Alarm: klepsydra i timer `alarm` + drganie 1 px
# (okres `ui.hourglass_shake_s`; wyłączone przy reduce_motion albo bez screen_shake).
# Pauza: tło w paski 45° + `SAND · PAUSED`.
# UI tylko czyta stan (Run, Hourglass, Settings) i słucha EventBus – nic nie liczy, nic nie zapisuje.
# Klepsydra: taśma `hourglass` (flow / alarm_flow / empty) przez UiAnim; pauza = stop na bieżącej klatce.
# M7: `YEARS n` (ikona Lat ×2) pod tempem – licznik `Run.years` bez Progu i paska (M9); obok strumień lat
# Naznaczonego ocalonego w Próbie: klepsydra + `+1 IN 0:22 (4/6)` (snapshot `years_streams`, najbliższa wypłata).
# M9: YearsBar (`YEARS n / 100`, pasek progów, oko Niepokoju, Kajdany) zamiast wiersza M7 `YEARS n` – widok
# `run.years_state` co 0,25 s i po zdarzeniach Lat; świeca `years_tick` przy każdym pełnym roku w górę, oko
# `unrest_to_<n>` przy `unrest_stage`. `years_override` (probe) – widok przykładowy zamiast stanu.
extends MarginContainer

const PAD_X := 18  # .cl-hg padding
const STREAM_EVERY_S := 0.25
const YEARS_BAR := preload("res://scenes/ui/hud/years_bar.tscn")

## Widok Lat podany z zewnątrz (tylko sceny testowe – probe M9); puste = stan gry.
var years_override: Dictionary = {}

var _shake_t := 0.0
var _shake_on := false
var _glass_anim := UiAnim.new()
var _years_row: HBoxContainer
var _years_label: Label
var _stream_label: Label
var _stream_icon: TextureRect
var _stream_t := 0.0
var _bar: YearsBar
var _whole := 0  # pełne lata przy ostatnim `years_changed` – świeca tylko przy przejściu w górę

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
	TutorialHint.tag(self, "hourglass")
	_glass_anim.target = _glass
	add_child(_glass_anim)
	_years_row = UiBits.hbox(6)
	_years_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	_years_row.add_child(UiBits.icon(&"icon_years", 2))
	_years_label = UiBits.label("", &"LabelLabel", Pal.BONE_SHADE)
	_years_row.add_child(_years_label)
	_stream_icon = UiBits.icon(&"icon_marked", 1)
	_stream_icon.visible = false
	_years_row.add_child(_stream_icon)
	_stream_label = UiBits.label("", &"LabelLabel", Pal.FLESH)
	_years_row.add_child(_stream_label)
	_rate.add_sibling(_years_row)
	_years_row.get_child(0).visible = false  # ikona i `YEARS n` M7 – teraz w YearsBar; wiersz zostaje na strumień
	_years_label.visible = false
	_bar = YEARS_BAR.instantiate() as YearsBar
	_years_row.add_sibling(_bar)
	for s: Signal in [EventBus.years_changed, EventBus.years_stream_started, EventBus.years_stream_ended,
			EventBus.unrest_stage, EventBus.shackle_picked, EventBus.shackle_broken, EventBus.stage_sealed,
			EventBus.seal_armed, EventBus.demon_scene_step, EventBus.demon_scene_ended, EventBus.circle_changed,
			EventBus.counter_bought]:
		s.connect(_on_any)
	EventBus.years_changed.connect(_on_years_changed)
	EventBus.unrest_stage.connect(func(p: Dictionary) -> void: _bar.play_unrest(int(p.get("stage", 0))))
	EventBus.life_started.connect(func(_p: Dictionary) -> void:
		_bar.reset()
		_whole = 0)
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
	_stream_t -= delta
	if _stream_t <= 0.0:  # strumień lat – odczyt snapshotu co STREAM_EVERY_S (licznik do wypłaty)
		_stream_t = STREAM_EVERY_S
		_stream_label.text = _stream_text()
		_stream_icon.visible = _stream_label.text != ""
		_years_row.visible = _stream_icon.visible
		_refresh_years()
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
	_years_label.text = tr("UI_YEARS_FMT").format({"n": int(Run.years)})
	_refresh_years()
	_refresh_kills()


## Widok Lat (API.md §4.7 `run.years_state`) → YearsBar.
func _refresh_years() -> void:
	if not years_override.is_empty():
		_bar.set_view(years_override)
	elif Run.is_alive:
		_bar.set_view(Run.snapshot().get("years_state", {}))


## Świeca `years_tick` przy przejściu na kolejny pełny rok (lata z czasu przychodzą ułamkami).
func _on_years_changed(p: Dictionary) -> void:
	var whole := int(floor(float(p.get("years", 0.0))))
	if whole > _whole and float(p.get("delta", 0.0)) > 0.0:
		_bar.play_tick()
	_whole = whole


## Najbliższa wypłata strumienia lat (`years_streams[]`: amount, next_s, remaining, total) – `+1 IN 0:22 (4/6)`.
func _stream_text() -> String:
	var best: Dictionary = {}
	for st: Variant in (Run.snapshot().get("years_streams", []) if Run.is_alive else []):
		if st is Dictionary and (best.is_empty() or float(st.get("next_s", 0.0)) < float(best.get("next_s", 0.0))):
			best = st
	if best.is_empty():
		return ""
	var total := int(best.get("total", 0))
	return tr("UI_MARKED_STREAM_FMT").format({"n": TextFmt.fmt(best.get("amount", 0.0), "num"),
		"t": Hourglass.format_seconds(ceili(float(best.get("next_s", 0.0)))),
		"i": total - int(best.get("remaining", 0)) + 1, "max": total})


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
