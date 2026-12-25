# PhasePaySlip – zapłata za oczyszczoną falę (25.12.2026, pętla piętra; `wave_paid`): mała karteczka „ZAPŁATA ZA
# FALĘ +50 +1” u góry pola gry, po chwili kwoty odlatują do liczników zasobów panelu (kroki całymi pikselami, jak
# łup w cellar.gd), a licznik rośnie, gdy kwota doleci. Zawsze PO fali (autor 25.12.2026): po
# hordzie wisi po stemplu, a przed nagrodą i „Co dalej?” (PhaseHud czeka – `pending`); następna fala ją zdejmuje.
# Nic nie blokuje i nie łapie myszy. „Ogranicz ruch”: sama karteczka, liczniki od razu.
class_name PhasePaySlip
extends Control

const STAY_S := 1.7
const POP: Array[float] = [-10.0, 3.0, 0.0]  # wejście: przesunięcie w pionie
const POP_STEP_S := 0.05
const FLY_STEPS := 9
const FLY_STEP_S := 0.045
const SIZE_X := 1400.0  # szerokość pola bez HUD-u (testy)
const GAP := 14.0  # od paska fal
const ICON := Vector2(26, 26)
const ICONS := {"blood": &"icon_blood", "souls": &"icon_soul", "scrap": &"icon_scrap"}
const TITLES := {"wave": "UI_PAY_WAVE", "horde": "UI_PAY_HORDE"}

var hud: PhaseHud
var res: ResourceRowJ4

var _queue: Array[Dictionary] = []
var _slip: PanelContainer
var _items := {}  # waluta → wiersz „+n ikona” na karteczce
var _pay := {}
var _t := 0.0
var _flies: Array[Dictionary] = []  # [{node, cur, n, from, to, i, t}]
var _held := {}


func _init() -> void:
	name = "PaySlip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	EventBus.wave_paid.connect(_on_paid)
	for s: Signal in [EventBus.life_started, EventBus.life_ended, EventBus.run_loaded]:
		s.connect(func(_p: Dictionary) -> void: clear())
	for s: Signal in [EventBus.wave_started, EventBus.floor_entered]:
		s.connect(func(_p: Dictionary) -> void: drop())


## Karteczka wisi albo zaraz się pokaże.
func pending() -> bool:
	return _slip != null or not _queue.is_empty()


func busy() -> bool:
	return _slip != null or not _flies.is_empty()


## Napisy karteczki (testy).
func texts() -> Array[String]:
	var out: Array[String] = []
	if _slip != null:
		for l: Node in _slip.find_children("*", "Label", true, false):
			out.append((l as Label).text)
	return out


## Karteczka znika, liczniki od razu pokazują całą zapłatę (kwoty w locie lecą dalej).
func drop() -> void:
	if not pending():
		return
	_queue.clear()
	_drop_slip()
	for k: String in _held.keys():
		_release(k)


func clear() -> void:
	_queue.clear()
	_drop_slip()
	for f in _flies:
		(f["node"] as Node).queue_free()
	_flies.clear()
	for k: String in _held.keys():
		_release(k)


func _on_paid(p: Dictionary) -> void:
	if (p.get("pay", {}) as Dictionary).is_empty():
		return
	drop()
	_queue = [p]  # czeka najwyżej ostatnia zapłata
	if res != null and not Settings.reduce_motion and Run.is_alive:
		for k: String in p["pay"]:
			_held[k] = int(_held.get(k, 0)) + int(p["pay"][k])
			res.hold(StringName(k), int(p["pay"][k]))


## Pole gry widać, a fala skończyła się też na obrazie (bez stempla bossa i zaklęcia, którego bębny jeszcze jadą).
func _open() -> bool:
	return Run.is_alive and BossEndStamp.playing == null and (hud == null or hud.visible and not hud.late)


func _process(delta: float) -> void:
	_tick_flies(delta)
	if _slip != null:
		_t += delta
		_place()
		if _t >= STAY_S:
			_send()
	elif not _queue.is_empty() and _open():
		_show(_queue.pop_front())


func _show(p: Dictionary) -> void:
	_pay = p["pay"]
	_t = 0.0
	_slip = UiBits.panel(&"PanelPull")
	_slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := UiBits.vbox(4)
	var title := UiBits.label(tr(TITLES.get(str(p.get("kind", "wave")), TITLES["wave"])), &"LabelDark")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var row := UiBits.hbox(18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for k: String in _pay:
		var item := _amount(k, int(_pay[k]), &"LabelTitle", Pal.VOID)
		row.add_child(item)
		_items[k] = item
	col.add_child(row)
	_slip.add_child(col)
	add_child(_slip)
	_slip.reset_size()
	_place()


static func _amount(cur: String, n: int, style: StringName, col: Color) -> HBoxContainer:
	var h := UiBits.hbox(5)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UiBits.label("+%d" % n, style, col)
	CharBits.text_shadow(l, Color(Pal.INK, 0.0), 0)
	h.add_child(l)
	h.add_child(UiAssets.boxed(CurrencySkin.icon(ICONS.get(cur, ICONS["blood"])), ICON))
	return h


## Kwota na polu gry, bez karteczki: jasna z ciemnym obrysem (lot do licznika, premia za stwora).
static func amount(cur: String, n: int) -> HBoxContainer:
	var h := _amount(cur, n, &"LabelTitle", Pal.BONE)
	(h.get_child(0) as Label).add_theme_color_override(&"font_outline_color", Pal.VOID)
	(h.get_child(0) as Label).add_theme_constant_override(&"outline_size", 8)
	return h


func _place() -> void:
	var top := maxf(hud.top_keep() if hud != null else 0.0, PhaseHud.TOP + PhasePlaque.HEIGHT) + GAP
	var i := POP.size() - 1 if Settings.reduce_motion else mini(int(_t / POP_STEP_S), POP.size() - 1)
	var w := hud.size.x if hud != null else SIZE_X
	_slip.position = Vector2(roundf((w - _slip.size.x) * 0.5), top + POP[i])


## Karteczka znika, kwoty lecą do liczników.
func _send() -> void:
	if not Settings.reduce_motion and res != null and res.is_visible_in_tree():
		var inv := get_global_transform().affine_inverse()
		for k: String in _items:
			var node := amount(k, int(_pay[k]))
			add_child(node)
			node.reset_size()
			var from := inv * (_items[k] as Control).global_position
			var to: Vector2 = inv * res.anchor(k) - node.size * 0.5
			node.position = from.round()
			_flies.append({"node": node, "cur": k, "from": from, "to": to, "i": 0, "t": -0.1 * _flies.size()})
	_drop_slip()


func _drop_slip() -> void:
	if _slip != null:
		_slip.queue_free()
	_slip = null
	_items.clear()


func _tick_flies(delta: float) -> void:
	for f in _flies.duplicate():
		f["t"] = float(f["t"]) + delta
		while float(f["t"]) >= FLY_STEP_S:
			f["t"] = float(f["t"]) - FLY_STEP_S
			f["i"] = int(f["i"]) + 1
		var u := float(f["i"]) / FLY_STEPS
		if u >= 1.0:
			_release(f["cur"])
			(f["node"] as Node).queue_free()
			_flies.erase(f)
			continue
		(f["node"] as Control).position = (f["from"] as Vector2).lerp(f["to"], u * u).round()


func _release(cur: String) -> void:
	if res != null and int(_held.get(cur, 0)) > 0:
		res.release(StringName(cur), int(_held[cur]))
	_held.erase(cur)
