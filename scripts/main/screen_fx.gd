# Wstrzasy ekranu i hit-stop (M12, logika efektu; wyglad i podpiecie kamery – Grafik): wezel tworzony przez
# main.gd, dostep statyczny ScreenFX.shake_now(px) / ScreenFX.hit_stop_now(). Tylko warstwa wizualna:
#  - shake(px, frames): przesuniecie celu (Camera2D.offset / CanvasLayer.offset / Node2D.position) o CALE piksele,
#    |px| <= ui.shake_max_px (2), przez ui.shake_frames klatek, potem powrot do zera;
#  - hit_stop(s): zamraza wezly z grupy "hit_stop" (AnimatedSprite2D, GPUParticles2D, AnimationPlayer – speed_scale
#    0) na ui.hit_stop_s czasu rzeczywistego. **Engine.time_scale nigdy** – logika (GameLoop, Run.tick) idzie dalej.
# Wylaczone: Settings.screen_shake == false albo Settings.reduce_motion (wstrzas i hit-stop). Wyzwalacze:
# balance.json → ui.fx_triggers (zdarzenie EventBus → {shake_px, hit_stop, min_rarity?}). Wlasny RNG kierunku
# (kosmetyka, poza strumieniami gry). Spec: docs/mechaniki/ustawienia_i_zapis.md §6.
class_name ScreenFX
extends Node

const GROUP_FREEZE := &"hit_stop"
## Seed kierunku wstrzasu (stala techniczna – kosmetyka).
const SHAKE_SEED := 7

static var instance: ScreenFX = null

## Cel wstrzasu (ustawia UI – np. Camera2D Piwnicy). null = tylko liczenie offsetu (testy).
var target: Node = null
## Biezace przesuniecie w calych pikselach.
var offset: Vector2i = Vector2i.ZERO
var frozen: bool = false
## Liczniki (testy).
var shakes: int = 0
var stops: int = 0

var _frames_left: int = 0
var _amp: int = 0
var _stop_left: float = 0.0
var _saved_speed: Dictionary = {}  # instance_id -> [node, speed]
var _rng := RandomNumberGenerator.new()
var _connections: Array[Dictionary] = []


func _ready() -> void:
	instance = self
	_rng.seed = SHAKE_SEED
	var triggers: Variant = DB.balance.get_value("ui.fx_triggers", {})
	if triggers is Dictionary:
		for ev: Variant in triggers:
			var name := StringName(str(ev))
			if EventBus.has_signal(name):
				var c := _on_event.bind(name)
				EventBus.connect(name, c)
				_connections.append({"signal": name, "callable": c})


func _exit_tree() -> void:
	for c in _connections:
		if EventBus.is_connected(c["signal"], c["callable"]):
			EventBus.disconnect(c["signal"], c["callable"])
	_connections.clear()
	_unfreeze()
	if instance == self:
		instance = null


static func enabled() -> bool:
	return Settings.screen_shake and not Settings.reduce_motion


static func shake_now(px: int = 1) -> void:
	if instance != null:
		instance.shake(px)


static func hit_stop_now() -> void:
	if instance != null:
		instance.hit_stop()


## Efekt dla zdarzenia (czysta funkcja – testy): {shake_px, hit_stop} albo {} (brak wyzwalacza / za niska rzadkosc).
static func fx_for(event: StringName, payload: Dictionary) -> Dictionary:
	var triggers: Variant = DB.balance.get_value("ui.fx_triggers", {})
	if not triggers is Dictionary or not (triggers as Dictionary).has(String(event)):
		return {}
	var t: Dictionary = (triggers as Dictionary)[String(event)]
	if t.has("min_rarity") and int(payload.get("rarity", 0)) < int(t["min_rarity"]):
		return {}
	if bool(payload.get("is_bad", false)) and t.has("min_rarity"):
		return {}
	return {"shake_px": int(t.get("shake_px", 0)), "hit_stop": bool(t.get("hit_stop", false))}


func shake(px: int = 1, frames: int = -1) -> void:
	if not enabled():
		return
	var cap := int(DB.balance.get_value("ui.shake_max_px", 0))
	_amp = clampi(px, 0, cap)
	_frames_left = frames if frames > 0 else int(DB.balance.get_value("ui.shake_frames", 0))
	if _amp > 0 and _frames_left > 0:
		shakes += 1


func hit_stop(seconds: float = -1.0) -> void:
	if not enabled():
		return
	_stop_left = seconds if seconds > 0.0 else float(DB.balance.get_value("ui.hit_stop_s", 0.0))
	if _stop_left <= 0.0:
		return
	stops += 1
	if frozen:
		return
	frozen = true
	for n: Node in get_tree().get_nodes_in_group(GROUP_FREEZE):
		if &"speed_scale" in n:
			_saved_speed[n.get_instance_id()] = [n, n.get(&"speed_scale")]
			n.set(&"speed_scale", 0.0)


func _on_event(payload: Dictionary, event: StringName) -> void:
	var fx := fx_for(event, payload)
	if fx.is_empty():
		return
	if int(fx["shake_px"]) > 0:
		shake(int(fx["shake_px"]))
	if bool(fx["hit_stop"]):
		hit_stop()


func _process(delta: float) -> void:
	if _stop_left > 0.0:
		_stop_left -= delta
		if _stop_left <= 0.0:
			_unfreeze()
	if _frames_left > 0:
		_frames_left -= 1
		offset = Vector2i(_rng.randi_range(-_amp, _amp), _rng.randi_range(-_amp, _amp)) if _frames_left > 0 \
			else Vector2i.ZERO
		_apply()


func _apply() -> void:
	if target == null or not is_instance_valid(target):
		return
	if target is Camera2D:
		(target as Camera2D).offset = Vector2(offset)
	elif target is CanvasLayer:
		(target as CanvasLayer).offset = Vector2(offset)
	elif target is Node2D:
		(target as Node2D).position = Vector2(offset)


func _unfreeze() -> void:
	frozen = false
	for k: Variant in _saved_speed:
		var pair: Array = _saved_speed[k]
		if is_instance_valid(pair[0]):
			(pair[0] as Node).set(&"speed_scale", pair[1])
	_saved_speed.clear()
