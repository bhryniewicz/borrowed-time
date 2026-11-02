# Animacja pixel art w kontrolce UI (TextureRect) z SpriteFrames Animatora – bez AnimatedSprite2D, żeby scena
# HUD zostawała w kontenerach. Tylko podmiana klatek (AtlasTexture z taśmy), czas w tikach: klatka trwa
# duration / fps sekund. `reduce_motion` → klatka 0 (pętle stoją, D: 05_animacje.md §1 p.7).
# `paused = true` zatrzymuje na bieżącej klatce (pauza piasku). Id animacji = id wpisu w data/assets.json.
# Rozmiar i skalę ustawia wcześniej UiAssets.set_sprite() spritem bazowym (klatka 0 ma ten sam kadr).
class_name UiAnim
extends Node

var target: TextureRect = null
var paused := false

var _frames: SpriteFrames = null
var _anim := &""
var _id := &""
var _frame := 0
var _t := 0.0


func _init(p_target: TextureRect = null) -> void:
	target = p_target


## Gra animację o id z data/assets.json (od klatki 0, gdy to inna animacja). Brak taśmy → false (zostaje sprite).
func play(id: StringName) -> bool:
	if id == _id and _frames != null:
		_show()  # ktoś mógł podmienić teksturę (UiAssets.set_sprite) – przywróć bieżącą klatkę
		return true
	_frames = UiAssets.sprite_frames(id)
	_anim = UiAssets.anim_name(id)
	if _frames == null or not _frames.has_animation(_anim):
		_frames = null
		_id = &""
		return false
	_id = id
	_frame = 0
	_t = 0.0
	_show()
	return true


## Powrót do klatki 0 (np. koniec mówienia).
func reset() -> void:
	_frame = 0
	_t = 0.0
	_show()


func _process(delta: float) -> void:
	if _frames == null or target == null:
		return
	if Settings.reduce_motion:
		if _frame != 0:
			_frame = 0
			_t = 0.0
			_show()
		return
	if paused:
		return
	var n := _frames.get_frame_count(_anim)
	var fps := _frames.get_animation_speed(_anim)
	if n <= 1 or fps <= 0.0:
		return
	_t += delta
	var step := _frames.get_frame_duration(_anim, _frame) / fps
	while _t >= step:
		_t -= step
		if _frame + 1 >= n and not _frames.get_animation_loop(_anim):
			_t = 0.0
			break
		_frame = (_frame + 1) % n
		step = _frames.get_frame_duration(_anim, _frame) / fps
	_show()


func _show() -> void:
	if target != null and _frames != null:
		target.texture = _frames.get_frame_texture(_anim, _frame)
