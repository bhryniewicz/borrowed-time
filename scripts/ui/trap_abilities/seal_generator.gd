# ŚCIANA PIECZĘCI (Generator pieczęci): po posadzce biegnie czerwona linia od generatora do osłanianych pułapek, wzdłuż
# niej wyrastają stalowe płyty z pieczęciami. Każdy cios (zone_hit) rysuje płytę najbliższą napastnikom i przygasza jej
# pieczęć (cała → porysowana → pęknięta); szyna u podstawy skraca się razem z czasem działania. Na koniec płyty pękają,
# a odłamki lecą w ogłuszane stwory; po fali płyty chowają się w podłogę.
# Taśmy (jedna = jedna płyta) i czasy: data/trap_ability_fx/seal_generator.json.
extends "res://scripts/ui/trap_abilities/_base.gd"

const FOOT := 54.0  # podstawa ściany: tyle pod górą prostokąta pułapki (stwory stoją tuż za górą płyt)
const LINE_H := 4.0
const CHIPS := 8


func play_cast(ctx: RefCounted) -> void:
	var me: Dictionary = ctx.trap_at()
	burst(ctx, me["muzzle"], 0.8)
	var from := Vector2((me["center"] as Vector2).x, (me["rect"] as Rect2).position.y + FOOT)
	for m: Dictionary in ctx.traps:
		var to := Vector2((m["center"] as Vector2).x, (m["rect"] as Rect2).position.y + FOOT)
		if int(m["id"]) != ctx.machine:
			ctx.paint(ctx.param("line_s", 0.4), _line.bind(ctx, from, to), "under")
	ctx.impact()


func on_event(ctx: RefCounted, name: StringName, p: Dictionary) -> void:
	if name != &"creature_status":
		return
	var v: Dictionary = ctx.victim_at(int(p["victim"]))
	if not v.is_empty():
		ctx.paint(ctx.param("chips_s", 0.35), _chips.bind(ctx, v["chest"]), "over", ctx.param("fly_s", 0.28))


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
		var at_px: Vector2 = ctx.snapped2(at + d)
		ctx.dot(ci, Rect2(at_px - Vector2(2, 2), Vector2(px + 4, px + 4)), Pal.VOID)
		ctx.dot(ci, Rect2(at_px, Vector2(px, px)), Pal.STEEL if i % 3 != 0 else Pal.ALARM)


class Wall:
	extends "res://scripts/ui/trap_abilities/_zone.gd"

	const SHATTER: Array[String] = ["broken", "expired", "zone_gone"]
	const STAGES := 3  # cała, porysowana, pęknięta
	const SPREAD := 90.0  # px: o tyle dalej może stać cała płyta, zanim ucierpi drugi raz ta sama
	const HOT_S := 0.15
	const SPARK_Y := 62.0  # środek pieczęci nad podstawą
	const METER_UP := 58.0  # pasek życia nad dymkiem z nazwą
	const RAIL_Y := 12.0
	const RAIL_H := 4.0

	var _plates: Array[Dictionary] = []  # {at (podstawa), far (px od generatora), cuts (stopień), hot (czas rysy)}
	var _tex := {}  # nazwa taśmy → Texture2D
	var _done := 0  # rozdane stopnie zniszczenia

	func _init() -> void:
		super()
		out_s = 0.6

	func on_start() -> void:
		var step: float = ctx.param("plate_step", 40.0)
		var me: Dictionary = ctx.trap_at()
		for r in rows():
			var n := int(r.size.x / step)
			for i in n:
				var x := r.get_center().x + (i - (n - 1) * 0.5) * step
				_plates.append({"at": ctx.snapped2(Vector2(x, r.position.y + FOOT)), "cuts": 0, "hot": -INF,
					"far": absf(x - (me["center"] as Vector2).x) if not me.is_empty() else 0.0})
		_wear()

	func on_hit(_p: Dictionary) -> void:
		_wear()

	func on_end(reason: String) -> void:
		if not SHATTER.has(reason):
			return
		var c: Dictionary = ctx.cfg["tapes"]["shatter"]
		var tex := _texture("shatter")
		var length := float(c["frames"]) / float(c["fps"])
		var still_u := (float(c["still"]) + 0.5) / float(c["frames"])
		for pl in _plates:
			for part: String in ["under", "over"]:  # gruz przy podłodze zostaje za pułapkami, odłamki lecą nad nimi
				ctx.paint(length, _shatter.bind(tex, c, pl["at"], part == "over"), part, _late(pl), still_u)
		ctx.shake(2, 6)

	static func _shatter(ci: Control, u: float, tex: Texture2D, c: Dictionary, at: Vector2, upper: bool) -> void:
		var f := mini(int(u * int(c["frames"])), int(c["frames"]) - 1)
		var w := float(c["frame_w"])
		var a := Vector2(float(c["anchor"][0]), float(c["anchor"][1]))
		var cut := a.y - FOOT  # wysokość góry pułapek
		var src := Rect2(f * w, 0.0, w, cut) if upper else Rect2(f * w, cut, w, tex.get_height() - cut)
		ci.draw_texture_rect_region(tex, Rect2(at - a + Vector2(0, src.position.y), src.size), src)

	func meter_at() -> Vector2:
		return super() - Vector2(0, METER_UP)

	func paint() -> void:
		var shatters := SHATTER.has(ending)
		if shatters and ctx.still:
			return
		for pl in _plates:
			if shatters and end_t >= _late(pl):
				continue
			_plate(pl)
		if ending == "" and duration_s > 0.0:
			_rail()

	## Stopnie zniszczenia nadążają za życiem bariery: przy zerze wszystkie płyty są pęknięte.
	func _wear() -> void:
		if _plates.is_empty():
			return
		var want := ceili((1.0 - hp_part()) * _plates.size() * (STAGES - 1))
		while _done < want:
			_done += 1
			var pl := _next_plate()
			pl["cuts"] = mini(int(pl["cuts"]) + 1, STAGES - 1)
			pl["hot"] = t

	## Najbliżej któregoś ze stworów; już porysowana ustępuje sąsiadkom.
	func _next_plate() -> Dictionary:
		var foes: Array[Dictionary] = ctx.everyone()
		var best := _plates[0]
		var low := INF
		for pl in _plates:
			if int(pl["cuts"]) >= STAGES - 1:
				continue
			var d := 0.0 if foes.is_empty() else INF
			for v in foes:
				d = minf(d, absf((v["feet"] as Vector2).x - (pl["at"] as Vector2).x))
			d += int(pl["cuts"]) * SPREAD
			if d < low:
				low = d
				best = pl
		return best

	func _late(pl: Dictionary) -> float:
		return 0.0 if ctx.still else float(pl["far"]) * float(ctx.param("break_s_px", 0.0006))

	func _plate(pl: Dictionary) -> void:
		var c: Dictionary = ctx.cfg["tapes"]["rise"]
		var frames := int(c["frames"])
		var stage := int(pl["cuts"])
		if ctx.still:
			_frame_at("wall", stage * _per_stage(), pl["at"])
			return
		var f := floori((t - float(pl["far"]) * float(ctx.param("rise_s_px", 0.0012))) * float(c["fps"]))
		if ending != "" and not SHATTER.has(ending):  # po fali: z powrotem w podłogę
			f = mini(f, frames - 1 - floori(k_out() * frames))
		if f < 0:
			return
		if f < frames:
			_frame_at("rise", f, pl["at"])
			return
		var beat := floori(t * float(ctx.cfg["tapes"]["wall"]["fps"]))
		_frame_at("wall", stage * _per_stage() + beat % _per_stage(), pl["at"])
		if t - float(pl["hot"]) < HOT_S:
			_spark(pl["at"])

	func _per_stage() -> int:
		return int(ctx.param("stage_frames", 4))

	## Trzymane w polu: tekstura zwolniona po _draw() rysuje się na biało.
	func _texture(tape: String) -> Texture2D:
		if not _tex.has(tape):
			_tex[tape] = load(str(ctx.cfg["tapes"][tape]["texture"]))
		return _tex[tape]

	## Jedna klatka taśmy kotwicą w `at`.
	func _frame_at(tape: String, f: int, at: Vector2) -> void:
		var c: Dictionary = ctx.cfg["tapes"][tape]
		var tex := _texture(tape)
		var s := Vector2(float(c["frame_w"]), tex.get_height())
		draw_texture_rect_region(tex, Rect2(at - Vector2(float(c["anchor"][0]), float(c["anchor"][1])), s),
			Rect2(Vector2(f * s.x, 0), s))

	## Cios: jasne cięcie w poprzek pieczęci.
	func _spark(foot: Vector2) -> void:
		var at := foot - Vector2(12, SPARK_Y)
		ctx.wedge(self, at + Vector2(14, 14), at, 6.0, Pal.BONE)
		ctx.wedge(self, at + Vector2(13, 13), at + Vector2(30, 28), 6.0, Pal.BONE)
		for d: Vector2 in [Vector2(-8, 4), Vector2(26, 6), Vector2(-4, 22), Vector2(30, 32)]:
			ctx.dot(self, Rect2(at + d, Vector2(4, 4)), Pal.ALARM)

	## Czas działania: czerwona szyna u podstawy zbiega się do środka ściany.
	func _rail() -> void:
		var k := clampf(left_s / duration_s, 0.0, 1.0)
		for r in rows():
			var y := r.position.y + FOOT + RAIL_Y
			var c := r.get_center().x
			var half := r.size.x * 0.5
			draw_rect(Rect2(c - half - 2.0, y - 2.0, half * 2.0 + 4.0, RAIL_H + 4.0), Pal.VOID)
			draw_rect(Rect2(c - half, y, half * 2.0, RAIL_H), Pal.SCAB_DARK)
			var w := snappedf(half * k, 2.0)
			draw_rect(Rect2(c - w, y, w * 2.0, RAIL_H), Pal.ALARM)
