# PIECZĘĆ PROGU (Archiwum grzechów): z szuflad wylatują karty i wieszają się na szynie nad pierścieniami – po jednej na
# każdy stempel, jaki pieczęć ma w zapasie; lak uderza w każdą i zapala pieczęć. Szyna skraca się z czasem działania.
# Nowy stwór dostaje przy lądowaniu uderzenie stempla: czerwony znak zostaje na nim tak długo, jak spowolnienie, a w tej
# samej chwili pęka pieczęć nad jego pierścieniem (albo najbliższa jeszcze cała). Koniec czasu – reszta kart się zwija,
# zepsuta pułapka – pękają wszystkie. Stwór zabity stemplem nie pojawia się na sali: zostaje samo uderzenie.
# Taśmy i czasy: data/trap_ability_fx/sin_archive.json.
extends "res://scripts/ui/trap_abilities/_base.gd"

const FOLD: Array[String] = ["expired", "wave_end", "zone_gone"]
const WAIT_FRAMES := 3  # tyle klatek stwór może się pokazywać na sali, zanim uznamy, że go nie ma

var _seats: Array[Dictionary] = []  # {at, nodes (taśmy tego miejsca), used}
var _new: Array[Dictionary] = []  # ostemplowani, których jeszcze nie widać: {victim, ring, seat, age}


func play_cast(ctx: RefCounted) -> void:
	ctx.tape("cast", ctx.trap_at()["center"])
	_hang(ctx, _time_to(ctx, "cast"))
	ctx.impact()


func play_end(ctx: RefCounted, reason: String) -> void:
	for i in _seats.size():
		var s := _seats[i]
		if bool(s["used"]):
			continue
		s["used"] = true
		_drop_card(ctx, s, FOLD.has(reason), mini(i, _seats.size() - 1 - i) * ctx.param("end_step_s"))


func on_event(ctx: RefCounted, name: StringName, p: Dictionary) -> void:
	if name == &"creature_status" and str(p["status"]) == "slow":
		var seat := _seat_for((ctx.ring_feet(int(p["ring"])) as Vector2).x)
		if not seat.is_empty():  # od razu: po ostatnim stemplu play_end przychodzi w tej samej chwili
			seat["used"] = true
		_new.append({"victim": int(p["victim"]), "ring": int(p["ring"]), "seat": seat, "age": 0})


func sync(ctx: RefCounted, _m: Dictionary) -> void:
	_show_new(ctx)


func zone_view(ctx: RefCounted, _z: Dictionary) -> Control:
	if _seats.all(func(s: Dictionary) -> bool: return bool(s["used"])):  # wczytany zapis: odpalenia nie było widać
		_hang(ctx, 0.0)
	var r := Rail.new()
	r.from = _seats[0]["at"]
	r.to = _seats[-1]["at"]
	return r


# --- rząd pieczęci ---------------------------------------------------------------------------------------------

## Karta leci z szuflady na swoje miejsce, dostaje lak i wisi zapalona.
func _hang(ctx: RefCounted, wait_s: float) -> void:
	for s in _seats:
		_take(s)
	_seats.clear()
	_new.clear()
	var info: Dictionary = DB.trap_ability(StringName(ctx.trap)).get("params", {})
	var n := maxi(1, int((ctx.payload.get("extra", {}) as Dictionary).get("marks", info.get("max_marks", 1))))
	var me: Dictionary = ctx.trap_at()
	var first: Vector2 = ctx.ring_feet(0) - Vector2(0, ctx.param("seat_up"))
	for i in n:
		var s := {"at": first + Vector2(i * ctx.param("seat_step"), 0), "nodes": [], "used": false}
		_seats.append(s)
		if ctx.still:
			s["nodes"] = [ctx.tape("seal", s["at"], {"layer": "mid"})]
			continue
		var card: Control = ctx.fly("card", me["center"], s["at"], ctx.param("fly_s"), ctx.param("seat_arc"),
			{"delay": wait_s + i * ctx.param("seat_step_s")})
		s["nodes"] = [card]
		card.connect(&"arrived", _seal.bind(ctx, s))


func _seal(ctx: RefCounted, s: Dictionary) -> void:
	if bool(s["used"]):
		return
	var c: Dictionary = ctx.cfg["tapes"]["on"]
	s["nodes"] = [ctx.tape("on", s["at"], {"layer": "mid"}),
		ctx.tape("seal", s["at"], {"layer": "mid", "delay": float(c["frames"]) / float(c["fps"])})]


static func _take(s: Dictionary) -> void:
	for n: Variant in s["nodes"]:
		if is_instance_valid(n):
			(n as Node).queue_free()
	s["nodes"] = []


## Po `wait_s` pieczęć znika z rzędu: zwinięta (czas minął) albo pęknięta (zużyta, pułapka padła).
func _drop_card(ctx: RefCounted, s: Dictionary, fold: bool, wait_s: float) -> void:
	await ctx.wait(wait_s)
	if not (fold and ctx.still):
		ctx.tape("on" if fold else "off", s["at"], {"layer": "mid", "backward": fold})
		await ctx.wait(0.0)  # nowa taśma pokazuje się dopiero w następnej klatce
	_take(s)


## Pieczęć nad tym pierścieniem albo najbliższa jeszcze nieużyta; {} = nie ma.
func _seat_for(x: float) -> Dictionary:
	var best := {}
	for s in _seats:
		if not bool(s["used"]) and (best.is_empty()
				or absf((s["at"] as Vector2).x - x) < absf((best["at"] as Vector2).x - x)):
			best = s
	return best


# --- uderzenie stempla -----------------------------------------------------------------------------------------

## Stan przychodzi, zanim stwór pokaże się na sali, więc stempel czeka na niego parę klatek.
func _show_new(ctx: RefCounted) -> void:
	for row in _new.duplicate():
		row["age"] = int(row["age"]) + 1
		var g: Dictionary = ctx.victim_at(int(row["victim"]))
		if not g.is_empty() or int(row["age"]) > WAIT_FRAMES:
			_new.erase(row)
			_stamp(ctx, row, g)


func _stamp(ctx: RefCounted, row: Dictionary, g: Dictionary) -> void:
	var land: float = ctx.param("land_s")  # stwór dopiero spada: stempel trafia, gdy dotknie podłogi
	var opts := {"delay": maxf(0.0, land - _time_to(ctx, "stamp")), "hold": not g.is_empty()}
	if g.is_empty():
		ctx.tape("stamp", ctx.ring_feet(int(row["ring"])) - Vector2(0, ctx.param("chest_up")), opts)
	else:
		if bool(g["boss"]):
			opts["scale"] = int(ctx.param("boss_scale", 1.0))
		ctx.follow_victim(ctx.tape("stamp", g["chest"], opts), int(row["victim"]), {"at": "chest", "status": "slow"})
	if not (row["seat"] as Dictionary).is_empty():
		_drop_card(ctx, row["seat"], false, land)


## Od początku taśmy do jej uderzenia.
static func _time_to(ctx: RefCounted, tape: String) -> float:
	var c: Dictionary = ctx.cfg["tapes"][tape]
	return float(c["hit_frame"]) / float(c["fps"])


## Szyna, na której wiszą karty: czerwona część = ile czasu zostało.
class Rail:
	extends "res://scripts/ui/trap_abilities/_zone.gd"

	const H := 4.0
	const STAY := 0.6  # część zejścia, przez którą szyna jeszcze trzyma ostatnie karty
	const PEG := Vector2(6, 12)

	var from := Vector2.ZERO
	var to := Vector2.ZERO

	func _init() -> void:
		super()
		layer = "mid"
		show_meter = false
		in_s = 0.35
		out_s = 1.0

	func paint() -> void:
		var side: float = ctx.param("rail_side")
		var up := Vector2(0, ctx.param("rail_up"))
		var a: Vector2 = ctx.snapped2(from - up - Vector2(side, 0))
		var b: Vector2 = ctx.snapped2(to - up + Vector2(side, 0))
		var out := maxf(0.0, (k_out() - STAY) / (1.0 - STAY))
		var mid := (a.x + b.x) * 0.5
		var half := snappedf((b.x - a.x) * 0.5 * k_in() * (1.0 - out), 2.0)
		if half <= 0.0:
			return
		draw_rect(Rect2(mid - half - 2.0, a.y - 2.0, half * 2.0 + 4.0, H + 4.0), Pal.VOID)
		draw_rect(Rect2(mid - half, a.y, half * 2.0, H), Pal.STEEL_DARK)
		for x: float in [mid - half, mid + half]:
			draw_rect(Rect2(Vector2(x, a.y + H * 0.5) - PEG * 0.5, PEG).grow(2.0), Pal.VOID)
			draw_rect(Rect2(Vector2(x, a.y + H * 0.5) - PEG * 0.5, PEG), Pal.STEEL)
		if duration_s > 0.0 and ending == "":
			var w := minf(half, snappedf(half * clampf(left_s / duration_s, 0.0, 1.0), 2.0))
			draw_rect(Rect2(mid - w, a.y, w * 2.0, H), Pal.ALARM)
