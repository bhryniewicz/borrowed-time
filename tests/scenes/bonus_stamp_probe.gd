# Sonda makiety wejścia w bonus ze stemplem (BonusStampEntry) – reel_bonus_probe + nakładka zamiast dzisiejszej planszy.
# Dodatkowo: `--variant=0|a|b|c` (0 – dzisiejsza plansza), `--sign=drum|crown|sack|three`, `--name=<NAPIS>`.
extends "res://tests/scenes/reel_bonus_probe.gd"

var _variant := "a"
var _sign := "drum"
var _name := ""
var _fx: BonusStampEntry


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--variant="):
			_variant = a.get_slice("=", 1)
		elif a.begins_with("--sign="):
			_sign = a.get_slice("=", 1)
		elif a.begins_with("--name="):
			_name = a.get_slice("=", 1).replace("_", " ")
	super()


func _process(delta: float) -> void:
	super(delta)
	if _bonus == null or _variant == "0" or _fx != null:
		return
	var shot := _bonus.panel.find_child("ReelBigShot", true, false) as ReelBigShot
	if shot == null or shot._under == null:
		return
	_fx = BonusStampEntry.new()
	_fx.variant = _variant
	_fx.sign_id = _sign
	_fx.title = _name
	_fx.panel = _bonus.panel
	_fx.shot = shot
	_fx.banner = _bonus.banner
	var host := _bonus.panel.get_parent()
	host.add_child(_fx)
	host.move_child(_fx, shot._under.get_index() + 1)
	for c: CanvasItem in [shot._under, shot._over, _bonus.banner]:
		c.modulate.a = 0.0
	_bonus.banner._dim_layer.modulate.a = 0.0
