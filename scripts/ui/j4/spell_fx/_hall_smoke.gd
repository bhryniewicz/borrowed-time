# Zielony dym na sali (Czyszczenie ogólne, 26.12.2026). Osobny widok, a nie taśma: dym bywa dłuższy niż limit pokazu
# w hubie, przechodzi przez zapis i ma się zgadzać z logiką. Czyta Run.battle.smoke; gęsta warstwa leży
# na posadzce (pod stworami, bossem i pułapkami), cienka mgła owiewa stopy stworów i kończy się nad paskami życia
# pułapek. Stwory lekko zielenieją (WallView.smoke). Liczby: data/spell_fx/cleanup.json → params.
# Po rzuceniu czeka na `release()` (cleanup.gd), aż bębny staną; wczytana gra pokazuje dym od razu.
# „Ogranicz ruch”: nieruchomy dym od razu w całości, znika od razu.
extends Node

const SHADER := preload("res://shaders/hall_smoke.gdshader")
const STILL_T := 3.0  # klatka szumu przy „Ogranicz ruch”

var hub: Control
var _cfg := {}
var _low: ColorRect
var _veil: ColorRect
var _hold := 0.0  # > 0 – czeka na bębny
var _t := 0.0
var _front := 0.0
var _thin := 0.0


func _ready() -> void:
	_cfg = (JSON.parse_string(FileAccess.get_file_as_string("res://data/spell_fx/cleanup.json")) as Dictionary)["params"]
	EventBus.hall_smoke_started.connect(_on_started)
	for s: Signal in [EventBus.life_started, EventBus.life_ended, EventBus.run_loaded]:
		s.connect(func(_p: Dictionary) -> void: clear())


func shown() -> bool:
	return _low != null


## 0…1: jak mocno dym obejmuje salę (odcień stworów).
func strength() -> float:
	return _front * (1.0 - _thin) if shown() else 0.0


## Bębny stanęły, puszka pękła – dym rusza.
func release() -> void:
	_hold = 0.0


func clear() -> void:
	_hold = 0.0
	_front = 0.0
	_thin = 0.0
	for r: ColorRect in [_low, _veil]:
		if r != null:
			r.queue_free()
	_low = null
	_veil = null
	_tint()


func _on_started(p: Dictionary) -> void:
	if not shown() and not bool(p.get("extended", false)) and not Settings.reduce_motion:
		_hold = _num("hold_max_s")


func _process(delta: float) -> void:
	_hold = maxf(0.0, _hold - delta)
	var on: bool = _hold <= 0.0 and Run.battle != null and Run.battle.smoke.active()
	if not shown():
		if not on:
			return
		_build()
	var calm := Settings.reduce_motion
	_t = STILL_T if calm else _t + delta
	_front = 1.0 if calm else minf(1.0, _front + delta / _num("spread_s"))
	if on:
		_thin = maxf(0.0, _thin - delta / _num("fade_s"))
	else:
		_thin = 1.0 if calm else _thin + delta / _num("fade_s")
		if _thin >= 1.0:
			clear()
			return
	_place()
	_tint()


func _build() -> void:
	_t = 0.0
	_low = _rect(_num("alpha"), false)
	hub._low.add_child(_low)
	_veil = _rect(_num("veil_alpha"), true)
	hub._board.add_child(_veil)
	hub._board.move_child(_veil, 0)


func _rect(alpha: float, veil: bool) -> ColorRect:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = SHADER
	var set_to := {&"c_dark": Pal.GRACE_DARK.lerp(Pal.VOID, _num("depth")), &"c_mid": Pal.GRACE_DARK,
		&"c_light": Pal.GRACE, &"alpha": alpha, &"veil": veil,
		&"noise": hub.screen.noise(), &"middle": _num("middle"), &"puff": _num("veil_puff") if veil else _num("puff"),
		&"horizon": _num("veil_horizon") if veil else _num("horizon")}
	for k: StringName in set_to:
		m.set_shader_parameter(k, set_to[k])
	r.material = m
	return r


## Posadzka od `top_dy` nad linią stóp do dołu pola; mgła – pas przy stopach, nad paskami życia pułapek.
func _place() -> void:
	var ctx: RefCounted = hub.field_box()
	var field: Rect2 = ctx.field
	var feet: float = ctx.ground.position.y
	var top := feet - _num("top_dy")
	_low.position = Vector2(field.position.x, top)
	_low.size = Vector2(field.size.x, field.end.y - top)
	_veil.position = Vector2(field.position.x, feet - _num("veil_up"))
	_veil.size = Vector2(field.size.x, _num("veil_up") + _num("veil_down"))
	for r: ColorRect in [_low, _veil]:
		var m := r.material as ShaderMaterial
		m.set_shader_parameter(&"size_px", r.size)
		m.set_shader_parameter(&"t", _t)
		m.set_shader_parameter(&"front", _front)
		m.set_shader_parameter(&"thin", _thin)


func _tint() -> void:
	if hub != null and is_instance_valid(hub.wall):
		hub.wall.smoke = _num("tint") * strength()


func _num(key: String) -> float:
	return float(_cfg[key])
