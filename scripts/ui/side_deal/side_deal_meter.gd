# Wskaźnik Podejrzenia na ekranie oferty: suma ryzyka umów na skali do sufitu, przy wskazanym druku
# także przyrost, szansa kontroli na zakręcenie i umowa, która przy kontroli przepadnie. Kolor nie jest jedynym
# nośnikiem – obok zawsze stoi liczba. Dane: run.side_deals i wskazany druk; nic nie liczy.
extends Control

const Bits := preload("res://scripts/ui/side_deal/side_deal_bits.gd")
const SIZE := Vector2(850, 166)
const BAR := Rect2(20, 54, 810, 22)
const TICKS := 5
const HATCH := 6.0

var _deals: Dictionary = {}
var _next: Dictionary = {}
var _value: Label
var _chance: Label
var _risk: Label


func _init() -> void:
	name = "Suspicion"
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	add_child(LevelPaper.ink(tr("SIDE_UI_SUSPICION"), 24, Pal.BONE, Rect2(20, 14, 420, 32)))
	_value = LevelPaper.ink("", 24, Pal.BONE, Rect2(430, 14, 400, 32), HORIZONTAL_ALIGNMENT_RIGHT)
	add_child(_value)
	_chance = Bits.typed("", 20, Pal.BONE_SHADE, Rect2(20, 86, 810, 28))
	add_child(_chance)
	_risk = Bits.typed("", 20, Pal.BONE_SHADE, Rect2(20, 116, 810, 28))
	add_child(_risk)
	_fill()


## `deals` – run.side_deals; `next` – wskazany druk ({} – żaden).
func show_deals(deals: Dictionary, next: Dictionary = {}) -> void:
	_deals = deals
	_next = next
	if _value != null:
		_fill()


func value_text() -> String:
	return _value.text


func _fill() -> void:
	if _deals.is_empty():
		return
	var now := roundi(float(_deals["suspicion"]))
	_value.text = "+%d%%" % now
	if _next.is_empty():
		_chance.text = Bits.text("SIDE_UI_CHANCE_NOW_FMT", {"a": Bits.chance(float(_deals["controller_chance"]))})
	else:
		_value.text = "+%d%% > +%d%%" % [now, roundi(float(_next["suspicion_after"]))]
		_chance.text = Bits.chance_change(_next)
	_chance.text += " (%s)" % tr("SIDE_UI_CHANCE_NOTE")
	var gone := str(_next.get("at_risk_after", ""))  # przy wskazanym druku: stan po podpisie
	if _next.is_empty():
		for s: Dictionary in _deals["signed"]:
			if str(s["id"]) == str(_deals["at_risk"]):
				gone = str(s["name_key"])
	_risk.text = tr("SIDE_UI_AT_RISK_NONE") if gone == "" else Bits.text("SIDE_UI_AT_RISK_FMT", {"name": tr(gone)})
	queue_redraw()


func _draw() -> void:
	draw_board(self)
	if not _deals.is_empty():
		draw_bar(self, BAR, _deals, float(_next.get("suspicion_after", 0.0)))


## Ciemna tablica stopki (też lista umów na ekranie drzwi).
static func draw_board(c: Control) -> void:
	var r := Rect2(Vector2.ZERO, c.size)
	c.draw_rect(Rect2(Vector2(6, 6), c.size), Pal.INK)
	c.draw_rect(r, Pal.VOID)
	c.draw_rect(r.grow(-3), Pal.PANEL)
	c.draw_rect(r.grow(-6), Pal.VOID_2)


## Pasek 0…sufit; część do `after` kreskowana.
static func draw_bar(c: CanvasItem, r: Rect2, deals: Dictionary, after := 0.0) -> void:
	c.draw_rect(r.grow(3), Pal.VOID)
	c.draw_rect(r, Pal.VOID_DEEP)
	var cap := maxf(1.0, float(deals["suspicion_cap"]))
	var x := roundf(r.size.x * clampf(float(deals["suspicion"]) / cap, 0.0, 1.0))
	var to := roundf(r.size.x * clampf(after / cap, 0.0, 1.0))
	c.draw_rect(Rect2(r.position, Vector2(x, r.size.y)), Pal.ALARM)
	var hx := x
	while hx < to:
		c.draw_rect(Rect2(r.position + Vector2(hx, 0), Vector2(minf(HATCH, to - hx), r.size.y)), Pal.BLOOD)
		hx += HATCH * 2.0
	for i in range(1, TICKS):
		c.draw_rect(Rect2(r.position + Vector2(roundf(r.size.x * i / TICKS), 0), Vector2(2, r.size.y)), Pal.VOID)
