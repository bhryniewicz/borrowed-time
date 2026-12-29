# PhasePaySlip – zapłata za oczyszczoną falę (25.12.2026, pętla piętra; `wave_paid`): mała karteczka „ZAPŁATA ZA
# FALĘ +50 +1” u góry pola gry, po chwili kwoty odlatują do liczników zasobów panelu (kroki całymi pikselami, jak
# łup w cellar.gd), a licznik rośnie, gdy kwota doleci. Zawsze PO fali (autor 25.12.2026): po
# hordzie wisi po stemplu, a przed nagrodą i „Co dalej?” (PhaseHud czeka – `pending`); następna fala ją zdejmuje.
# Z łupem z zabójstw (`loot`, 29.12.2026: waluty z fali wchodzą dopiero po niej) kartka rozpisuje stawkę, łup i sumę.
# Kwoty lecą dopiero na automat przygotowawczy: dopóki stoi panel bojowy (nagroda, „Co dalej?”, wrota), czekają.
# Nic nie blokuje i nie łapie myszy. „Ogranicz ruch”: sama karteczka, liczniki od razu.
# Tym samym lotem idzie wypłata za Ocalonego (ReelSurvivorChoice: `hold_gift` przy wyborze, `send_gift` po drukach).
class_name PhasePaySlip
extends Control

const STAY_S := 1.7
const STAY_LOOT_S := 2.6  # z rozpisanym łupem
const ROW_ICON := Vector2(20, 20)
const POP: Array[float] = [-10.0, 3.0, 0.0]  # wejście: przesunięcie w pionie
const POP_STEP_S := 0.05
const FLY_STEPS := 9
const FLY_STEP_S := 0.045
const FLY_Z := 20  # nad prawym panelem, który leży nad polem gry
const GIFT_K := 2.0  # kwota za Ocalonego jest dwa razy większa
const GIFT_WAIT_S := 0.3  # kwota za Ocalonego chwilę stoi, zanim ruszy
const SIZE_X := 1400.0  # szerokość pola bez HUD-u (testy)
const GAP := 14.0  # od paska fal
const ICON := Vector2(26, 26)
const ICONS := {"blood": &"icon_blood", "souls": &"icon_soul", "scrap": &"icon_scrap"}
const SND_LAND := "reel_count_tick"
const TITLES := {"wave": "UI_PAY_WAVE", "horde": "UI_PAY_HORDE"}

var hud: PhaseHud
var res: ResourceRowJ4

var _queue: Array[Dictionary] = []
var _slip: PanelContainer
var _items := {}  # waluta → wiersz „+n ikona” na karteczce
var _pay := {}
var _t := 0.0
var _stay := STAY_S
var _flies: Array[Dictionary] = []  # [{node, cur, gift?, from, to, i, t}]; `gift` – kwota spoza `_held`
var _held := {}
var _late := {}  # waluta → [kwota, skąd]: karteczka zniknęła, a liczniki zasłania jeszcze panel bojowy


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
	if not pending() and _late.is_empty():
		return
	_late.clear()
	_queue.clear()
	_drop_slip()
	for k: String in _held.keys():
		_release(k)


func clear() -> void:
	_late.clear()
	_queue.clear()
	_drop_slip()
	for f in _flies:
		_land_gift(f)
		(f["node"] as Node).queue_free()
	_flies.clear()
	for k: String in _held.keys():
		_release(k)


## Wypłata już w stanie gry, a na liczniku dopiero, gdy doleci. `false` – licznik pokazuje ją od razu, nic nie leci.
func hold_gift(cur: String, n: int) -> bool:
	if n <= 0 or res == null or Settings.reduce_motion or not res.is_visible_in_tree() or _battle_panel():
		return false
	res.hold(StringName(cur), n)
	return true


## Kwota z `hold_gift` leci do licznika; `from` – jej środek na ekranie.
func send_gift(cur: String, n: int, from: Vector2) -> void:
	_fly_from(cur, n, get_global_transform().affine_inverse() * from, GIFT_K)
	_flies.back()["gift"] = n
	_flies.back()["t"] = -GIFT_WAIT_S


func gift_flying() -> bool:
	return _flies.any(func(f: Dictionary) -> bool: return f.has("gift"))


func _land_gift(f: Dictionary) -> void:
	if f.has("gift") and res != null:
		res.release(StringName(str(f["cur"])), int(f["gift"]))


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
	if not _late.is_empty() and not _battle_panel():
		_launch()
	if _slip != null:
		_t += delta
		_place()
		if _t >= _stay:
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
	var loot: Dictionary = p.get("loot", {})
	_stay = STAY_S if loot.is_empty() else STAY_LOOT_S
	var row := UiBits.hbox(18)
	for k: String in _pay:
		var item := _amount(k, int(_pay[k]), &"LabelTitle", Pal.VOID)
		row.add_child(item)
		_items[k] = item
	if loot.is_empty():
		row.alignment = BoxContainer.ALIGNMENT_CENTER
	else:
		col.add_child(_line("UI_PAY_BASE", _amounts(p.get("base", {}))))
		col.add_child(_line("UI_PAY_LOOT", _amounts(loot)))
		var rule := ColorRect.new()
		rule.color = Pal.FLESH_DARK
		rule.custom_minimum_size.y = 2
		col.add_child(rule)
		row = _line("UI_PAY_TOTAL", row)
	col.add_child(row)
	_slip.add_child(col)
	add_child(_slip)
	_slip.reset_size()
	_place()


## Wiersz rozpisanej zapłaty: nazwa z lewej, kwoty z prawej.
static func _line(key: String, sums: HBoxContainer) -> HBoxContainer:
	var h := UiBits.hbox(24)
	var l := UiBits.label(TranslationServer.translate(key), &"LabelDark")
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	h.add_child(sums)
	return h


static func _amounts(pay: Dictionary) -> HBoxContainer:
	var h := UiBits.hbox(12)
	for k: String in pay:
		h.add_child(_amount(k, int(pay[k]), &"LabelDark", Pal.VOID, ROW_ICON))
	return h


static func _amount(cur: String, n: int, style: StringName, col: Color, icon := ICON) -> HBoxContainer:
	var h := UiBits.hbox(5)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UiBits.label("+%d" % n, style, col)
	CharBits.text_shadow(l, Color(Pal.INK, 0.0), 0)
	h.add_child(l)
	h.add_child(UiAssets.boxed(CurrencySkin.icon(ICONS.get(cur, ICONS["blood"])), icon))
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
			_late[k] = [int(_pay[k]), inv * (_items[k] as Control).global_position]
	_drop_slip()


## Prawy panel jest jeszcze bojowy (z samym licznikiem Dusz) albo zasłaniają go wrota.
func _battle_panel() -> bool:
	var skin := res.get_parent().get_node_or_null(^"BattleSkin") as BattleSkin
	return skin != null and (skin.shown() or skin.morphing())


func _launch() -> void:
	for k: String in _late:
		_fly_from(k, int(_late[k][0]), _late[k][1])
	_late.clear()


## `k` > 0 – kwota w tej skali, `from` to jej środek (bez `k`: lewy górny róg).
func _fly_from(cur: String, n: int, from: Vector2, k := 0.0) -> void:
	var node := amount(cur, n)
	node.z_index = FLY_Z
	add_child(node)
	node.reset_size()
	if k > 0.0:
		node.scale = Vector2.ONE * k
		from -= node.size * k * 0.5
	var to: Vector2 = get_global_transform().affine_inverse() * res.anchor(cur) - node.size * node.scale * 0.5
	node.position = from.round()
	_flies.append({"node": node, "cur": cur, "from": from, "to": to, "i": 0, "t": -0.1 * _flies.size()})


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
			if f.has("gift"):
				_land_gift(f)
				AudioHub.play(SND_LAND)
			else:
				_release(f["cur"])
			(f["node"] as Node).queue_free()
			_flies.erase(f)
			continue
		(f["node"] as Control).position = (f["from"] as Vector2).lerp(f["to"], u * u).round()


func _release(cur: String) -> void:
	if res != null and int(_held.get(cur, 0)) > 0:
		res.release(StringName(cur), int(_held[cur]))
	_held.erase(cur)
