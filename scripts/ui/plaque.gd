# Tablica stanu u góry ramy (makieta ScreenCellar .cl-plaque): `+ NASTRÓJ +`, Silkscreen 32, krzyżyki `blood`.
# Nastrój tylko napisem (W3): DemonSystem.mood() → klucz; alarm → `LAST GRAINS` w `alarm`. Tylko odczyt stanu.
# M4: na ekranach-nakładkach (Run.screen()) tablica nosi nazwę miejsca (makiety: `THE DEMON'S COUNTER`, `THE BACKROOM`,
# `THE CHAPEL`); alarm ma pierwszeństwo.
extends PanelContainer

## nastrój demona (DemonSystem.mood() z Wagi – M2) → klucz napisu
const MOOD_KEYS := {
	&"neutral": "HUD_PLAQUE_DEFAULT", &"hungry": "HUD_PLAQUE_HUNGRY", &"intrigued": "HUD_PLAQUE_INTRIGUED",
}
## ekran (Run.screen()) → klucz napisu tablicy
const SCREEN_KEYS := {
	&"counter": "HUD_PLAQUE_COUNTER", &"backroom": "HUD_PLAQUE_BACKROOM", &"chapel": "HUD_PLAQUE_CHAPEL",
	&"scrapyard": "HUD_PLAQUE_BACKROOM",
}

@onready var _text: Label = %Text


func _ready() -> void:
	for n in [$Row/PlusL, $Row/PlusR]:
		(n as Label).add_theme_color_override(&"font_color", Pal.BLOOD)
	EventBus.alarm_started.connect(_on_any)
	EventBus.alarm_ended.connect(_on_any)
	EventBus.life_started.connect(_on_any)
	EventBus.scales_changed.connect(_on_any)
	EventBus.screen_opened.connect(_on_any)
	EventBus.screen_closed.connect(_on_any)
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh()


func _on_any(_payload: Dictionary) -> void:
	refresh()


func refresh() -> void:
	if Hourglass.alarm:
		_text.text = tr("HUD_PLAQUE_ALARM")
		_text.add_theme_color_override(&"font_color", Pal.ALARM)
		return
	_text.remove_theme_color_override(&"font_color")
	var scr: StringName = Run.screen() if Run.is_alive else &""
	if SCREEN_KEYS.has(scr):
		_text.text = tr(SCREEN_KEYS[scr])
		return
	var mood: StringName = Run.demon.mood() if Run.demon != null else &"neutral"
	_text.text = tr(MOOD_KEYS.get(mood, "HUD_PLAQUE_DEFAULT"))
	_text.remove_theme_color_override(&"font_color")
