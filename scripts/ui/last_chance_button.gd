# LastChanceButton (system designu, „Koniec czasu”): 440×86, widoczny tylko w alarmie. M1: zaślepka –
# zawsze disabled (wygląd `dim`), podpis i podpowiedź `NOT YET`; działa od M9 (L3: 12 Lat, raz na życie).
# Puls `alarm` ↔ `blood` co 0,25 s dopiero dla aktywnego przycisku (M9); reduce_motion – bez pulsu.
# TODO(M9): akcja z GameAPI.available_actions() (enabled, why_disabled, cost w Latach) zamiast zaślepki.
extends Button

@onready var _title: Label = %Title
@onready var _sub: Label = %Sub


func _ready() -> void:
	_sub.add_theme_color_override(&"font_color", Pal.BONE_SHADE)
	EventBus.alarm_started.connect(_on_any)
	EventBus.alarm_ended.connect(_on_any)
	EventBus.life_started.connect(_on_any)
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh()


func _on_any(_payload: Dictionary) -> void:
	refresh()


func refresh() -> void:
	visible = Hourglass.alarm
	disabled = true
	_title.text = tr("UI_LAST_CHANCE")
	_sub.text = tr("UI_NOT_YET")
	tooltip_text = tr("UI_NOT_YET")
