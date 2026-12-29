# Taśmy jednej figury na drodze (stwór, boss; 27.12.2026): `<art>_<stan>` z manifestu – idle, walk, attack, hit, die.
# Punkt zaczepienia Animatora: wpis z polami `spriteframes` i `animations` wystarczy, brak taśmy = figura rusza się
# proceduralnie (Damned, BossFigure). Kadr większy niż sprite: stopy w `anchor` wpisu [x, y], a bez niego w środku dołu;
# skala: wysokość figury na ekranie / `figure_h` wpisu (bez pola – jak sprite).
# `walk_px_s` = tempo marszu, do którego zrobiono chód.
extends RefCounted

const WALK_PX_S := 70.0
const STATES: Array[StringName] = [&"idle", &"walk", &"attack", &"hit", &"die"]
const ACTS: Array[StringName] = [&"charge", &"vent"]  # poza umiejętności bossa, klatki z boss_fx/<id>.gd

var state := &""  # grana taśma; "" – stoi sprite
var t := 0.0  # czas bieżącej klatki
var frame := 0
var done := false  # jednorazowa doszła do końca

var _sprite: TextureRect
var _art := &""
var _still: Texture2D
var _still_filter := CanvasItem.TEXTURE_FILTER_PARENT_NODE
var _rest := Rect2()  # położenie sprite'a statycznego
var _k := 1.0  # px ekranu na px sprite'a
var _walk_at := 0  # klatka chodu, na której przerwało go trafienie albo cios
var _sets: Dictionary = {}  # stan → {frames, anim, rect}


## Po ustawieniu sprite'a statycznego (`sprite.texture`, `position`, `size` – stopy w (0,0) rodzica).
func setup(sprite: TextureRect, art: StringName) -> void:
	_sprite = sprite
	_art = art
	_still = sprite.texture
	_still_filter = sprite.texture_filter
	_rest = Rect2(sprite.position, sprite.size)
	_k = sprite.size.y / maxf(1.0, _still.get_height())
	_sets.clear()
	_walk_at = 0
	state = &""
	for s: StringName in STATES + ACTS:
		var id := StringName("%s_%s" % [art, s])
		var fr := UiAssets.sprite_frames(id)
		var anim := UiAssets.anim_name(id)
		if fr != null and fr.has_animation(anim) and fr.get_frame_count(anim) > 0:
			_sets[s] = {"frames": fr, "anim": anim, "rect": _rect_of(id, fr.get_frame_texture(anim, 0)),
				"filter": UiAssets.texture_filter(id),
				"px_s": float(UiAssets.entry(id).get("walk_px_s", WALK_PX_S))}


func has(s: StringName) -> bool:
	return _sets.has(s)


func length_s(s: StringName) -> float:
	if not has(s):
		return 0.0
	var fr: SpriteFrames = _sets[s]["frames"]
	var sum := 0.0
	for i in fr.get_frame_count(_sets[s]["anim"]):
		sum += fr.get_frame_duration(_sets[s]["anim"], i)
	return sum / maxf(0.1, fr.get_animation_speed(_sets[s]["anim"]))


## Zmiana taśmy; ta sama leci dalej, chyba że `again`. Bez taśmy wraca sprite. `start` – klatka początkowa.
func play(s: StringName, start := 0, again := false) -> void:
	if s == state and not again:
		return
	if state == &"walk":
		_walk_at = frame
	state = s if has(s) else &""
	t = 0.0
	done = false
	if state == &"":
		_sprite.texture = _still
		_fit(_rest, _still_filter)
		return
	_fit(_sets[state]["rect"], _sets[state]["filter"])
	_show(0 if Settings.reduce_motion else posmod(start, _count()))


## Czas w tikach: klatka trwa duration / fps s. „Ogranicz ruch” – klatka 0.
func step(delta: float, loop := true) -> void:
	if state == &"" or done:
		return
	if Settings.reduce_motion:
		if frame != 0:
			_show(0)
		done = not loop
		return
	var fr: SpriteFrames = _sets[state]["frames"]
	var anim: StringName = _sets[state]["anim"]
	var fps := fr.get_animation_speed(anim)
	if fps <= 0.0 or _count() <= 1:
		done = not loop
		return
	t += delta
	var f := frame
	while t >= fr.get_frame_duration(anim, f) / fps:
		t -= fr.get_frame_duration(anim, f) / fps
		f += 1
		if f >= _count():
			f = 0 if loop else _count() - 1
			if not loop:
				done = true
				break
	if f != frame:
		_show(f)


## Droga do następnej klatki 0–1 (dym przenika między klatkami); 0 = nie ma dokąd: poza, koniec taśmy, „Ogranicz ruch”.
func to_next() -> float:
	if state == &"" or done or Settings.reduce_motion or state not in [&"idle", &"walk"] and frame >= _count() - 1:
		return 0.0
	var fr: SpriteFrames = _sets[state]["frames"]
	var anim: StringName = _sets[state]["anim"]
	return clampf(t * fr.get_animation_speed(anim) / maxf(0.01, fr.get_frame_duration(anim, frame)), 0.0, 1.0)


## Jedna klatka taśmy na stałe (gest prowadzony z zewnątrz).
func pose(s: StringName, f: int) -> void:
	if not has(s):
		return
	if s != state:
		play(s)
	if f != frame:
		_show(mini(f, _count() - 1))


## Chód idzie w tempie przebytych px, więc stopy nie jadą po posadzce; po przerwie wraca do swojej klatki.
func walk(px: float) -> void:
	if has(&"walk"):
		play(&"walk", _walk_at)
		step(px / maxf(1.0, _sets[&"walk"]["px_s"]))


func _count() -> int:
	return (_sets[state]["frames"] as SpriteFrames).get_frame_count(_sets[state]["anim"])


func _show(f: int) -> void:
	frame = f
	_sprite.texture = (_sets[state]["frames"] as SpriteFrames).get_frame_texture(_sets[state]["anim"], f)


func _fit(r: Rect2, filter: CanvasItem.TextureFilter) -> void:
	_sprite.texture_filter = filter
	_sprite.custom_minimum_size = r.size  # place_figure ustawia minimum sprite'a – kadr taśmy bywa niższy
	_sprite.size = r.size
	_sprite.position = r.position


func _rect_of(id: StringName, tex: Texture2D) -> Rect2:
	var e := UiAssets.entry(id)
	var px := tex.get_size()
	var a: Variant = e.get("anchor", null)
	if a == null and px == _still.get_size():
		return _rest
	var k := _k
	if e.has("figure_h"):
		k *= CellarArt.bbox(_still, String(_art)).size.y / maxf(1.0, float(e["figure_h"]))
	var feet := Vector2(float(a[0]), float(a[1])) if a is Array else Vector2(px.x * 0.5, px.y)
	return Rect2((-feet * k).round(), (px * k).round())
