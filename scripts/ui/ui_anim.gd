# Animacja pixel art w kontrolce UI (TextureRect) z SpriteFrames Animatora – bez AnimatedSprite2D, żeby scena
# HUD zostawała w kontenerach. Tylko podmiana klatek (AtlasTexture z taśmy), czas w tikach: klatka trwa
# duration / fps sekund. `reduce_motion` → pętle na klatce 0, akcje jednorazowe od razu na ostatniej klatce
# z `finished` (05_animacje.md §1 p.7, audyt M12).
# `paused = true` zatrzymuje na bieżącej klatce (pauza piasku). Id animacji = id wpisu w data/assets.json.
# Rozmiar i skalę ustawia wcześniej UiAssets.set_sprite() spritem bazowym (klatka 0 ma ten sam kadr).
class_name UiAnim
extends Node

signal finished

var target: TextureRect = null
var paused := false
## M12: hit-stop wizualny (ScreenFX, grupa `hit_stop`) ustawia 0 na ok. 0,08 s; logika gry idzie dalej.
var speed_scale := 1.0

var _frames: SpriteFrames = null
var _anim := &""
var _id := &""
var _frame := 0
var _t := 0.0
var _done := false


func _init(p_target: TextureRect = null) -> void:
	target = p_target
	add_to_group(&"hit_stop")


## Gra animację o id z data/assets.json (od klatki 0, gdy to inna animacja). Brak taśmy → false (zostaje sprite).
## `anim` – nazwa animacji w SpriteFrames wpisu (M2: jeden .tres ma idle/work/work_reduced…); puste = pierwsza.
func play(id: StringName, anim: StringName = &"") -> bool:
	var name := anim if anim != &"" else UiAssets.anim_name(id)
	if id == _id and name == _anim and _frames != null:
		_show()  # ktoś mógł podmienić teksturę (UiAssets.set_sprite) – przywróć bieżącą klatkę
		return true
	_frames = UiAssets.sprite_frames(id)
	_anim = name
	if _frames == null or not _frames.has_animation(_anim):
		_frames = null
		_id = &""
		_anim = &""
		return false
	_id = id
	_frame = 0
	_t = 0.0
	_done = false
	_show()
	return true


## Zatrzymuje animację (zostaje bieżąca tekstura celu).
func stop() -> void:
	_frames = null
	_id = &""
	_anim = &""


## Skok do klatki (np. `hit_frame` wyniku albo ostatnia klatka przy „Ogranicz ruch”).
func show_frame(i: int) -> void:
	if _frames == null:
		return
	_frame = clampi(i, 0, _frames.get_frame_count(_anim) - 1)
	_t = 0.0
	_show()


## Bieżąca klatka (np. moment `hit_frame` animacji jednorazowej).
func frame() -> int:
	return _frame


func frame_count() -> int:
	return _frames.get_frame_count(_anim) if _frames != null else 0


## Metadana `hit_frame` SpriteFrames (słownik anim → klatka); brak → ostatnia klatka.
func hit_frame() -> int:
	if _frames == null:
		return 0
	var meta: Variant = _frames.get_meta(&"hit_frame", {})
	if meta is Dictionary and (meta as Dictionary).has(String(_anim)):
		return int((meta as Dictionary)[String(_anim)])
	if meta is Dictionary and (meta as Dictionary).has(_anim):
		return int((meta as Dictionary)[_anim])
	return frame_count() - 1


func is_playing(anim: StringName) -> bool:
	return _frames != null and _anim == anim


## Powrót do klatki 0 (np. koniec mówienia).
func reset() -> void:
	_frame = 0
	_t = 0.0
	_show()


func _process(delta: float) -> void:
	if _frames == null or target == null:
		return
	if Settings.reduce_motion:
		# Pętle stoją na klatce 0; akcja jednorazowa – od razu stan końcowy i `finished` (audyt M12, 05_animacje §1).
		if not _frames.get_animation_loop(_anim):
			if not _done:
				_frame = _frames.get_frame_count(_anim) - 1
				_done = true
				_show()
				finished.emit()
			return
		if _frame != 0:
			_frame = 0
			_t = 0.0
			_show()
		return
	if paused or _done:
		return
	var n := _frames.get_frame_count(_anim)
	var fps := _frames.get_animation_speed(_anim)
	if n <= 1 or fps <= 0.0:
		return
	_t += delta * speed_scale
	var step := _frames.get_frame_duration(_anim, _frame) / fps
	while _t >= step:
		_t -= step
		if _frame + 1 >= n and not _frames.get_animation_loop(_anim):
			_t = 0.0
			_done = true
			finished.emit()
			break
		_frame = (_frame + 1) % n
		step = _frames.get_frame_duration(_anim, _frame) / fps
	_show()


func _show() -> void:
	if target != null and _frames != null:
		target.texture = _frames.get_frame_texture(_anim, _frame)
