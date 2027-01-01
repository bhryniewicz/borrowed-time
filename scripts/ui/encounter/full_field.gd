# FullField – wspólne pole ekranów przystanku na cały ekran (EncounterScreen, RoomChoiceScreen): malowane tło zakrywa
# całe pole, treść w układzie projektu 1920×1080 (`stage`) na środku, sztandar nazwy w lewym górnym rogu.
# Pasek trasy i menu to osobna nakładka RouteStop.
extends Control

const LIVING := preload("res://scripts/ui/living_art.gd")  # ruch ilustracji, która ma plik data/living_art/<id>.json
const STAGE := Vector2(1920, 1080)
const BG_FOCUS := Vector2(0.0, 0.5)  # pole węższe niż ilustracja: ucinany prawy brzeg, postać zostaje
const ZOOM_FOCUS := Vector2(1.0, 0.5)  # `zoom`: powiększone tło przesuwa się w lewo

var stage := Control.new()
var _bg: TextureRect
var _zoom := 1.0


## `bg` – id ilustracji, `title` – klucz napisu na sztandarze.
func _init(bg: StringName, title: String, zoom := 1.0) -> void:
	name = "Field"
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_zoom = zoom
	_bg = LevelPaper.art(UiAssets.texture(bg, Vector2i(STAGE)), Rect2())
	_bg.name = "Background"
	add_child(_bg)
	LIVING.attach(_bg, bg)
	stage.name = "Stage"
	stage.size = STAGE
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	ScreenBanner.attach(self, title)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_center)
	_center()


## Pole szersze albo wyższe niż projekt: treść na środku. Tło zawsze zakrywa całe pole; nadmiar ucinany wg BG_FOCUS.
func _center() -> void:
	UiBits.cover(_bg, size * _zoom, BG_FOCUS)
	_bg.position -= (size * (_zoom - 1.0) * ZOOM_FOCUS).round()
	stage.position = ((size - STAGE) * 0.5).max(Vector2.ZERO).round()
