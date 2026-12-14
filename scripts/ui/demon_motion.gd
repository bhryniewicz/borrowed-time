# DemonMotion (nowy styl 22.11.2026, INSTRUKCJA_DLA_LLM §9): ruch statycznego sprajta demona w kodzie zamiast
# starych taśm `demon_counter_*` / `demon_avatar_*`. Rusza tylko pozycją, skalą, obrotem i `self_modulate` celu
# (TextureRect z popiersiem albo portretem) – bez podmiany pikseli i bez shaderów:
# - talk (póki trwa tekst): `scale` 1 ↔ 1 + demon_talk_scale co demon_talk_s;
# - angry (stan `demon_counter_angry`): `self_modulate` w stronę `Pal.ALARM` o demon_angry_tint; przy mówieniu
#   (angry_talk) dodatkowo wstrząs ±demon_angry_shake_px w poziomie;
# - look(-1 / 0 / 1) (`look_left` / `look_right`): przesunięcie ±demon_look_px i przechył ±demon_look_deg w
#   demon_look_s (Tween, ease out);
# - pleased: uniesienie o −demon_pleased_px i powrót w demon_pleased_s (Tween);
# - idle (`breath = true`): delikatny oddech `scale.y` 1 → 1 + demon_breath_y w demon_breath_s.
# Liczby z `ui.demon_*` w balance.json. Punkt zaczepienia `pivot` (ułamek rozmiaru celu): popiersie – środek dołu,
# portret – środek. Pozycję bazową ustawia ekran (layout / kontener) – zmianę z zewnątrz wykrywa sam.
# `Settings.reduce_motion`: bez pulsu, oddechu, wstrząsu i uniesienia; spojrzenie od razu w stanie końcowym; odcień
# złości zostaje (to stan, nie ruch).
class_name DemonMotion
extends Node

var target: Control = null
var pivot := Vector2(0.5, 1.0)
var breath := true

var look_t := 0.0  # −1 lewo … 1 prawo (Tween)
var lift_t := 0.0  # 0 … 1 (Tween)

var _talking := false
var _angry := false
var _t := 0.0
var _talk_t := 0.0
var _base := Vector2.ZERO
var _written := Vector2.INF
var _look_tw: Tween = null
var _lift_tw: Tween = null


func _init(p_target: Control = null, p_pivot := Vector2(0.5, 1.0), p_breath := true) -> void:
	target = p_target
	pivot = p_pivot
	breath = p_breath


static func ui(key: StringName, fallback: float) -> float:
	return float(DB.balance.get_value("ui.%s" % key, fallback))


## Mówi (puls skali) – póki `on`.
func talk(on: bool) -> void:
	if on and not _talking:
		_talk_t = 0.0
	_talking = on


## Zły demon: odcień `alarm`, przy mówieniu wstrząs.
func set_angry(on: bool) -> void:
	_angry = on


## Stany jak stare taśmy lady: `idle`, `talk`, `angry`, `angry_talk`, `look_left`, `look_right`, `pleased`.
func set_state(state: StringName) -> void:
	match state:
		&"look_left":
			look(-1)
		&"look_right":
			look(1)
		&"pleased":
			pleased()
		&"talk":
			talk(true)
		&"angry":
			set_angry(true)
		&"angry_talk":
			set_angry(true)
			talk(true)
		_:
			look(0)
			talk(false)
			set_angry(false)


## Spojrzenie w bok (−1 / 0 / 1) – przesunięcie i przechył w demon_look_s.
func look(dir: int) -> void:
	var to := float(clampi(dir, -1, 1))
	if _look_tw != null and _look_tw.is_valid():
		_look_tw.kill()
	if Settings.reduce_motion or not is_inside_tree():
		look_t = to
		return
	_look_tw = create_tween()
	_look_tw.tween_property(self, "look_t", to, maxf(0.01, ui(&"demon_look_s", 0.3))) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Zadowolenie: uniesienie i powrót w demon_pleased_s (połowa w górę, połowa w dół).
func pleased() -> void:
	if _lift_tw != null and _lift_tw.is_valid():
		_lift_tw.kill()
	lift_t = 0.0
	if Settings.reduce_motion or not is_inside_tree():
		return
	var half := maxf(0.01, ui(&"demon_pleased_s", 1.2) * 0.5)
	_lift_tw = create_tween()
	_lift_tw.tween_property(self, "lift_t", 1.0, half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_lift_tw.tween_property(self, "lift_t", 0.0, half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	_t += delta
	_talk_t += delta
	var rm := Settings.reduce_motion
	var sc := Vector2.ONE
	if _talking and not rm:
		var half := maxf(0.01, ui(&"demon_talk_s", 0.18))
		var k := 0.5 - 0.5 * cos(PI * _talk_t / half)
		sc *= 1.0 + ui(&"demon_talk_scale", 0.015) * k
	elif breath and not rm:
		var period := maxf(0.1, ui(&"demon_breath_s", 3.0))
		sc.y *= 1.0 + ui(&"demon_breath_y", 0.006) * (0.5 - 0.5 * cos(TAU * _t / period))
	var off := Vector2(ui(&"demon_look_px", 10.0) * look_t, -ui(&"demon_pleased_px", 6.0) * lift_t)
	if _angry and _talking and not rm:
		off.x += roundf(ui(&"demon_angry_shake_px", 3.0) * sin(TAU * ui(&"demon_angry_shake_hz", 14.0) * _talk_t))
	off = off.round()
	if not target.position.is_equal_approx(_written):
		_base = target.position  # ekran albo kontener ustawił nową pozycję
	target.pivot_offset = target.size * pivot
	target.scale = sc
	target.rotation_degrees = ui(&"demon_look_deg", 3.0) * look_t
	target.position = _base + off
	_written = target.position
	target.self_modulate = Color.WHITE.lerp(Pal.ALARM, clampf(ui(&"demon_angry_tint", 0.25), 0.0, 1.0)) \
		if _angry else Color.WHITE
