# ResourceCounter (system designu, HUD; w Piwnicy kafel `.cl-res>div`): ikona w skali całkowitej + liczba
# Silkscreen 24. `permanent` = zasób trwały (ramka `scab`). Wartość ustawia rodzic – komponent nic nie liczy.
class_name ResourceCounter
extends PanelContainer

## id grafiki z data/assets.json.
@export var icon_id: StringName = &"icon_scrap":
	set(v):
		icon_id = v
		_apply()
## Skala ikony (0 = z manifestu).
@export var icon_scale: int = 0:
	set(v):
		icon_scale = v
		_apply()
@export var permanent: bool = false:
	set(v):
		permanent = v
		_apply()
## Klucz podpowiedzi (tooltip) z locale/strings.csv.
@export var tooltip_key: String = ""


func _ready() -> void:
	_apply()


func set_value(text: String) -> void:
	($Row/Value as Label).text = text


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and tooltip_key != "":
		tooltip_text = tr(tooltip_key)


func _apply() -> void:
	if not is_inside_tree():
		return
	theme_type_variation = &"PanelTilePerm" if permanent else &"PanelTile"
	UiAssets.set_sprite($Row/Icon as TextureRect, icon_id, icon_scale)
	if tooltip_key != "":
		tooltip_text = tr(tooltip_key)
