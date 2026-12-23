# AlembicDistillFx – PROPOZYCJA (23.12.2026): efekty hazardu Alembiku na całym ekranie: iskry z naczynia do bębna,
# kamień przed bębnem przeskakujący na wyższy poziom, przelot do drabinki / magazynu, pęknięcie naczynia i szary dym.
# Światło, iskry i dym rysowane w widoku ×1/3 (640×360, Nearest) – jedna kratka = 3 px; kamień w skali całkowitej.
# Tylko tokeny. „Ogranicz ruch”: bez iskier, błysków, dymu i lotu – kamień i napis od razu.
class_name AlembicDistillFx
extends Control

const G := 3.0
const VIEW := Vector2i(640, 360)
const NATIVE := 32.0
const FEED := 46
const FEED_S := 0.55
const POP_K := 4  # kamień przed bębnem: px ekranu na piksel rysunku
const RISE_S := 0.22
const SHIVER_S := 0.62  # stary kamień drży, zanim przeskoczy
const HOLD_S := 1.15
const FLY_S := 0.40
const PUFFS := 30
const SMOKE_S := 2.6
const SHARDS := 22

var _clock := 0.0
var _view: SubViewport
var _ink: Control
var _icon: TextureRect
var _plaque: ReelPlaque
var _jobs: Array[Dictionary] = []  # {kind, t, len, at, …}


func _init() -> void:
	name = "DistillFx"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1920, 1080)


func _ready() -> void:
	_view = SubViewport.new()
	_view.size = VIEW
	_view.transparent_bg = true
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	_ink = Control.new()
	_ink.size = VIEW
	_ink.draw.connect(_draw_jobs)
	_view.add_child(_ink)
	var r := LevelPaper.art(_view.get_texture(), Rect2(Vector2.ZERO, Vector2(VIEW) * G))
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(r)
	_icon = LevelPaper.art(null, Rect2())
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon.visible = false
	add_child(_icon)
	_plaque = ReelPlaque.new()
	_plaque.thick = 3
	add_child(_plaque)


func _process(delta: float) -> void:
	_clock += delta
	for j in _jobs:
		j["t"] += delta
	_jobs = _jobs.filter(func(j: Dictionary) -> bool: return j["t"] < j["len"])
	_ink.queue_redraw()


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _add(kind: StringName, at: Vector2, len_s: float, more := {}) -> void:
	if Settings.reduce_motion:
		return
	var j := {"kind": kind, "t": 0.0, "len": len_s, "at": (at / G).floor()}
	j.merge(more)
	_jobs.append(j)


# --- sceny ----------------------------------------------------------------------------------------------------------

## Naczynie oddaje zawartość do bębna.
func feed(from: Vector2, to: Vector2) -> void:
	_add(&"feed", from, FEED_S + 0.6, {"to": (to / G).floor()})


## Kamień `old` staje przed bębnem, drży i w błysku zamienia się w `next`. Kończy się, gdy nowy stoi.
func ascend(at: Vector2, old: String, next: String, words: String, on_flash: Callable) -> void:
	_set_icon(old, at, POP_K)
	if not Settings.reduce_motion:
		var t := 0.0
		while t < RISE_S + SHIVER_S:
			var k := clampf((t - RISE_S) / SHIVER_S, 0.0, 1.0)
			var rise := 1.0 - pow(1.0 - clampf(t / RISE_S, 0.0, 1.0), 2.0)
			var j := int(t * 40.0)
			var amp := 9.0 * k
			var off := Vector2(AlembicWinFx.rnd(j, 1.0) - 0.5, AlembicWinFx.rnd(j, 2.0) - 0.5) * amp * 2.0
			_set_icon(old, at + Vector2(0, 60.0 * (1.0 - rise)) + off.snappedf(G), POP_K if rise > 0.5 else 2)
			_icon.modulate = Color.WHITE.lerp(Color(2.2, 2.2, 2.2), k * k)
			if not _has(&"pull"):
				_add(&"pull", at, SHIVER_S, {"cols": AlembicWinFx.colors(next)})
			t += get_process_delta_time()
			await get_tree().process_frame
	_icon.modulate = Color.WHITE
	var tier := AlembicWinFx.tier_of(next)
	var cols := AlembicWinFx.colors(next)
	AudioHub.play(["alembic_win_1", "alembic_win_2", "alembic_win_2"][tier])
	_add(&"rays", at, 0.9 + 0.3 * tier, {"cols": [Pal.BONE, Pal.GRACE, Pal.GRACE_DARK],
		"n": 12 + tier * 2, "r": 78.0 + 14.0 * tier})
	_add(&"sparks", at, 1.0, {"cols": cols, "n": 40 + tier * 20, "v": 150.0 + 20.0 * tier})
	on_flash.call()
	say([[words, 32, Pal.BONE]], at + Vector2(0, 118), Pal.GRACE_DARK)
	if not Settings.reduce_motion:
		_set_icon(next, at, POP_K + 2)
		await _wait(0.06)
		_set_icon(next, at, POP_K + 1)
		await _wait(0.07)
	_set_icon(next, at, POP_K)
	await _wait(HOLD_S)


## Kamień leci z `from` do `to` łukiem, malejąc do ×3.
func fly(key: String, from: Vector2, to: Vector2) -> void:
	_plaque.visible = false
	if not Settings.reduce_motion:
		AudioHub.play("alembic_fly")
		_add(&"trail", from, FLY_S + 0.2, {"to": (to / G).floor(), "cols": AlembicWinFx.colors(key)})
		var t := 0.0
		while t < FLY_S:
			var u := t / FLY_S
			_set_icon(key, _arc(from, to, u * u * (1.6 - 0.6 * u)), POP_K if u < 0.3 else 3)
			t += get_process_delta_time()
			await get_tree().process_frame
	_icon.visible = false
	_add(&"sparks", to, 0.6, {"cols": AlembicWinFx.colors(key), "n": 14, "v": 90.0})


## Kamień przed bębnem z napisem (odbiór w wariancie B).
func show_gem(key: String, at: Vector2, words: String) -> void:
	_set_icon(key, at, POP_K)
	_add(&"sparks", at, 0.7, {"cols": AlembicWinFx.colors(key), "n": 22, "v": 120.0})
	say([[words, 32, Pal.BONE]], at + Vector2(0, 118), Pal.BLOOD)
	await _wait(0.7)


func say(lines: Array, at: Vector2, border: Color) -> void:
	_plaque.border = border
	_plaque.set_lines(lines)
	_plaque.place(at)
	_plaque.visible = true


func hush() -> void:
	_plaque.visible = false
	_icon.visible = false


## Naczynie pęka: rysy na bańce, odłamki szkła, szary dym.
func shatter(bulb: Vector2) -> void:
	_add(&"cracks", bulb, 1.5)
	_add(&"shards", bulb, 1.1)
	_add(&"smoke", bulb, SMOKE_S, {"n": PUFFS, "wide": 26.0})


## Dym z okna bębna po porażce.
func smoke(at: Vector2) -> void:
	_add(&"smoke", at, SMOKE_S, {"n": 16, "wide": 30.0})


func _has(kind: StringName) -> bool:
	return _jobs.any(func(j: Dictionary) -> bool: return j["kind"] == kind)


func _set_icon(key: String, c: Vector2, k: int) -> void:
	_icon.texture = UiAssets.texture(AlembicStore.icon_id(key))
	_icon.size = Vector2.ONE * (28.0 if key == AlembicStore.SOULS else NATIVE) * float(k)
	_icon.position = (c - _icon.size * 0.5).round()
	_icon.visible = true


static func _arc(a: Vector2, b: Vector2, k: float) -> Vector2:
	var mid := a.lerp(b, 0.4) + Vector2(0, -160)
	return a.lerp(mid, k).lerp(mid.lerp(b, k), k)


# --- rysunek (kratki) -----------------------------------------------------------------------------------------------

func _dot(p: Vector2, n: int, col: Color) -> void:
	_ink.draw_rect(Rect2(p.floor(), Vector2(n, n)), col)


func _draw_jobs() -> void:
	for j in _jobs:
		var t: float = j["t"]
		match j["kind"]:
			&"feed":
				_draw_feed(j, t)
			&"pull":
				_draw_pull(j, t / float(j["len"]))
			&"rays":
				_draw_rays(j, t / float(j["len"]))
			&"sparks":
				_draw_sparks(j, t)
			&"trail":
				_draw_trail(j, t)
			&"cracks":
				_draw_cracks(j, t)
			&"shards":
				_draw_shards(j, t)
			&"smoke":
				_draw_smoke(j, t)


func _draw_feed(j: Dictionary, t: float) -> void:
	for i in FEED:
		var u := (t - AlembicWinFx.rnd(i, 1.0) * 0.55) / FEED_S
		if u <= 0.0 or u >= 1.0:
			continue
		var a: Vector2 = j["at"] + Vector2(AlembicWinFx.rnd(i, 2.0) - 0.5, AlembicWinFx.rnd(i, 3.0) - 0.5) * 30.0
		var b: Vector2 = j["to"]
		var mid := a.lerp(b, 0.35) + Vector2(0, -50.0 - 60.0 * AlembicWinFx.rnd(i, 4.0))
		var k := u * u * (3.0 - 2.0 * u)
		for s in 4:
			var q := maxf(0.0, k - 0.02 * s)
			_dot(a.lerp(mid, q).lerp(mid.lerp(b, q), q), 3 - mini(2, s), Pal.BONE if s == 0 and i % 3 == 0
				else (Pal.GRACE if s < 2 else Pal.GRACE_DARK))


func _draw_pull(j: Dictionary, k: float) -> void:
	for i in 40:
		var u := (k - AlembicWinFx.rnd(i, 11.0) * 0.7) / 0.3
		if u <= 0.0 or u >= 1.0:
			continue
		var a := TAU * AlembicWinFx.rnd(i, 12.0)
		_dot(j["at"] + Vector2.from_angle(a) * (1.0 - u * u) * (30.0 + 30.0 * AlembicWinFx.rnd(i, 13.0)),
			2 if u > 0.5 else 1, j["cols"][i % 3])


func _draw_rays(j: Dictionary, u: float) -> void:
	var c: Vector2 = j["at"]
	var n: int = j["n"]
	var cols: Array = j["cols"]
	var grow := 1.0 - pow(1.0 - minf(1.0, u * 6.0), 2.0)
	var turn := floorf(u * 12.0) * 0.045
	for layer in 3:
		for i in n:
			var a := TAU * (float(i) + 0.6 * (AlembicWinFx.rnd(i, 51.0) - 0.5)) / n + turn
			var ln := float(j["r"]) * grow * (1.0 - 0.24 * layer) * (0.55 + 0.45 * AlembicWinFx.rnd(i, 52.0))
			var wide := (0.09 + 0.09 * AlembicWinFx.rnd(i, 53.0)) * (1.0 - u * u) * (1.0 - 0.25 * layer)
			var inner := float(j["r"]) * maxf(0.0, u - 0.3) * 1.3
			if ln - inner < 3.0:
				continue
			var mid := maxf(inner, ln * 0.45)
			var l := c + Vector2.from_angle(a - wide) * mid
			var r := c + Vector2.from_angle(a + wide) * mid
			for tip: float in [ln, inner]:
				_ink.draw_primitive(PackedVector2Array([c + Vector2.from_angle(a) * tip, l, r]),
					PackedColorArray([cols[2 - layer]]), PackedVector2Array())
	if u < 0.10:
		_ink.draw_circle(c, float(j["r"]) * 0.42, Pal.BONE)


func _draw_sparks(j: Dictionary, t: float) -> void:
	for i in int(j["n"]):
		var life := 0.35 + 0.6 * AlembicWinFx.rnd(i, 21.0)
		if t >= life:
			continue
		var a := -PI * 0.5 + (AlembicWinFx.rnd(i, 22.0) - 0.5) * TAU * 0.9
		var v := float(j["v"]) * (0.35 + 0.65 * AlembicWinFx.rnd(i, 23.0))
		var p: Vector2 = j["at"] + Vector2.from_angle(a) * v * t * (1.0 - 0.45 * t) + Vector2(0, 250.0 * t * t)
		var u := t / life
		_dot(p, 3 if u < 0.25 and i % 3 == 0 else (2 if u < 0.6 else 1),
			j["cols"][0] if u < 0.3 else j["cols"][1 + i % 2])


func _draw_trail(j: Dictionary, t: float) -> void:
	for i in 24:
		var u := t / FLY_S - 0.025 * i
		if u <= 0.0 or u >= 1.0:
			continue
		var p := _arc(j["at"] * G, j["to"] * G, u * u * (1.6 - 0.6 * u)) / G
		_dot(p + Vector2(AlembicWinFx.rnd(i, 41.0) - 0.5, AlembicWinFx.rnd(i, 42.0) - 0.5) * (4.0 + 1.4 * i),
			4 if i < 5 else (2 if i < 14 else 1), j["cols"][i % 3])


## Rysy: łamane od środka bańki, dorastają w ułamku sekundy.
func _draw_cracks(j: Dictionary, t: float) -> void:
	var k := clampf(t / 0.12, 0.0, 1.0)
	var col := Pal.BONE if t < 0.18 else (Pal.BONE_SHADE if t < 0.8 else Pal.FLESH_DARK)
	for i in 7:
		var a := TAU * (i + 0.6 * AlembicWinFx.rnd(i, 71.0)) / 7.0
		var p: Vector2 = j["at"]
		for s in 4:
			a += (AlembicWinFx.rnd(i * 5 + s, 72.0) - 0.5) * 1.3
			var q := p + Vector2.from_angle(a) * (3.0 + 3.5 * AlembicWinFx.rnd(i * 5 + s, 73.0)) * k
			_ink.draw_line(p.floor(), q.floor(), col, 1.0)
			p = q


func _draw_shards(j: Dictionary, t: float) -> void:
	for i in SHARDS:
		var a := -PI * 0.5 + (AlembicWinFx.rnd(i, 81.0) - 0.5) * 3.6
		var v := 55.0 + 80.0 * AlembicWinFx.rnd(i, 82.0)
		var p: Vector2 = j["at"] + Vector2.from_angle(a) * (10.0 + v * t) + Vector2(0, 210.0 * t * t)
		if p.y > float(VIEW.y) - 14.0:
			continue
		var r := 2.0 + 3.0 * AlembicWinFx.rnd(i, 83.0)
		var spin := t * 9.0 * (AlembicWinFx.rnd(i, 84.0) - 0.5) + i
		var tri := PackedVector2Array()
		for s in 3:
			tri.append((p + Vector2.from_angle(spin + s * TAU / 3.0) * r * (1.4 if s == 0 else 0.8)).floor())
		_ink.draw_primitive(tri, PackedColorArray([[Pal.BONE_SHADE, Pal.ASH_LIGHT, Pal.FLESH][i % 3]]),
			PackedVector2Array())


## Kłęby: rosną, wznoszą się i kruszeją do kratek.
func _draw_smoke(j: Dictionary, t: float) -> void:
	var n: int = j["n"]
	for pass_i in 2:  # najpierw ciemne brzegi wszystkich kłębów, potem jaśniejsze środki
		for i in n:
			var life := 1.0 + 0.7 * AlembicWinFx.rnd(i, 91.0)
			var u := (t - 0.8 * AlembicWinFx.rnd(i, 92.0) - 0.05) / life
			if u <= 0.0 or u >= 1.0:
				continue
			var x := (AlembicWinFx.rnd(i, 93.0) - 0.5) * float(j["wide"]) * (1.0 + u)
			var up := 78.0 * u * (0.6 + 0.4 * AlembicWinFx.rnd(i, 94.0))
			var p: Vector2 = j["at"] + Vector2(x + 5.0 * sin(u * 5.0 + i), -up)
			var r := (4.0 + 7.0 * AlembicWinFx.rnd(i, 95.0)) * sin(PI * pow(u, 0.6))
			if r < 1.0:
				continue
			if u > 0.72:  # resztki
				for s in 4:
					_dot(p + Vector2.from_angle(s * 1.7 + i) * r * 1.4, 1, Pal.ASH_LIGHT)
			_ink.draw_circle((p + (Vector2.ZERO if pass_i == 0 else Vector2(-1, -1))).floor(),
				r if pass_i == 0 else r * 0.68, [Pal.PANEL, Pal.WALL_SEAM][i % 2] if pass_i == 0 else Pal.ASH_LIGHT)
