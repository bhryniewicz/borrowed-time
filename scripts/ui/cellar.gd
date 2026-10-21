# Piwnica – ekran glowny (plansza 06). UI tylko czyta stan i emituje intencje.
# M0: sam uklad paneli; dane HUD odswiezane z autoloadow.
extends Control

@export var hourglass_alarm_texture: Texture2D

@onready var _sand_time: Label = %SandTime
@onready var _rate_life: Label = %RateLife
@onready var _door_title: Label = $Scene/DoorQueue/Title
@onready var _helpers_title: Label = $Scene/Helpers/Title
@onready var _hand_title: Label = $Scene/Hand/Title
@onready var _souls: Label = $Side/Souls/Value
@onready var _blood: Label = $Side/Blood/Value
@onready var _scars: Label = $Side/Scars/Value


func _ready() -> void:
	Events.sand_changed.connect(_on_sand_changed)
	_refresh()


func _refresh() -> void:
	_on_sand_changed(Hourglass.sand)
	# Pojemnosci kolejki/pomocnikow/reki przyjda z Balance w M2+.
	_door_title.text = tr("DOOR_QUEUE") % [Run.queue.size(), 0]
	_helpers_title.text = tr("HELPERS") % [Run.helpers.size(), 0]
	_hand_title.text = tr("HAND") % [Run.hand.size(), 0]
	_rate_life.text = tr("SAND_RATE_LIFE") % ["0", Meta.lives]
	_souls.text = str(Run.souls)
	_blood.text = str(Run.blood)
	_scars.text = str(Meta.scars)


func _on_sand_changed(sand: float) -> void:
	var total := int(ceil(maxf(sand, 0.0)))
	_sand_time.text = "%02d:%02d" % [floori(total / 60.0), total % 60]
