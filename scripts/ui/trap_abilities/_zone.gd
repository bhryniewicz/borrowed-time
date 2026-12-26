# Widok bariery albo strefy na planszy – baza i wygląd ogólny (pas na posadzce w barwie rodziny). Hub tworzy go przy
# `zone_spawned`, podaje ciosy (`zone_hit`), stan co klatkę i koniec (`zone_ended`). Własny wygląd: skrypt pułapki
# zwraca z zone_view() obiekt dziedziczący po tym pliku i nadpisuje paint() oraz on_*.
# Pasek życia bariery rysuje hub (show_meter). Nic nie liczy.
extends Control

const EDGE := 2.0
const PAD := 8.0

var ctx: RefCounted
var z: Dictionary = {}  # payload zone_spawned, potem wpis `zones[]` ze snapshotu
var hp := 0
var hp_max := 0  # 0 = niezniszczalna
var left_s := -1.0  # −1 = do końca fali
var duration_s := 0.0
var traps: Array[Dictionary] = []  # objęte pułapki (geometria jak ctx.trap_at()); puste przy `everywhere`
## Do ustawienia w _init() własnego widoku:
var layer := "under"  # under | mid | over
var in_s := 0.3  # wejście
var out_s := 0.4  # zejście po końcu
var show_meter := true

var t := 0.0  # czas od postawienia
var hits := 0
var hit_t := INF  # czas od ostatniego ciosu
var ending := ""  # powód końca; "" = trwa
var end_t := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


# --- do nadpisania ---------------------------------------------------------------------------------------------

func on_start() -> void:
	pass


func on_hit(_p: Dictionary) -> void:
	pass


func on_end(_reason: String) -> void:
	pass


## Rysuj draw_* w układzie świata; k_in() i k_out() – wejście i zejście 0…1.
func paint() -> void:
	var a := k_in() * (1.0 - k_out())
	var steps := floorf(a * 4.0) / 4.0
	if steps <= 0.0:
		return
	for r in rows():
		var base := Rect2(r.position.x, r.end.y - 26.0, r.size.x, 34.0)
		draw_rect(base, Color(ctx.color_dark, 0.35 * steps))
		_frame(base, Color(ctx.color, steps))
		var n := int(base.size.x / 24.0)
		for i in n:  # biegnące znaki krawędzi: strefa żyje
			if not ctx.still and (i + int(t * 6.0)) % 4 == 0:
				draw_rect(Rect2(base.position + Vector2(i * 24.0, -EDGE * 2.0), Vector2(12, EDGE)), ctx.color)


# --- narzędzia -------------------------------------------------------------------------------------------------

func k_in() -> float:
	return 1.0 if ctx.still else clampf(t / maxf(in_s, 0.01), 0.0, 1.0)


func k_out() -> float:
	return clampf(end_t / maxf(out_s, 0.01), 0.0, 1.0) if ending != "" else 0.0


## Część życia bariery 0…1.
func hp_part() -> float:
	return float(hp) / hp_max if hp_max > 0 else 1.0


## Objęte pułapki rzędami: prostokąt od pierwszej do ostatniej w rzędzie; everywhere – pas podłogi ze stworami.
func rows() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if traps.is_empty():
		out.append(ctx.ground())
		return out
	var by_y := {}
	for m in traps:
		var y := roundi((m["feet"] as Vector2).y)
		by_y[y] = (by_y[y] as Rect2).merge(m["rect"]) if by_y.has(y) else m["rect"]
	for y: int in by_y:
		out.append((by_y[y] as Rect2).grow_individual(PAD, 0, PAD, 0))
	return out


## Środek paska życia: nad objętymi pułapkami.
func meter_at() -> Vector2:
	var r := rows()[0]
	return Vector2(r.get_center().x, r.position.y - 34.0)


# --- hub -------------------------------------------------------------------------------------------------------

func setup(p_ctx: RefCounted, p: Dictionary) -> void:
	ctx = p_ctx
	duration_s = float(p.get("duration_s", 0.0))
	sync(p)
	if not bool(p.get("everywhere", false)):
		for c: Variant in p.get("cells", []):
			var g: Dictionary = ctx.hub.trap_on_cell(int(c))
			if not g.is_empty():
				traps.append(g)


func sync(j: Dictionary) -> void:
	z = j
	hp = int(j.get("hp", 0))
	hp_max = int(j.get("hp_max", 0))
	left_s = float(j.get("left_s", duration_s))


func hit(p: Dictionary) -> void:
	hp = int(p.get("hp", hp))
	hits += 1
	hit_t = 0.0
	on_hit(p)


func end(reason: String) -> void:
	if ending != "":
		return
	ending = reason
	if reason == "broken":
		hp = 0
	on_end(reason)


func _process(delta: float) -> void:
	t += delta
	hit_t += delta
	if ending != "":
		end_t += delta
		if end_t >= out_s or ctx.still:
			queue_free()
	queue_redraw()


func _draw() -> void:
	if ctx != null:
		paint()


func _frame(r: Rect2, col: Color) -> void:
	draw_rect(Rect2(r.position, Vector2(r.size.x, EDGE)), col)
	draw_rect(Rect2(r.position + Vector2(0, r.size.y - EDGE), Vector2(r.size.x, EDGE)), col)
	draw_rect(Rect2(r.position, Vector2(EDGE, r.size.y)), col)
	draw_rect(Rect2(r.position + Vector2(r.size.x - EDGE, 0), Vector2(EDGE, r.size.y)), col)
