# Gdzie na ekranie leży to, co wskazuje samouczek: nazwy z data/tutorial/steps.json (`highlight`) → prostokąty
# prawdziwych węzłów (px ekranu). Tylko czyta drzewo Piwnicy; czego nie widać, tego na liście nie ma.
extends RefCounted

## Ekrany wyboru i raport: okno rozmowy je omija, a kółka obwodzą druki do wyboru (na raporcie nic).
const SCREENS: Array[String] = ["forms", "reward", "offer", "report"]
const ICONS_UP := 54.0  # ikony walut nad liczbami (należą do ramy, nie do węzła)
const FIELD: Array[String] = ["plaque", "route", "floor", "wall"]  # zasłania je otwarta zakładka
const MAX_EACH := 2  # tyle obrysów, gdy krok ma jedną nazwę; przy kilku – po jednym
const DOORS := preload("res://scripts/ui/side_deal/side_deal_doors.gd")
const ROUTE_DONE := ":done"
const NESTS_MAX := 3  # tyle wolnych gniazd naraz przy stawianiu Maszyny
const PLACE := preload("res://scripts/ui/nests/place_mode.gd")
const GO_NEXT := preload("res://scripts/ui/route/go_next.gd")
const CLICKABLE_MAX := 0.3  # większe od takiej części ekranu to tło, nie przycisk

var panel: SidePanelJ4
var cellar: Control


## Szuka panelu Piwnicy pod `root` (raz, potem pamięta).
func bind(root: Node) -> bool:
	if panel != null and is_instance_valid(panel) and panel.is_inside_tree():
		return true
	panel = null
	cellar = null
	for n: Node in root.find_children("SidePanel", "SidePanelJ4", true, false):
		panel = n as SidePanelJ4
		cellar = panel.owner as Control
	return panel != null and cellar != null


func hud() -> PhaseHud:
	return cellar.get(&"_phase_hud") as PhaseHud if cellar != null else null


## Plansza piętra, winda albo karta bossa zasłania cały ekran – okno rozmowy nie ma na czym stać.
func covered() -> bool:
	var h := hud()
	var top := cellar.get(&"_top_layer") as Node if cellar != null else null
	var card := top.get_node_or_null(^"BossCard") if top != null else null
	if card != null and bool(card.call(&"active")):
		return true
	return h != null and h.sign_view != null and h.sign_view.replaced.call()


## Pokaz bonusu trwa, ale maszyna bonusowa stoi i czeka na wajchę – wtedy HR już mówi.
func bonus_playing() -> bool:
	if not Hourglass.anim_running(Hourglass.PAUSE_REELS_BONUS_ANIM):
		return false
	for n in panel.get_children() if panel != null else []:
		var b := n as ReelBonus
		if b != null:
			return b.state != ReelBonus.St.WAIT
	return true


## Bębny, zaklęcie, roleta, sztandar, zapłata albo przejście jeszcze trwa – HR czeka z następną kwestią.
func game_busy() -> bool:
	var skin := panel.get_node_or_null(^"BattleSkin") as BattleSkin
	var h := hud()
	return covered() or panel.reels() != null and panel.reels().busy() \
		or bonus_playing() \
		or skin != null and (skin.morphing() or skin.gathering()) \
		or h != null and (h.hold.active() or h.late or h.sign_view != null and h.sign_view.busy()
			or h.pay != null and h.pay.pending()) \
		or BossEndStamp.playing != null \
		or TransitionLayer.instance != null and is_instance_valid(TransitionLayer.instance) \
			and TransitionLayer.instance.active()


## Druki wyboru już leżą na ekranie – kwestia nie czeka na dogranie obrazu pod spodem.
func form_open() -> bool:
	return clickable(cellar, null, true, true).size() > 0


## Cele do pokazania: [{name, rect}] w kolejności z danych. Otwarte druki pozwoleń zastępują zakładkę; otwarta
## zakładka zasłania pole, więc jego cele znikają. Przy wskazywaniu gniazda zostają same gniazda.
func spots(names: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var view := panel.get_viewport_rect()
	var permits: Array[Rect2] = []
	if names.has("permits"):
		permits = _permits()
	for n: String in names:
		if n in SCREENS:
			for r: Rect2 in _choices() if n != "report" else _one(Rect2()):
				out.append({"name": n, "rect": r})
			continue
		if n == "tab_machines" and (PLACE.placing() or not permits.is_empty()):
			continue
		var found := permits if n == "permits" else _of(n)
		if n in FIELD and PanelTabs.is_open():
			found = _one(Rect2())
		var most := NESTS_MAX if n == "nests" else (MAX_EACH if names.size() == 1 else 1)
		for r: Rect2 in found.slice(0, most):
			if r.has_area():
				out.append({"name": n, "rect": r.intersection(view)})
	return out


## Etap kroku budowy – końcówka klucza tekstu: zakładka → pieczątka na druku → gniazdo.
func part(names: Array) -> String:
	if names.has("nests") and PLACE.placing():
		return "_NEST"
	return "_PERMIT" if names.has("permits") and not _permits().is_empty() else ""


## Druki, które można teraz wybrać: ekran wyboru stoi i czeka albo otwarte są drzwi firm.
func _choices() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for n: Node in cellar.find_children("*", "ChoiceFullscreen", true, false):
		var c := n as ChoiceFullscreen
		if c.state == ChoiceFullscreen.St.OPEN and c.is_visible_in_tree():
			for f in c.forms():
				if f.available():
					out.append(f.get_global_rect())
	for n: Node in cellar.find_children("Doors", "Control", true, false):
		if n is DOORS and (n as DOORS).is_visible_in_tree():
			out.append_array((n as DOORS).leaves())
	return out


func rects(names: Array) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for s in spots(names):
		out.append(s["rect"])
	return out


## Nazwa z danych → gdzie to teraz jest.
func _map() -> Dictionary:
	return {
		"clock": _clock, "reels": _reels, "currencies": _currencies, "chambers": _chambers, "stakes": _stakes,
		"plaque": _plaque, "play": _play, "route": _route, "floor": _floor, "wall": _wall, "shop_exit": _shop_exit,
		"nests": _nests,
		"lever": func() -> Array[Rect2]: return _node(panel.lever()),
		"tab_machines": _tab.bind(&"machines"), "tab_alembic": _tab.bind(&"alembic"),
	}


func _of(n: String) -> Array[Rect2]:
	var find: Callable = _map().get(n, Callable())
	return find.call() if find.is_valid() else _one(Rect2())


func _clock() -> Array[Rect2]:
	var niche := panel.get_node_or_null(^"HourglassNiche") as HourglassNiche
	return _one(_at(niche, niche.timer_rect) if niche != null else Rect2())


func _reels() -> Array[Rect2]:
	var g := panel.reels()
	return _one(_at(g, g.grid_rect()) if g != null else Rect2())


func _currencies() -> Array[Rect2]:
	var res := _node(panel.get_node_or_null(^"Resources") as Control)
	return _one(res[0].grow_side(SIDE_TOP, ICONS_UP) if not res.is_empty() else Rect2())


func _stakes() -> Array[Rect2]:
	var all := panel.find_children("Stakes", "", true, false)
	if all.is_empty():
		return _node(null)
	(all[0] as BattleStakes).wake()
	return _node(all[0] as Control)


func _plaque() -> Array[Rect2]:
	return _node(hud().plaque if hud() != null else null)


func _play() -> Array[Rect2]:
	var b := panel.play_button()
	return _node(b.button() if b.shown() else null)


## Wyjście ze Sklepu na przystanku: strzałka przy zegarze albo świecący przystanek na pasku trasy.
func _shop_exit() -> Array[Rect2]:
	var open := panel.tabs() != null and panel.tabs().open_tab == PanelTabs.SHOP
	if open and GO_NEXT.by_route():
		var gate := panel.tabs().find_child("Gate", true, false) as Control
		return _node(gate)
	return _play() if open else _one(Rect2())


static func _one(r: Rect2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if r.has_area():
		out.append(r)
	return out


static func _node(c: Control) -> Array[Rect2]:
	return _one(c.get_global_rect() if c != null and c.is_visible_in_tree() else Rect2())


static func _at(c: CanvasItem, r: Rect2) -> Rect2:
	return c.get_global_transform() * r if c.is_visible_in_tree() else Rect2()


## Teczka przedmiotów w rogu pola (nie jest celem, tylko nie wolno jej zasłonić).
func bag() -> Array[Rect2]:
	return _node(cellar.get(&"_gear") as Control if cellar != null else null)


## Pasek trasy (albo sztandar) u góry pola.
func top_bar() -> Array[Rect2]:
	var bar := hud().route if hud() != null else null
	return _node(bar) if bar != null and bar.is_visible_in_tree() else _plaque()


## Zapowiedzi fali przy wejściach do sali.
func signs() -> Array[Rect2]:
	var roads := cellar.get(&"_roads") as Node if cellar != null else null
	return roads.call(&"boards") if roads != null else _one(Rect2())


## Tabliczka zakładki: miejsce z ramy (węzeł przycisku bywa szerszy).
func _tab(id: StringName) -> Array[Rect2]:
	var b := panel.tabs().button(id) if panel.tabs() != null else null
	if b == null or not b.is_visible_in_tree():
		return []
	for t: Array in PanelTabs.TABS:
		if t[0] == id:
			return _one(Rect2(b.global_position, SidePanelSlots.rect(t[3]).size))
	return []


## Wnęki ołtarza razem z paskami ładowania.
func _chambers() -> Array[Rect2]:
	var skin := panel.get_node_or_null(^"BattleSkin") as BattleSkin
	var ids: Array = BattleReelSystem.meter_ids()
	if skin == null or not skin.shown() or ids.is_empty():
		return []
	var box := skin.niche_box(str(ids[0]))
	for id: Variant in ids:
		box = box.merge(skin.niche_box(str(id)))
	return _one(_at(skin, box.grow(3)))


## Najbliższa horda na trasie piętra; bez paska trasy – sztandar. Gdy da się iść dalej: świecący następny przystanek,
## a przy przejściu strzałką nic (wtedy cel to `play`).
func _route() -> Array[Rect2]:
	var bar := hud().route if hud() != null else null
	if GO_NEXT.allowed():
		return _node(bar.gate if bar != null else null)
	if bar == null or not bar.is_visible_in_tree():
		return _plaque()
	var all := bar.states()
	for i in all.size():
		if all[i].begins_with("horde") and not all[i].ends_with(ROUTE_DONE):
			return _one(_at(bar, bar.node_rect(i)))
	return _plaque()


func _floor() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var f := cellar.get_node(^"%Floor") as FloorView
	for m: Dictionary in Run.snapshot().get("machines", []):
		var v := f.view(int(m["id"]))
		if v != null and v.is_visible_in_tree():
			out.append(_at(v, Rect2(Vector2.ZERO, MachineView.SIZE)))
	return out


## Wolne gniazda, gdy gracz wskazuje miejsce pod kupioną Maszynę.
func _nests() -> Array[Rect2]:
	return _free_nests(false) if PLACE.placing() else _one(Rect2())


## Wolne gniazda: sama obręcz albo (`body`) z miejscem na Maszynę.
func _free_nests(body: bool) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var hub := cellar.get_node_or_null(^"Nests")
	if hub != null:
		for i in hub.view.cells.size():
			if hub.view.is_free(i):
				out.append(hub.mode.nest_rect(i) if body else hub.mode.pad_rect(i))
	return out


## Czego okno rozmowy ma nie zasłaniać w kroku budowy: gniazda, stojące Maszyny i instrukcja wskazywania.
func nests_keep() -> Array[Rect2]:
	var out := _free_nests(true)
	out.append_array(_floor())
	out.append_array(_one((cellar.get_node(^"Nests").mode as PLACE).slip_rect()))
	return out


## Pierwszy demon w sali.
func _wall() -> Array[Rect2]:
	var w := cellar.get_node(^"%Wall") as WallView
	for id in w.victim_ids():
		var r := w.victim_box(id)
		if r.has_area():
			return _one(_at(w, r))
	return _one(Rect2())


## Wszystkie druki pozwoleń w otwartej zakładce (także zablokowane).
func permit_cards() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for n: Node in panel.tabs().find_children("*", "MachinePermit", true, false) if panel.tabs() != null else []:
		out.append_array(_node(n as Control))
	return out


## Pole stempla pierwszego druku, na który gracza stać (zakładka MASZYNY).
func _permits() -> Array[Rect2]:
	var spare := Rect2()
	if panel.tabs() == null:
		return _one(spare)
	for n: Node in panel.tabs().find_children("*", "MachinePermit", true, false):
		var c := n as MachinePermit
		var r := _at(c, MachinePermit.FIELD)
		if not r.has_area() or not panel.get_viewport_rect().encloses(r):
			continue
		if c.state == &"ready":
			return _one(r)
		if not spare.has_area():
			spare = r
	return _one(spare)


## Klikalne rzeczy na ekranie (pod `root`) – małe okno ma ich nie zasłaniać. `skip` – sam samouczek.
## `forms` – ekran druków: także same druki (choćby zablokowane) i napisy.
static func clickable(root: Node, skip: Node, forms := false, only_forms := false) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var view := root.get_viewport().get_visible_rect().size
	var todo: Array[Node] = [root]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		if n == skip or n is CanvasLayer and not (n as CanvasLayer).visible:
			continue
		if n is CanvasItem and not (n as CanvasItem).visible:
			todo.append_array(n.get_children().filter(func(k: Node) -> bool: return k is CanvasLayer))
			continue
		var c := n as Control
		var l := n as Label
		if c is DOORS and only_forms:
			out.append(c.get_global_rect())
		elif c is DOORS and forms:
			out.append_array((c as DOORS).keep_clear())
		elif only_forms and not c is ChoiceSheet:
			pass
		elif forms and l != null and l.text != "":
			out.append(_words(l))
		elif forms and (c is ChoiceSheet or c is SummarySheet):
			out.append(c.get_global_rect())
		elif c != null and c.mouse_filter == Control.MOUSE_FILTER_STOP and (c.focus_mode != Control.FOCUS_NONE \
				or c is BaseButton or c.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND):
			var r := c.get_global_rect()
			if r.get_area() < view.x * view.y * CLICKABLE_MAX:
				out.append(r)
		todo.append_array(n.get_children())
	return out


## Same litery napisu, bez pustego pola po bokach (tytuły ekranów mają pole na całą szerokość).
static func _words(l: Label) -> Rect2:
	var r := l.get_global_rect()
	var w := minf(r.size.x, l.get_minimum_size().x * r.size.x / maxf(l.size.x, 1.0))
	if l.autowrap_mode != TextServer.AUTOWRAP_OFF or l.clip_text:
		return r
	match l.horizontal_alignment:
		HORIZONTAL_ALIGNMENT_CENTER:
			r.position.x += (r.size.x - w) * 0.5
		HORIZONTAL_ALIGNMENT_RIGHT:
			r.position.x += r.size.x - w
	r.size.x = w
	return r
