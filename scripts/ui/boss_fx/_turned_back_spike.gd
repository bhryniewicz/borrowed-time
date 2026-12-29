# Kolec Odwróconego na jednym oznaczonym gnieździe: lot znad bossa, zawis nad celem, wbicie, wyrwanie. Żyje w warstwie
# stworów (kolejność wg position.y = stopy). Im mniej życia ma kolec (`hp`), tym bardziej wychodzi z posadzki.
# `pose()` co klatkę; „Ogranicz ruch” = od razu na miejscu.
extends Control

const SPIKE := &"boss_fx_turned_back_spike"
const RUBBLE := &"boss_fx_turned_back_rubble"
const FLY_S := 0.9
const FALL_S := 0.1
const SETTLE_S := 0.6
const RIP_S := 0.55
const HOVER := 72.0  # ostrze nad stopami pustego gniazda, zanim spadnie
const HOVER_TRAP := 118.0  # nad bryłą Maszyny
const LIFT_S := 0.35  # przed samym ciosem kolec się unosi
const LIFT := 34.0
const FLY_ARC := 90.0
const SINK := 66.0  # tyle ostrza siedzi w posadzce
const LOOSE := 34.0  # o tyle wychodzi, zanim wypadnie
const TRAP_AT := Vector2(4, -34)  # w pułapce ostrze siedzi w bryle
const TILT := 0.13
const BACK_TILT := PI - 0.15  # tak siedzi w plecach: ostrzem w górę
const BACK_K := 0.37  # i taki jest tam mały; w locie rośnie
const RIP_RISE := 190.0
const RIP_TURN := 3.6
const LIGHT := Color(1.35, 1.3, 1.35)  # rozjaśnienie na ciemnej posadzce

var trap := false
var hp := 1.0
var side := 1.0  # zwrot bossa, gdy kolec wylatuje

var _state := ""
var _t := 0.0
var _left := 0.0  # do wbicia
var _from := Vector2.ZERO  # plecy bossa, względem gniazda
var _jolt := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiAssets.linear(self)
	visible = false


## `state`: marked | aimed | spiked; `left_s` – do wbicia, `from` – plecy bossa w układzie rodzica.
func pose(state: String, left_s: float, life: float, from: Vector2, delta: float) -> void:
	_t += delta
	_jolt = maxf(0.0, _jolt - delta * 4.0)
	if state != _state:
		var was := _state
		_state = state
		_t = 0.0
		if state == "marked" and (was == "spiked" or was == "aimed"):  # cios w tej samej chwili od razu wyrywa
			_state = "ripped"
		elif state == "aimed":
			_from = from - position
	elif state == "marked" and _t > RIP_S:
		_state = state
	if life < hp - 0.001:
		_jolt = 1.0
	hp = life if state == "spiked" else hp if _state == "ripped" else 1.0
	_left = left_s
	visible = _state == "aimed" or _state == "spiked" or _state == "ripped"
	z_index = 5 if _state == "aimed" or _state == "ripped" else 0  # lot nad innymi
	if visible:
		queue_redraw()


func state() -> String:
	return _state


## Chwila uderzenia po wejściu w `spiked`.
func hit_now(delta: float) -> bool:
	return _state == "spiked" and _t >= FALL_S and _t - delta < FALL_S


func _draw() -> void:
	var still := Settings.reduce_motion
	var at := Vector2.ZERO
	var tilt := TILT if trap else -TILT * 0.6
	var keep := SINK - LOOSE * (1.0 - hp)
	var grow := 1.0
	match _state:
		"aimed":
			keep = 0.0
			at = Vector2(0, -_hover())
			if not still:
				var u := smoothstep(0.0, 1.0, clampf(_t / FLY_S, 0.0, 1.0))
				at = _from.lerp(at, u) - Vector2(0, sin(u * PI) * FLY_ARC)
				tilt = lerpf(BACK_TILT * side, 0.0, u) + sin(_t * 31.0) * 0.012 * u
				grow = lerpf(BACK_K, 1.0, u)
				at.y -= LIFT * smoothstep(0.0, 1.0, 1.0 - clampf(_left / LIFT_S, 0.0, 1.0))
		"spiked":
			var base := TRAP_AT if trap else Vector2.ZERO
			at = base
			if not still:
				var u := clampf(_t / FALL_S, 0.0, 1.0)
				at = Vector2(0, -_hover() - LIFT).lerp(base, u * u)
				keep *= smoothstep(0.7, 1.0, u)
				var swing := exp(-_t * 6.0) * 0.16 if _t < SETTLE_S and u >= 1.0 else 0.0
				tilt = tilt * u + sin(_t * 48.0) * (swing + _jolt * 0.03)
		"ripped":
			if still:
				return
			var u := clampf(_t / RIP_S, 0.0, 1.0)
			at = (TRAP_AT if trap else Vector2.ZERO) - Vector2(-50.0 * u, RIP_RISE * (1.0 - pow(1.0 - u, 2.0)))
			tilt += RIP_TURN * u
			keep = 0.0
			self_modulate.a = 1.0 - smoothstep(0.6, 1.0, u)
	if _state != "ripped":
		self_modulate.a = 1.0
	_blade(at, tilt, keep, grow)
	if _state == "spiked" and not trap and (still or _t >= FALL_S):
		var tex := UiAssets.texture(RUBBLE)
		var s := tex.get_size() * UiAssets.display_scale(RUBBLE)
		draw_texture_rect(tex, Rect2(Vector2(-s.x * 0.5, -s.y * 0.62), s), false)


func _hover() -> float:
	return HOVER_TRAP if trap else HOVER


## Kolec ostrzem w `at`, bez dolnych `cut` px (siedzą w posadzce); `grow` – skala.
func _blade(at: Vector2, tilt: float, cut: float, grow: float) -> void:
	var tex := UiAssets.texture(SPIKE)
	var k := UiAssets.display_scale(SPIKE)
	var s := tex.get_size() * k
	draw_set_transform(at, tilt, Vector2(grow, grow))
	draw_texture_rect_region(tex, Rect2(-s.x * 0.5, -s.y + cut, s.x, s.y - cut),
		Rect2(0, 0, tex.get_width(), tex.get_height() - cut / k), LIGHT)
	draw_set_transform(Vector2.ZERO)
