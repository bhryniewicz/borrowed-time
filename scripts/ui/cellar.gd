# Piwnica – rama 1920×1080 (M0). Spec: docs/grafika/ekrany/cellar.md, makieta ScreenCellar.html (v4).
# UI tylko czyta stan i słucha EventBus; nic nie liczy i nic nie zapisuje do Run (zasada UI, M0 §5).
# Kotwice: PlayField rozciąga się z oknem (aspect=expand), RightPanel trzyma się prawej krawędzi.
extends Control

@onready var _plaque_label: Label = %PlaqueLabel
@onready var _sand_header: Label = %SandHeader


func _ready() -> void:
	EventBus.settings_changed.connect(_on_settings_changed)
	_refresh_texts()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_texts()


func _on_settings_changed(_payload: Dictionary) -> void:
	_refresh_texts()


func _refresh_texts() -> void:
	_plaque_label.text = tr("HUD_PLAQUE_DEFAULT")
	_sand_header.text = tr("HUD_SAND")
