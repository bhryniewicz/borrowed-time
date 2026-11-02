# PausedBadge (system designu, HUD; .ov-badge): `TIME PAUSED · m:ss` u góry pola gry, widoczna tylko gdy
# Klepsydra stoi (Hourglass.is_paused()). Tylko odczyt stanu.
extends PanelContainer

@onready var _icon: TextureRect = %Icon
@onready var _text: Label = %Text


func _ready() -> void:
	UiAssets.set_sprite(_icon, &"ui_hourglass_small")
	EventBus.pause_changed.connect(_on_any)
	EventBus.sand_changed.connect(_on_any)
	EventBus.life_started.connect(_on_any)
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh()


func _on_any(_payload: Dictionary) -> void:
	refresh()


func refresh() -> void:
	visible = Hourglass.is_paused()
	_text.text = tr("HUD_TIME_PAUSED_AT").format({"time": Hourglass.format_mmss(Run.sand_ticks)})
