# ŚCIANA PIECZĘCI (Generator pieczęci) – wzór dla pozostałych: po posadzce biegnie czerwona linia od generatora do
# osłanianych pułapek, wzdłuż niej wyrastają stalowe płyty z pieczęciami. Cios (zone_hit) zostawia rysę i przygasza
# pieczęcie, na koniec płyty pękają na odłamki, które lecą w stwory (wtedy są ogłuszane); po fali płyty się chowają.
# Rysowane kodem; czasy: data/trap_ability_fx/seal_generator.json.
extends "res://scripts/ui/trap_abilities/_base.gd"

const LINE_H := 4.0
const LINE_Y := 34.0  # linia posadzki pod ścianą: tyle pod górą prostokąta pułapki
const CHIPS := 8


func play_cast(ctx: RefCounted) -> void:
	var me: Dictionary = ctx.trap_at()
	burst(ctx, me["muzzle"], 0.8)
	var from := Vector2((me["center"] as Vector2).x, (me["rect"] as Rect2).position.y + LINE_Y)
	for m: Dictionary in ctx.traps:
		var to := Vector2((m["center"] as Vector2).x, (m["rect"] as Rect2).position.y + LINE_Y)
		if int(m["id"]) != ctx.machine:
			ctx.paint(ctx.param("line_s", 0.4), _line.bind(ctx, from, to), "under")
	ctx.impact()


func on_event(ctx: RefCounted, name: StringName, p: Dictionary) -> void:
	if name != &"creature_status":
		return
	var v: Dictionary = ctx.victim_at(int(p["victim"]))
	if not v.is_empty():
		ctx.paint(ctx.param("chips_s", 0.35), _chips.bind(ctx, v["chest"]), "over", ctx.param("fly_s", 0.25))


func zone_view(_ctx: RefCounted, _z: Dictionary) -> Control:
	return Wall.new()


static func _line(ci: Control, u: float, ctx: RefCounted, from: Vector2, to: Vector2) -> void:
	var head := from.lerp(to, minf(1.0, u * 2.0))
	var tail := from.lerp(to, maxf(0.0, u * 2.0 - 1.0))
	var r := Rect2(ctx.snapped2(tail), Vector2.ZERO).expand(ctx.snapped2(head)).grow_side(SIDE_BOTTOM, LINE_H)
	ci.draw_rect(r, Pal.BLOOD)
	ci.draw_rect(Rect2(ctx.snapped2(head) - Vector2(4, 2), Vector2(8, 8)), Pal.ALARM)


## Odłamki rozbijają się na stworze.
static func _chips(ci: Control, u: float, ctx: RefCounted, at: Vector2) -> void:
	for i in CHIPS:
		var d := Vector2.from_angle(TAU * i / CHIPS + 0.4) * 34.0 * sqrt(u) + Vector2(0, 18.0 * u * u)
		var px := 6.0 if u < 0.5 else 4.0
		ci.draw_rect(Rect2(ctx.snapped2(at + d), Vector2(px, px)), Pal.STEEL if i % 3 != 0 else Pal.ALARM)


class Wall:
	extends "res://scripts/ui/trap_abilities/_zone.gd"

	const PLATE := Vector2(38, 72)
	const STEP := 40.0
	const FOOT := 40.0  # podstawa ściany: tyle pod górą prostokąta pułapki
	const RISE_S := 0.2
	const STAGGER := 0.0012  # s na px odległości od generatora
	const HOT_S := 0.12
	const SEAL := 14.0
	const SHARDS := 3
	const CUT_EVERY := 3  # ciosy przychodzą po punkcie życia – rysa co kilka
	const SHATTER: Array[String] = ["broken", "expired", "zone_gone"]

	var _plates: Array[Dictionary] = []  # {at (środek podstawy), wait, cuts (rysy), hot (czas ostatniej)}

	func _init() -> void:
		super()
		out_s = 0.45

	func on_start() -> void:
		var me: Dictionary = ctx.trap_at()
		for r in rows():
			var n := int(r.size.x / STEP)
			for i in n:
				var x := r.get_center().x + (i - (n - 1) * 0.5) * STEP
				_plates.append({"at": ctx.snapped2(Vector2(x, r.position.y + FOOT)), "cuts": 0, "hot": -INF,
					"wait": absf(x - (me["center"] as Vector2).x) * STAGGER if not me.is_empty() else 0.0})

	func on_hit(_p: Dictionary) -> void:
		if _plates.is_empty() or hits % CUT_EVERY != 1:
			return
		var pl := _plates[hits * 5 % _plates.size()]
		pl["cuts"] = int(pl["cuts"]) + 1
		pl["hot"] = t

	func meter_at() -> Vector2:
		return super() - Vector2(0, 26)

	func paint() -> void:
		if SHATTER.has(ending) and not ctx.still:
			for i in _plates.size():
				_shards(_plates[i]["at"], i)
			return
		for pl in _plates:
			var k := 1.0 if ctx.still else clampf((t - float(pl["wait"])) / RISE_S, 0.0, 1.0)
			_plate(pl, floorf(k * (1.0 - k_out()) * 6.0) / 6.0)

	func _plate(pl: Dictionary, k: float) -> void:
		if k <= 0.0:
			return
		var foot: Vector2 = pl["at"]
		var top := foot - Vector2(PLATE.x * 0.5, snappedf(PLATE.y * k, 2.0))
		var hot: bool = t - float(pl["hot"]) < HOT_S and not ctx.still
		_cut(foot.y, Rect2(top, PLATE), Pal.VOID)
		_cut(foot.y, Rect2(top + Vector2(2, 2), PLATE - Vector2(4, 4)), Pal.BONE if hot else Pal.STEEL_DARK)
		_cut(foot.y, Rect2(top + Vector2(2, 2), Vector2(PLATE.x - 4, 4)), Pal.STEEL)
		_cut(foot.y, Rect2(top + Vector2(2, 2), Vector2(4, PLATE.y - 4)), Pal.STEEL)
		_cut(foot.y, Rect2(top + Vector2(PLATE.x - 6, 6), Vector2(4, PLATE.y - 8)), Pal.ASH_LIGHT)
		for y: float in [10.0, PLATE.y - 14.0]:  # nity
			for x: float in [8.0, PLATE.x - 12.0]:
				_cut(foot.y, Rect2(top + Vector2(x, y), Vector2(4, 4)), Pal.VOID_2)
		_seal(foot.y, top + Vector2(PLATE.x * 0.5, 34))
		for i in mini(int(pl["cuts"]), 3):  # rysy po ciosach
			var a := top + Vector2(8.0 + i * 8.0, 14.0 + i * 12.0)
			for s in 5:
				_cut(foot.y, Rect2(a + Vector2(s * 4.0, s * 4.0 - (2.0 if s % 2 == 0 else 0.0)), Vector2(4, 2)), Pal.VOID)
		draw_rect(Rect2(foot + Vector2(-PLATE.x * 0.5, 0), Vector2(PLATE.x, 4)), Pal.INK)

	## Pieczęć: pierścień i krzyż; blednie razem z życiem ściany.
	func _seal(foot_y: float, c: Vector2) -> void:
		var part := hp_part()
		var col := Pal.ALARM if part > 0.6 else (Pal.BLOOD if part > 0.3 else Pal.SCAB)
		for i in 16:
			var at: Vector2 = ctx.snapped2(c + Vector2.from_angle(TAU * i / 16.0) * SEAL)
			_cut(foot_y, Rect2(at - Vector2(2, 2), Vector2(4, 4)), Pal.SCAB_DARK if i % 2 == 0 else col)
		_cut(foot_y, Rect2(c + Vector2(-2, -8), Vector2(4, 16)), col)
		_cut(foot_y, Rect2(c + Vector2(-8, -2), Vector2(16, 4)), col)

	## Prostokąt przycięty do podłogi (płyta wysuwa się z niej).
	func _cut(foot_y: float, r: Rect2, col: Color) -> void:
		r.size.y = minf(r.size.y, foot_y - r.position.y)
		if r.size.y > 0.0:
			draw_rect(r, col)

	## Płyta rozpada się na odłamki, które lecą w górę planszy – tam stoją stwory.
	func _shards(foot: Vector2, i: int) -> void:
		var u := k_out()
		for s in SHARDS:
			for side: float in [-1.0, 1.0]:
				var from := foot + Vector2(side * 9.0, -12.0 - s * 18.0 - (i * 13 + s * 7) % 5 * 4.0)
				var spread := side * (10.0 + (i * 7 + s * 5) % 5 * 5.0)
				var at: Vector2 = ctx.snapped2(from + Vector2(spread * u, -70.0 * u + 40.0 * u * u))
				var px := snappedf(lerpf(16.0, 4.0, u), 2.0)
				draw_rect(Rect2(at - Vector2(px, px) * 0.5, Vector2(px, px)), Pal.VOID)
				draw_rect(Rect2(at - Vector2(px, px) * 0.5 + Vector2(2, 2), Vector2(px - 4, px - 4)),
					Pal.ALARM if s == 1 else Pal.STEEL)
