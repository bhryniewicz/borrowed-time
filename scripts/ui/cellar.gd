# Piwnica – ekran glowny (plansza 06). UI tylko czyta stan i emituje intencje.
# Specyfikacja HUD: docs/grafika/ekrany/cellar_hud.md.
# M1: HUD klepsydry na zywo (SAND LEFT, tempo/zycie, alarm < progu, pauza).
extends Control

## Tempo pulsu alarmu: 2 stany, zmiana co 0,25 s (~4 FPS), bez plynnych przejsc.
const ALARM_PULSE_STEP := 0.25

@export var hourglass_alarm_texture: Texture2D

var _hourglass_texture: Texture2D
var _pulse_timer: Timer
var _pulse_on: bool = true

@onready var _hourglass_icon: TextureRect = %HourglassIcon
@onready var _hud_frame: ReferenceRect = %HudFrame
@onready var _sand_time: Label = %SandTime
@onready var _rate_life: Label = %RateLife
@onready var _door_title: Label = $Scene/DoorQueue/Title
@onready var _helpers_title: Label = $Scene/Helpers/Title
@onready var _hand_title: Label = $Scene/Hand/Title
@onready var _souls: Label = $Side/Souls/Value
@onready var _blood: Label = $Side/Blood/Value
@onready var _scars: Label = $Side/Scars/Value


func _ready() -> void:
	_hourglass_texture = _hourglass_icon.texture
	_pulse_timer = Timer.new()
	_pulse_timer.name = "AlarmPulse"
	_pulse_timer.wait_time = ALARM_PULSE_STEP
	_pulse_timer.timeout.connect(_on_pulse)
	add_child(_pulse_timer)

	Events.sand_changed.connect(_on_sand_changed)
	Events.pause_changed.connect(_on_pause_changed)
	Events.alarm_started.connect(_update_hud_state)
	Events.alarm_ended.connect(_update_hud_state)
	Settings.changed.connect(_update_hud_state)
	_refresh()


func _refresh() -> void:
	# Pojemnosci kolejki/pomocnikow/reki przyjda z Balance w M2+.
	_door_title.text = tr("DOOR_QUEUE") % [Run.queue.size(), 0]
	_helpers_title.text = tr("HELPERS") % [Run.helpers.size(), 0]
	_hand_title.text = tr("HAND") % [Run.hand.size(), 0]
	_refresh_counters()
	_on_sand_changed(Hourglass.sand)
	_update_hud_state()


# TODO(Q-003): brak sygnalow zmiany Dusz/Krwi/Blizn – na razie odswiezane przy starcie
# i przy kazdej zmianie stanu HUD; podpiac pod Events.*_changed, gdy Mechanik je doda.
func _refresh_counters() -> void:
	_souls.text = str(Run.souls)
	_blood.text = str(Run.blood)
	_scars.text = str(Meta.scars)


func _on_sand_changed(sand: float) -> void:
	var total := int(ceil(maxf(sand, 0.0)))
	_sand_time.text = "%02d:%02d" % [floori(total / 60.0), total % 60]
	_refresh_rate_life()


func _on_pause_changed(_paused: bool) -> void:
	_update_hud_state()


func _refresh_rate_life() -> void:
	if Hourglass.is_paused():
		_rate_life.text = tr("HUD_PAUSED")
		return
	# W pauzie effective_rate() = 0, wiec poza pauza pokazujemy tempo efektywne,
	# a po koncu zycia (tez 0) – tempo bazowe x mnoznik czasowy.
	var rate := Hourglass.effective_rate()
	if Hourglass.is_life_over():
		rate = Run.stat(&"sand_rate") * Hourglass.time_mult()
	_rate_life.text = tr("SAND_RATE_LIFE") % [_format_rate(rate), Run.current_life()]


## 1.0 -> "1", 1.5 -> "1.5", 1.25 -> "1.25" (bez zbednych zer).
func _format_rate(rate: float) -> String:
	var text := "%.2f" % snappedf(rate, 0.01)
	text = text.rstrip("0").rstrip(".")
	return text


## Wspolny stan HUD: alarm (sprite, ramka, kolor czasu, puls) i pauza (czas SAND, napis).
func _update_hud_state() -> void:
	if not is_inside_tree():
		return
	var alarm := Hourglass.is_alarm()
	var paused := Hourglass.is_paused()

	_hourglass_icon.texture = hourglass_alarm_texture if alarm and hourglass_alarm_texture else _hourglass_texture
	_hud_frame.visible = alarm

	if paused:
		_sand_time.add_theme_color_override(&"font_color", Pal.SAND)
	elif alarm:
		_sand_time.add_theme_color_override(&"font_color", Pal.ALARM)
	else:
		_sand_time.remove_theme_color_override(&"font_color")

	# Puls tylko gdy piasek faktycznie leci i gracz nie wylaczyl ruchu.
	var pulse := alarm and not paused and not Settings.reduce_motion
	_pulse_on = true
	_apply_pulse()
	if pulse:
		if _pulse_timer.is_stopped():
			_pulse_timer.start()
	else:
		_pulse_timer.stop()

	_refresh_rate_life()
	_refresh_counters()


func _on_pulse() -> void:
	_pulse_on = not _pulse_on
	_apply_pulse()


## Stan A: ramka ALARM; stan B: ramka BLOOD. Czas zostaje ALARM (czytelnosc).
func _apply_pulse() -> void:
	_hud_frame.border_color = Pal.ALARM if _pulse_on else Pal.BLOOD
