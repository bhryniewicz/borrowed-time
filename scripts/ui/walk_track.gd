# Tor marszu jednej figury (27.12.2026): logika podaje stopy (x, y) co krok, ekran rysuje częściej – pozycja płynie
# między dwoma ostatnimi krokami. Skok większy niż krok marszu (odrzut Pompy solnej, powrót z celi) = poślizg SLIDE_S.
# Nic nie liczy o drodze: kierunek i przebyte px bierze z samych pozycji.
extends RefCounted

const JUMP := 24.0  # od tylu px to już nie krok
const SLIDE_S := 0.3
const TURN := 0.35  # część kroku w poziomie, od której figura się odwraca (na pionowych odcinkach zostaje)

var face := 1.0  # −1 w lewo, 1 w prawo
var at := Vector2.INF  # pokazywana pozycja
var moved := 0.0  # px marszu od poprzedniej klatki (bez poślizgu)
var wait := 0.0  # tyle s następny poślizg czeka (fala soli dopiero dobiega)

var _from := Vector2.INF
var _to := Vector2.INF
var _here := Vector2.INF
var _off := Vector2.ZERO
var _off_t := SLIDE_S


## Co klatkę: pozycja z logiki, `tick` – czy minął krok logiki, `u` – część bieżącego kroku (0–1).
func step(to: Vector2, tick: bool, u: float, delta: float) -> void:
	if _to == Vector2.INF:
		_from = to
		_to = to
	elif tick or to != _to:
		var d := to - _to
		if d.length() > JUMP:
			_off = at - to
			_off_t = -wait if not Settings.reduce_motion else SLIDE_S
			wait = 0.0
			_from = to
		else:
			_from = _to
			if absf(d.x) > d.length() * TURN:
				face = signf(d.x)
		_to = to
	_off_t = minf(_off_t + delta, SLIDE_S)
	var here := _from.lerp(_to, u)
	moved = here.distance_to(_here) if _here != Vector2.INF and _off_t > delta else 0.0
	_here = here
	at = here + _off * pow(1.0 - maxf(_off_t, 0.0) / SLIDE_S, 3.0)
