# ROZDARCIE (Separator dusz): pułapka zarzuca nić na stwora z największym życiem i wyrywa z niego zieloną zjawę. Zjawa
# wisi chwilę obok na cienkiej nici, nić pęka, zjawa wpada w drugiego stwora i rozpryskuje się dymem. Samotny stwór:
# zjawa rozwiewa się obok niego. Kroki idą po czasie (nie po sygnałach taśm), więc uderzenie pada zawsze.
# Taśmy i czasy: data/trap_ability_fx/soul_separator.json.
extends "res://scripts/ui/trap_abilities/_base.gd"

const DOT := 4.0  # klocek nici; obrys o 2 px szerszy z każdej strony
const THREAD_OUT := 0.3  # część czasu nici: dosięga celu
const THREAD_BACK := 0.6  # od tej części się zwija


func play_cast(ctx: RefCounted) -> void:
	var ids: Array = ctx.payload.get("targets", [])
	var torn := _geom(ctx, ids, 0)
	var other := _geom(ctx, ids, 1)
	if torn.is_empty():
		ctx.impact()
		return
	var from: Vector2 = torn["chest"]
	var toward: float = other["chest"].x if not other.is_empty() else (ctx.field() as Rect2).get_center().x
	var left := toward < from.x
	var hand: Array = ctx.cfg["params"]["handoff"]
	var ghost := from + Vector2(-float(hand[0]) if left else float(hand[0]), float(hand[1]))
	var speed: float = ctx.param("rip_speed", 1.0)
	_thread(ctx, ctx.trap_at()["muzzle"], from)
	# hold: zjawa nie znika, zanim ruszy taśma lotu
	var body: Control = ctx.tape("rip", from,
		{"flip": left, "speed": speed, "delay": ctx.param("rip_delay_s"), "hold": not ctx.still})
	if ctx.still:
		_still(ctx, ghost, other, left)
		return
	var rip: Dictionary = ctx.cfg["tapes"]["rip"]
	await ctx.wait(ctx.param("rip_delay_s") + float(rip["hit_frame"]) / float(rip["fps"]) / speed)
	ctx.shake(int(ctx.param("shake_px")), int(ctx.param("shake_frames")))
	await ctx.wait(float(int(rip["frames"]) - int(rip["hit_frame"])) / float(rip["fps"]) / speed)
	if other.is_empty():
		body.queue_free()
		burst(ctx, ghost, ctx.param("fade_scale"))
		ctx.impact()
		return
	var now: Dictionary = ctx.victim_at(int(other["id"]))
	var to: Vector2 = other["chest"] if now.is_empty() else now["chest"]
	var fly_s := clampf(ghost.distance_to(to) / ctx.param("fly_px_s"), ctx.param("fly_min_s"), ctx.param("fly_max_s"))
	# dalszy cel: łukiem nad głowami stojących po drodze, żeby nie wyglądali na trafionych
	var arc: float = ctx.param("over_heads_px") if from.distance_to(to) > ctx.param("next_px") else 0.0
	ctx.fly("soul", ghost, to, fly_s, arc, {"flip": left}).hit.connect(body.queue_free)
	ctx.tape("splash", to, {"flip": left, "delay": fly_s})
	var splash: Dictionary = ctx.cfg["tapes"]["splash"]
	await ctx.wait(fly_s + float(splash["hit_frame"]) / float(splash["fps"]))
	ctx.shake(int(ctx.param("shake_px")), int(ctx.param("shake_frames")))
	ctx.impact()


## „Ogranicz ruch”: jeden obraz – zjawa przy pierwszym, dym na drugim, między nimi nić.
func _still(ctx: RefCounted, ghost: Vector2, other: Dictionary, left: bool) -> void:
	if not other.is_empty():
		_thread(ctx, ghost, other["chest"])
		ctx.tape("splash", other["chest"], {"flip": left})
	ctx.impact()


func _geom(ctx: RefCounted, ids: Array, i: int) -> Dictionary:
	return ctx.victim_at(int(ids[i])) if i < ids.size() else {}


## Nić z klocków: szybko dosięga celu, potem zwija się do niego.
func _thread(ctx: RefCounted, from: Vector2, to: Vector2) -> void:
	var sag: float = ctx.param("thread_sag")
	var n := maxi(1, int(from.distance_to(to) / DOT))
	ctx.paint(ctx.param("thread_s"), func(ci: Control, u: float) -> void:
		var a := int(n * clampf((u - THREAD_BACK) / (1.0 - THREAD_BACK), 0.0, 1.0))
		var b := int(n * clampf(u / THREAD_OUT, 0.0, 1.0))
		for pass_i in 2:
			var px := DOT + 4.0 if pass_i == 0 else DOT
			for i in range(a, b + 1):
				var k := float(i) / n
				var at: Vector2 = ctx.snapped2(from.lerp(to, k) + Vector2(sag * sin(k * TAU), 0))
				var tint := Pal.VOID if pass_i == 0 else (Pal.BONE if i > b - 3 else Pal.GRACE)
				ci.draw_rect(Rect2(at - Vector2(px, px) * 0.5, Vector2(px, px)), tint))
