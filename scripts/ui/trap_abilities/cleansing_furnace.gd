# WYPALONY KRĄG (Piec oczyszczenia): z pieca biegnie lont do objętej pułapki, a od niej do każdego stworu, który przy
# niej stoi – pod nim wypala się płonący krąg pieczęci (stwory stoją na pierścieniach, nie dosłownie przy pułapce, więc
# krąg leży tam, gdzie naprawdę pali). Obwód znaku pod pułapką to zegar: żarzy się tyle, ile zostało czasu.
# Stwór, który przyjdzie później, dostaje krąg przy pierwszym oparzeniu; krąg, w którym stwór przestał się palić (należy
# już do innej pułapki), gaśnie. Koniec: kręgi gasną od środka, podpaleni niosą ogień u stóp dokładnie tyle, co `burn`.
# Taśmy i czasy: data/trap_ability_fx/cleansing_furnace.json.
extends "res://scripts/ui/trap_abilities/_base.gd"

const SEAR := 9  # iskry oparzenia

var _zone: Circle
var _burns := {}  # id stwora → ogień u stóp


func play_cast(ctx: RefCounted) -> void:
	var me: Dictionary = ctx.trap_at()
	burst(ctx, me["muzzle"], ctx.param("burst_scale", 1.0))
	for t: Dictionary in ctx.traps:
		if int(t["id"]) != ctx.machine:
			_fuse(ctx, me["feet"], t["feet"])
	await ctx.wait(_strike_s(ctx))
	ctx.impact()
	ctx.shake(int(ctx.param("shake_px")), int(ctx.param("shake_frames")))


func zone_view(_ctx: RefCounted, _z: Dictionary) -> Control:
	_zone = Circle.new()
	return _zone


func on_event(ctx: RefCounted, name: StringName, p: Dictionary) -> void:
	var g: Dictionary = ctx.victim_at(int(p.get("victim", -1)))
	if name == &"trap_hit" and str(p["effect"]) == "ability:" + str(ctx.payload.get("ability", "burning_circle")):
		if is_instance_valid(_zone):
			_zone.burned(int(p["ring"]), g)
		if not g.is_empty():
			_sear(ctx, g)
	elif name == &"creature_status" and str(p["status"]) == "burn" and not g.is_empty():
		var id := int(p["victim"])
		if is_instance_valid(_burns.get(id, null)):
			return  # ponowne podpalenie tylko odnawia czas
		var fire: Control = ctx.tape("burn", g["feet"], {"loop": true, "scale": _scale(ctx, g)})
		var up := Vector2(0, -ctx.param("boss_burn_up")) if bool(g["boss"]) else Vector2.ZERO  # nogi bossa kryją pułapki
		ctx.follow_victim(fire, id, {"at": "feet", "offset": up, "status": "burn"})
		_burns[id] = fire


## Lont po posadzce z pieca do objętej pułapki: żar biegnie, za nim zostaje gasnący ślad.
func _fuse(ctx: RefCounted, from: Vector2, to: Vector2) -> void:
	var s := _strike_s(ctx)
	ctx.paint(s * 2.0, func(ci: Control, u: float) -> void:
		Circle.trail(ci, from, to, u * 2.0, 0.0, 0 if ctx.still else int(u * 8.0)), "under", 0.0, 0.45)


## Oparzenie: iskry unoszą się po ciele stwora.
func _sear(ctx: RefCounted, g: Dictionary) -> void:
	var r: Rect2 = g["rect"]
	ctx.paint(ctx.param("sear_s", 0.4), func(ci: Control, u: float) -> void:
		for i in SEAR:
			var side := (float(i * 5 % SEAR) / (SEAR - 1) - 0.5) * r.size.x * 0.6
			var up := r.size.y * (0.1 + 0.55 * u * (0.5 + 0.5 * float(i * 7 % SEAR) / SEAR))
			var px := 4.0 if u < 0.6 else 2.0
			var at: Vector2 = ctx.snapped2(Vector2(r.get_center().x + side, r.end.y - up))
			ci.draw_rect(Rect2(at - Vector2(2, 2), Vector2(px + 4, px + 4)), Pal.VOID)
			ci.draw_rect(Rect2(at, Vector2(px, px)), Pal.BONE if i % 3 == 0 and u < 0.5 else Pal.ALARM))


static func _strike_s(ctx: RefCounted) -> float:
	var c: Dictionary = ctx.cfg["tapes"]["cast"]
	return float(c["hit_frame"]) / float(c["fps"])


static func _scale(ctx: RefCounted, g: Dictionary) -> float:
	return ctx.param("boss_scale", 1.0) if bool(g.get("boss", false)) else 1.0


## Strefa: znak-zegar pod objętą pułapką, ślady żaru i kręgi pod palonymi stworami.
class Circle:
	extends "res://scripts/ui/trap_abilities/_zone.gd"

	const SEGMENTS := 40
	const STEP := 10.0
	const SKIP := 3  # ślad do kręgu wychodzi spod pułapki
	const RING_EDGE := Vector2(104, 40)  # obwód kręgu na taśmie

	var _spots := {}  # nr pierścienia → {at, node, hit_t, born, boss}

	func _init() -> void:
		super()
		in_s = 0.29
		out_s = 0.6

	func on_start() -> void:
		in_s = _strike()
		for g: Dictionary in ctx.targets if t <= 0.0 and float(z.get("left_s", duration_s)) >= duration_s else []:
			_light(_ring_of(g), g)

	## Stwór na tym pierścieniu właśnie oberwał od kręgu.
	func burned(ring: int, g: Dictionary) -> void:
		if ending != "" or ring < 0:
			return
		if _spots.has(ring) and not g.is_empty() and bool(g["boss"]) != bool(_spots[ring]["boss"]):
			_put_out(ring, ctx.param("cut_speed", 1.0))  # boss stoi gdzie indziej niż zwykły stwór z tego pierścienia
		if _spots.has(ring):
			_spots[ring]["hit_t"] = t
		elif not g.is_empty():
			_light(ring, g)

	func sync(j: Dictionary) -> void:
		super(j)
		if ending != "":
			return
		var dead: bool = not traps.is_empty() and _is_broken(int(traps[0]["id"]))
		var rings: Array = (ctx.snap.get("chute", {}) as Dictionary).get("rings", [])
		for ring: int in _spots.keys():
			var here: bool = ring < rings.size() and rings[ring] != null
			if not here:
				_spots[ring]["hit_t"] = t  # puste miejsce: krąg czeka na następnego
			if dead or t - float(_spots[ring]["hit_t"]) > ctx.param("forget_s", 1.6):
				_put_out(ring, 1.0)

	func on_end(reason: String) -> void:
		for ring: int in _spots.keys():
			_put_out(ring, 1.0 if reason == "expired" else ctx.param("cut_speed", 1.0))

	func paint() -> void:
		if traps.is_empty():
			return
		var foot: Vector2 = traps[0]["feet"]
		var beat := 0 if ctx.still else int(t * 8.0)
		for ring: int in _spots:
			var s: Dictionary = _spots[ring]
			var u := 1.0 if ctx.still else (t - float(s["born"])) / maxf(in_s, 0.01)
			trail(self, foot, s["at"], u, k_out(), beat, RING_EDGE)
		_clock(foot + Vector2(0, ctx.param("clock_down")), beat)

	## Znak pod pułapką: żar obwodu cofa się z obu stron ku przodowi, gdy czas mija.
	func _clock(c: Vector2, beat: int) -> void:
		var r := Vector2(ctx.param("clock_rx"), ctx.param("clock_ry"))
		var part := 0.0 if ending != "" else clampf(left_s / maxf(duration_s, 0.01), 0.0, 1.0)
		if k_out() >= 0.75:
			return
		for i in SEGMENTS:
			var far := absf(float(i) / SEGMENTS - 0.5) * 2.0  # 0 = przód, 1 = tył
			if far > k_in():
				continue
			var a := PI * 0.5 + TAU * (float(i) / SEGMENTS - 0.5)
			var at: Vector2 = ctx.snapped2(c + Vector2.from_angle(a) * r)
			var lit := far <= part and part > 0.0
			var tall := 4.0 if lit and (i * 7 + beat) % 5 == 0 else 0.0  # tu i ówdzie języczek ognia
			draw_rect(Rect2(at - Vector2(6, 4 + tall), Vector2(12, 8 + tall)), Pal.VOID)
			draw_rect(Rect2(at - Vector2(4, 2), Vector2(8, 4)), Pal.ALARM if lit else Pal.SCAB_DARK)
			if tall > 0.0:
				draw_rect(Rect2(at - Vector2(2, 2 + tall), Vector2(4, tall)), Pal.BLOOD)

	func _light(ring: int, g: Dictionary) -> void:
		if ring < 0 or _spots.has(ring):
			return
		var boss := bool(g.get("boss", false))
		var at: Vector2 = g["feet"] if boss else ctx.ring_feet(ring)
		var s := {"at": at, "hit_t": t, "born": t, "boss": boss, "node": null}
		_spots[ring] = s
		if ctx.still:
			s["node"] = ctx.tape("ring", at)
			return
		var cast: Control = ctx.tape("cast", at)
		s["node"] = cast
		cast.finished.connect(func() -> void:
			if ending == "" and is_same(_spots.get(ring, null), s):
				s["node"] = ctx.tape("ring", at))

	func _put_out(ring: int, speed: float) -> void:
		var s: Dictionary = _spots[ring]
		if ending == "":
			_spots.erase(ring)
		if is_instance_valid(s["node"]):
			(s["node"] as Node).queue_free()
		ctx.tape("end", s["at"], {"speed": speed})

	func _ring_of(g: Dictionary) -> int:
		var rings: Array = (ctx.snap.get("chute", {}) as Dictionary).get("rings", [])
		for i in rings.size():
			if rings[i] != null and int(rings[i]["id"]) == int(g["id"]):
				return i
		return -1

	func _is_broken(id: int) -> bool:
		var m: Dictionary = ctx.machine_json(id)
		return m.is_empty() or bool(m.get("broken", false))

	func _strike() -> float:
		var c: Dictionary = ctx.cfg["tapes"]["cast"]
		return float(c["hit_frame"]) / float(c["fps"])

	## Pęknięcie z żarem od `from` do `to` (do brzegu kręgu `edge`); u – ile już dobiegło, fade – ile zgasło.
	static func trail(ci: Control, from: Vector2, to: Vector2, u: float, fade: float, beat: int,
			edge := Vector2.ZERO) -> void:
		var d := to - from
		if edge != Vector2.ZERO:
			var reach := (d / edge).length()
			d *= maxf(0.0, 1.0 - 1.0 / maxf(reach, 1.0))
		var n := int(d.length() / STEP)
		var side := d.orthogonal().normalized()
		for i in n:
			var k := float(i) / maxi(n, 1)
			if k > u or k < fade or edge != Vector2.ZERO and i < SKIP:
				continue
			var at := (from + d * k + side * (float(i * 7 % 5) - 2.0) * 2.0).snapped(Vector2.ONE * 2.0)
			ci.draw_rect(Rect2(at - Vector2(6, 4), Vector2(12, 8)), Pal.VOID)
			var head := u < 1.0 and u - k < 0.15
			var hot := head or (i + beat) % 4 == 0
			ci.draw_rect(Rect2(at - Vector2(4, 2), Vector2(8, 4)), Pal.BONE if head else (Pal.ALARM if hot else Pal.SCAB))
