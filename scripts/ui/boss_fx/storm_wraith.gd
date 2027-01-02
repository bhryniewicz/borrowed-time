# Inkasent prądu (boss losowy 9) – wygląd wyładowania (02.01.2027, ROBOCZE). Logika i pola stanu:
# scripts/systems/boss_abilities/storm_wraith.gd.
# Ładowanie: postać przysiada (taśma `charge`), pod nią błękitna plama, a po posadzce od Maszyny do Maszyny
# zapala się kreskowana droga; cele mają znak z numerem skoku. Uderzenie: taśma `vent`, piorun z przewodnika
# na plecach skacze po kolei, przy każdej Maszynie błysk; potem po wyłączonych Maszynach biegają iskry.
# Wszystko liczone ze stanu (`since_s`), więc pauza zatrzymuje też pioruny. Barwy, czasy i miejsce przewodnika na
# klatkach taśm: data/boss_fx/storm_wraith.json. „Ogranicz ruch”: jedna poza, jeden rysunek pioruna, iskry stoją.
extends "res://scripts/ui/boss_fx/_basic.gd"

const DATA := "res://data/boss_fx/storm_wraith.json"
const CHARGE := "charge"
const TAPE_FPS := 16.0  # taśmy charge i vent w manifeście
const AIM := Vector2(48, 30)  # gdzie w Maszynę (układ MachineView) bije piorun
const FOOT := Vector2(48, 84)  # pod Maszyną: koniec drogi na posadzce
const STEP_PX := 26.0  # odcinek łamanej
const GOLDEN := 1.618034

var _cfg: Dictionary = {}
var _tip := Vector2.INF
var _t := 0.0


func _init() -> void:
	super()
	name = "BossFxStormWraith"
	icon = &"boss_fx_storm_wraith_icon"
	_ground.draw.connect(_draw_path)


func setup(layer: Control) -> void:
	super(layer)
	_cfg = JSON.parse_string(FileAccess.get_file_as_string(DATA))


func _exit_tree() -> void:
	super()
	var fig: BossFigure = _hub.boss()
	if fig != null:
		fig.act = &""


func update(snap: Dictionary) -> void:
	super(snap)
	_t += get_process_delta_time()
	var fig: BossFigure = _hub.boss()
	if fig == null:
		return
	_pose(fig)
	_tip = _conductor(fig) if not _s.is_empty() else Vector2.INF


# --- postać --------------------------------------------------------------------------------------------------------

func _pose(fig: BossFigure) -> void:
	var calm := Settings.reduce_motion
	var since := _since()
	fig.act = &""
	if _charging():
		fig.act = &"charge"
		fig.act_frame = 0 if calm else int(_done() * TAPE_FPS) % _frames(&"charge")
	elif since >= 0.0 and since * TAPE_FPS < _frames(&"vent"):
		fig.act = &"vent"
		fig.act_frame = 0 if calm else int(since * TAPE_FPS)


func _frames(tape: StringName) -> int:
	return maxi(1, ((_cfg["conductor"] as Dictionary)[String(tape)] as Array).size())


func _charging() -> bool:
	return str(_s.get("phase", "")) == CHARGE


func _since() -> float:
	return float(_s.get("since_s", -1.0))


func _done() -> float:
	return maxf(0.0, float(_s.get("phase_s", 0.0)) - float(_s.get("next_in_s", 0.0)))


## Czubek przewodnika w układzie świata na klatce, którą widać.
func _conductor(fig: BossFigure) -> Vector2:
	var list: Array = (_cfg["conductor"] as Dictionary).get(String(fig._tape.state), [])
	if list.is_empty():
		return fig.position + Vector2(0, -fig._px.y)
	var at: Array = list[mini(fig._tape.frame, list.size() - 1)]
	var k := fig._sprite.size.x / maxf(1.0, fig._sprite.texture.get_width())
	return fig.position + fig._body.position + Vector2(float(at[0]) * fig._body.scale.x, float(at[1])) * k


# --- posadzka: plama pod bossem i droga wyładowania ----------------------------------------------------------------

func _draw_path() -> void:
	if not _charging() or not _feet.is_finite():
		return
	var u := clampf(_done() / maxf(0.01, float(_s["phase_s"])), 0.0, 1.0)
	var pool: Array = _cfg["pool_px"]
	for i in 2:  # dwa płaskie stopnie
		var r := float(pool[i]) * lerpf(0.55, 1.0, u)
		_ground.draw_set_transform(_feet, 0.0, Vector2(1.0, 0.42))
		_ground.draw_circle(Vector2.ZERO, r, Color(Pal.VOLT_DARK, float((_cfg["pool_a"] as Array)[i])))
	_ground.draw_set_transform(Vector2.ZERO)
	var at := _spots(FOOT)
	var lit := u * (at.size() - 1)
	for i in at.size() - 1:
		_dashes(at[i], at[i + 1], clampf(lit - i, 0.0, 1.0))


func _dashes(from: Vector2, to: Vector2, lit: float) -> void:
	var step := float(_cfg["dash_px"])
	var n := maxi(1, int(from.distance_to(to) / step))
	for i in n:
		var a := from.lerp(to, (i + 0.2) / n)
		var b := from.lerp(to, (i + 0.8) / n)
		_ground.draw_line(a, b, Color(Pal.VOID, 0.8), 9.0, true)
		_ground.draw_line(a, b, Pal.VOLT if float(i) / n < lit else Pal.STEEL_DARK, 5.0, true)


## Boss i jego cele w kolejności skoków; `off` – punkt na Maszynie.
func _spots(off: Vector2) -> PackedVector2Array:
	var out: PackedVector2Array = [_feet]
	for id: int in _s.get("targets", []):
		var v: MachineView = _hub.floor_view.view(id)
		if v != null:
			out.append(v.position + off)
	return out


# --- pioruny --------------------------------------------------------------------------------------------------------

func _draw() -> void:
	if _cfg.is_empty() or not _tip.is_finite():
		return
	var since := _since()
	var at := _spots(AIM)
	at[0] = _tip
	if since >= 0.0:
		_draw_sparks(at, since)
		_draw_chain(at, since)
	if _charging():
		_draw_marks()


func _draw_chain(at: PackedVector2Array, since: float) -> void:
	var calm := Settings.reduce_motion
	var hold := float(_cfg["bolt_s"])
	var turn := 0 if calm else int(since / float(_cfg["redraw_s"]))
	for i in at.size() - 1:
		var t := since - (0.0 if calm else i * float(_cfg["hop_s"]))
		if t < 0.0 or t >= hold:
			continue
		var w := float(_cfg["bolt_px"]) * (1.0 if t < hold * 0.5 else 0.6)
		var seed_at := i * 31 + turn * 7 + int(_s.get("fired", 0)) * 3
		var main := _jag(at[i], at[i + 1], seed_at, 0.16)
		for k in 2:  # odnogi
			var root := main[clampi(int(main.size() * (0.35 + 0.3 * k)), 0, main.size() - 1)]
			var way := (at[i + 1] - at[i]).angle() + lerpf(0.5, 1.1, _rnd(seed_at + k)) * (1.0 if k == 0 else -1.0)
			_bolt(_jag(root, root + Vector2.from_angle(way) * float(_cfg["fork_px"]), seed_at + 50 + k, 0.2), w * 0.5)
		_bolt(main, w)
		_burst(at[i + 1], t / hold, seed_at)


## Płaski błysk w miejscu uderzenia: ostra gwiazda, trzy równe wielkości.
func _burst(at: Vector2, u: float, seed_at: int) -> void:
	var step := mini(int(u * 3.0), 2)
	var r := float(_cfg["burst_px"]) * (1.0 - 0.28 * step)
	for layer: Array in [[1.16, Pal.VOID], [1.0, Pal.VOLT], [0.58, Color(str(_cfg["core"]))]]:
		var pts: PackedVector2Array = []
		for i in 16:
			var far := r * (lerpf(0.75, 1.1, _rnd(seed_at + i)) if i % 2 == 0 else 0.42) * float(layer[0])
			pts.append(at + Vector2.from_angle(TAU * i / 16.0 + step * 0.2) * far)
		draw_colored_polygon(pts, layer[1])


## Iskry biegające po wyłączonych Maszynach, aż wrócą.
func _draw_sparks(at: PackedVector2Array, since: float) -> void:
	if since >= float(_s.get("disable_s", 0.0)):
		return
	var tick := 0 if Settings.reduce_motion else int(since / float(_cfg["spark_step_s"]))
	for i in range(1, at.size()):
		if since < (i - 1) * float(_cfg["hop_s"]):  # piorun jeszcze tu nie doskoczył
			break
		for k in 3:
			var seed_at := i * 41 + k * 13 + tick * 5
			if _rnd(seed_at) < 0.4 and tick > 0:
				continue
			var from := at[i] + Vector2((_rnd(seed_at + 1) - 0.5) * 84.0, _rnd(seed_at + 2) * 52.0 - 12.0)
			var way := Vector2.from_angle(_rnd(seed_at + 3) * TAU) * float(_cfg["spark_px"])
			_bolt(_jag(from, from + way, seed_at + 4, 0.28), 4.0)


func _bolt(pts: PackedVector2Array, w: float) -> void:
	draw_polyline(pts, Pal.VOID, w + 5.0, true)
	draw_polyline(pts, Pal.VOLT, w, true)
	draw_polyline(pts, Color(str(_cfg["core"])), maxf(1.5, w * 0.45), true)


## Łamana z ostrymi załamaniami; `wide` – wychylenie jako część odcinka drogi.
func _jag(from: Vector2, to: Vector2, seed_at: int, wide: float) -> PackedVector2Array:
	var n := clampi(int(from.distance_to(to) / STEP_PX), 3, 14)
	var side := (to - from).orthogonal().normalized() * minf(from.distance_to(to) * wide, 30.0)
	var out: PackedVector2Array = [from]
	for i in range(1, n):
		var turn := 1.0 if i % 2 == 0 else -1.0
		if _rnd(seed_at * 5 + i * 3) < 0.3:  # czasem dwa razy w tę samą stronę: nierówny zygzak
			turn = -turn
		var off := (_rnd(seed_at * 17 + i) * 0.95 + 0.1) * turn
		out.append(from.lerp(to, (i + (_rnd(seed_at + i * 9) - 0.5) * 0.8) / n) + side * off)
	out.append(to)
	return out


## Stała liczba 0–1 dla numeru – sam rysunek, nie losowanie gry.
static func _rnd(i: int) -> float:
	return fposmod(sin(i * GOLDEN * 7.13) * 43758.5453, 1.0)


# --- znaki na celach -------------------------------------------------------------------------------------------------

func _draw_marks() -> void:
	var f := get_theme_font(&"font", &"LabelTitle")
	var px := get_theme_font_size(&"font_size", &"LabelTitle")
	var n := 0
	for id: int in _s.get("targets", []):
		n += 1
		var v: MachineView = _hub.floor_view.view(id)
		if v == null:
			continue
		var box := Rect2(Vector2.ZERO, Vector2(ICON + PAD * 3.0 + 16.0, ICON + PAD * 2.0))
		box.position = (v.position + MARK - box.size * 0.5).round()
		draw_rect(box, Pal.VOID)
		draw_rect(box.grow(-1.0), Pal.VOLT)
		draw_rect(box.grow(-3.0), Pal.VOID_2)
		draw_texture_rect(UiAssets.texture(icon), Rect2(box.position + Vector2(PAD, PAD), Vector2(ICON, ICON)), false)
		var digit := Vector2(box.end.x - PAD - 9.0, box.get_center().y - 1.0)
		PhaseBossBar.say(self, f, px, str(n), digit, Pal.BONE)
