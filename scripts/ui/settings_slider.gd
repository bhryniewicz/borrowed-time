# SettingsSlider – rysunek suwaka Ustawień (24.12.2026, autor: „bardziej pod naszą grę”): wąska kuta listwa z nitami
# na końcach i nacięciami podziałki, w jej rowku krew do bieżącej wartości; na wartości uchwyt z mapy pikseli:
#   BONE – kościana płytka z wyrytym krzyżem, która wypełnia się krwią (w grze), IRON – żelazny ćwiek.
# Stany: zwykły (matowy), najechany (jasny), chwycony (wciśnięty o UNIT, krzyż w krwi), fokus klawiatury / pada (jasny
# + groty ‹ › po bokach: ← → zmienia wartość). Tylko Pal, płasko, obrys `void`; bez ruchu poza zmianą stanu.
# Obsługa (mysz, klawisze, wartość) – SettingsRow.
class_name SettingsSlider
extends RefCounted

enum Knob { BONE, IRON }
enum State { IDLE, HOVER, GRAB, FOCUS }

const UNIT := 3.0
const BAR_H := 18.0
const CAP_W := 15.0  # kute okucie na końcu listwy
const OVER := 30.0  # listwa wystaje za podziałkę – uchwyt na 0 i 100% nie zasłania okucia
const KNOBS := {
	Knob.BONE: [
		".lllllll.",
		"lmmmmmmmd",
		"lmmmmmmmd",
		"lmmmcmmmd",
		"lmmmcmmmd",
		"lmcccccmd",
		"lmmmcmmmd",
		"lmmmcmmmd",
		"lmmmcmmmd",
		"lmmmcmmmd",
		"lmmmmmmmd",
		"lmmmmmmmd",
		".ddddddd.",
	],
	Knob.IRON: [
		"...lllll...",
		".llmmmmmdd.",
		"lmmmmmmmmmd",
		"lmmccccmmmd",
		".ddddddddd.",
		"...lmmmd...",
		"...lmmmd...",
		"...lmmmd...",
		"....lmd....",
		"....lmd....",
		"....lmd....",
		".....c.....",
		".....c.....",
	],
}

## Uchwyt używany w grze.
static var knob := Knob.BONE


## Listwa od `x0` do `x1` na wysokości `y`, krew do `at`, `steps` równych odcinków; `heat` 0…1 = wskazany wiersz.
static func draw_track(on: CanvasItem, x0: float, x1: float, y: float, at: float, steps: int, heat: float) -> void:
	var top := y - BAR_H * 0.5
	var body := Rect2(x0 - OVER, top, x1 - x0 + OVER * 2.0, BAR_H)
	on.draw_rect(body.grow(1), Pal.VOID)
	on.draw_rect(Rect2(body.position + Vector2(0, 3), body.size), Pal.INK)  # twardy cień
	on.draw_rect(body, Pal.PANEL)
	var edge := Pal.ASH_LIGHT.lerp(Pal.FLESH_DARK, heat)
	on.draw_rect(Rect2(body.position, Vector2(body.size.x, UNIT)), edge)
	on.draw_rect(Rect2(body.position + Vector2(0, BAR_H - UNIT), Vector2(body.size.x, UNIT)), Pal.IRON_SHADOW)
	# rowek i krew
	var slot := Rect2(x0, y - UNIT, x1 - x0, UNIT * 2.0)
	on.draw_rect(slot.grow_individual(0, 1, 0, 1), Pal.VOID)
	on.draw_rect(slot, Pal.VOID_DEEP)
	on.draw_rect(Rect2(slot.position, Vector2(at - x0, UNIT)), Pal.BLOOD.lerp(Pal.ALARM, heat * 0.35))
	on.draw_rect(Rect2(slot.position + Vector2(0, UNIT), Vector2(at - x0, UNIT)), Pal.SCAB)
	# podziałka: ząbki pod listwą
	for i in steps + 1:
		var x := roundf(lerpf(x0, x1, float(i) / steps)) - 1.0
		var tick := Rect2(x, top + BAR_H, 3, 9 if i % 5 == 0 else 6)
		on.draw_rect(tick.grow(1), Pal.VOID)
		on.draw_rect(tick, Pal.FLESH_DARK if x <= at else Pal.ASH_LIGHT)
	# okucia z nitem
	for side: float in [0.0, 1.0]:
		var cap_x := lerpf(body.position.x - UNIT, body.end.x + UNIT - CAP_W, side)
		var cap := Rect2(cap_x, top - UNIT, CAP_W, BAR_H + UNIT * 2.0)
		on.draw_rect(cap.grow(1), Pal.VOID)
		on.draw_rect(cap, Pal.PANEL)
		on.draw_rect(Rect2(cap.position, Vector2(CAP_W, UNIT)), edge)
		on.draw_rect(Rect2(cap.position, Vector2(UNIT, cap.size.y)), edge)
		on.draw_rect(Rect2(cap.position + Vector2(0, cap.size.y - UNIT), Vector2(CAP_W, UNIT)), Pal.IRON_SHADOW)
		var rivet := Rect2(cap.get_center().x - 3.0, y - 3.0, 6, 6)
		on.draw_rect(rivet, Pal.FLESH_DARK)
		on.draw_rect(Rect2(rivet.position + Vector2(3, 3), Vector2(3, 3)), Pal.IRON_SHADOW)


## Uchwyt ze środkiem w `c`.
static func draw_knob(on: CanvasItem, c: Vector2, state: State, kind := knob) -> void:
	var map: Array = KNOBS[kind]
	var cells := Vector2((map[0] as String).length(), map.size())
	var at := (c - cells * UNIT * 0.5).round() + Vector2(0, UNIT if state == State.GRAB else 0.0)
	var col := _tones(kind, state)
	for pass_i in 3:  # twardy cień, obrys, wypełnienie
		if pass_i == 0 and state == State.GRAB:
			continue
		for y in map.size():
			var row: String = map[y]
			for x in row.length():
				if row[x] == ".":
					continue
				var r := Rect2(at + Vector2(x, y) * UNIT, Vector2.ONE * UNIT)
				match pass_i:
					0:
						on.draw_rect(Rect2(r.position + Vector2(3, 4), r.size), Pal.INK)
					1:
						on.draw_rect(r.grow(2), Pal.VOID)
					_:
						on.draw_rect(r, col[row[x]])
	if state == State.FOCUS:
		for side: float in [-1.0, 1.0]:
			_arrow(on, c + Vector2(side * (cells.x * UNIT * 0.5 + 15.0), 0), side)


static func _tones(kind: Knob, state: State) -> Dictionary:
	var lit := state != State.IDLE
	var held := state == State.GRAB
	if kind == Knob.IRON:
		return {"l": Pal.BONE if lit else Pal.FLESH, "m": Pal.FLESH_DARK if lit else Pal.ASH_LIGHT,
			"d": Pal.PANEL if lit else Pal.IRON_SHADOW, "c": Pal.ALARM if held else (Pal.BLOOD if lit else Pal.SCAB)}
	return {"l": Pal.BONE, "m": Pal.BONE_SHADE if lit else Pal.FLESH, "d": Pal.FLESH if lit else Pal.FLESH_DARK,
		"c": Pal.ALARM if held else (Pal.BLOOD if lit else Pal.SCAB_DARK)}


## Grot przy uchwycie (fokus): pełny trójkąt ze schodków.
static func _arrow(on: CanvasItem, c: Vector2, side: float) -> void:
	for grow: float in [2.0, 0.0]:
		for i in 3:
			var h := (5 - i * 2) * UNIT
			var r := Rect2(c + Vector2(side * i * UNIT - UNIT * 0.5, -h * 0.5), Vector2(UNIT, h))
			on.draw_rect(r.grow(grow), Pal.VOID if grow > 0.0 else Pal.BONE)
