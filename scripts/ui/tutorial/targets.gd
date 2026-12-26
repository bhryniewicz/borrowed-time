# Gdzie na ekranie leży to, co wskazuje samouczek: nazwy z data/tutorial/steps.json (`highlight`) → prostokąty prawdziwych
# węzłów (px ekranu). Tylko czyta drzewo Piwnicy; czego nie widać, tego na liście nie ma.
extends RefCounted

## Ekrany wyboru i raport: bez przyciemnienia i ramki, okno rozmowy tylko je omija.
const SCREENS: Array[String] = ["forms", "reward", "offer", "report"]
const PAD := 6.0
const ICONS_UP := 54.0  # ikony walut nad liczbami (należą do ramy, nie do węzła)
const EDGE := 4.0  # ramka nie wychodzi za ekran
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


## Bębny, zaklęcie, roleta, sztandar, zapłata albo przejście jeszcze trwa – HR czeka z następną kwestią.
func game_busy() -> bool:
	var skin := panel.get_node_or_null(^"BattleSkin") as BattleSkin
	var h := hud()
	return panel.reels() != null and panel.reels().busy() \
		or Hourglass.anim_running(Hourglass.PAUSE_REELS_BONUS_ANIM) \
		or skin != null and (skin.morphing() or skin.gathering()) \
		or h != null and (h.hold.active() or h.late or h.sign_view != null and h.sign_view.busy()
			or h.pay != null and h.pay.pending()) \
		or BossEndStamp.playing != null \
		or TransitionLayer.instance != null and is_instance_valid(TransitionLayer.instance) \
			and TransitionLayer.instance.active()


func rects(names: Array) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var view := panel.get_viewport_rect()
	var permits: Array[Rect2] = []
	if names.has("permits"):
		permits = _permits()
	for n: String in names:
		if n in SCREENS or n == "tab_machines" and not permits.is_empty():
			continue
		var found := permits if n == "permits" else _of(n)
		for r: Rect2 in found:
			if r.has_area():
				out.append(r.grow(PAD).intersection(view.grow(-EDGE)))
	return out


func _of(n: String) -> Array[Rect2]:
	var none: Array[Rect2] = []
	match n:
		"clock":
			var niche := panel.get_node_or_null(^"HourglassNiche") as HourglassNiche
			return _one(_at(niche, niche.timer_rect)) if niche != null else none
		"lever":
			return _node(panel.lever())
		"reels":
			var g := panel.reels()
			return _one(_at(g, g.grid_rect())) if g != null else none
		"currencies":
			var res := _node(panel.get_node_or_null(^"Resources") as Control)
			return _one(res[0].grow_side(SIDE_TOP, ICONS_UP)) if not res.is_empty() else none
		"tab_machines", "tab_shop", "tab_alembic":
			return _tab(StringName(n.trim_prefix("tab_")))
		"chambers":
			return _chambers()
		"stakes":
			for s: Node in panel.find_children("Stakes", "", true, false):
				return _node(s as Control)
		"plaque":
			return _node(hud().plaque) if hud() != null else none
		"route":
			return _route()
		"floor":
			return _floor()
		"wall":
			return _wall()
	return none


static func _one(r: Rect2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if r.has_area():
		out.append(r)
	return out


static func _node(c: Control) -> Array[Rect2]:
	return _one(c.get_global_rect() if c != null and c.is_visible_in_tree() else Rect2())


static func _at(c: CanvasItem, r: Rect2) -> Rect2:
	return c.get_global_transform() * r if c.is_visible_in_tree() else Rect2()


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
	var box := Rect2(skin.niche_center(str(ids[0])), Vector2.ZERO)
	for id: Variant in ids:
		box = box.expand(skin.niche_center(str(id)))
	return _one(_at(skin, box.grow_individual(38, 60, 38, 62)))


## Ścieżka piętra (scripts/ui/route) – węzeł HUD-u o nazwie „Route…”; brak – pomijana.
func _route() -> Array[Rect2]:
	if hud() == null:
		return []
	for c: Node in hud().get_children():
		if String(c.name).to_lower().contains("route"):
			return _node(c as Control)
	return []


func _floor() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var f := cellar.get_node(^"%Floor") as FloorView
	for m: Dictionary in Run.snapshot().get("machines", []):
		var v := f.view(int(m["id"]))
		if v != null and v.is_visible_in_tree():
			out.append(_at(v, Rect2(Vector2.ZERO, MachineView.SIZE)))
	return out


## Demony w sali: jeden prostokąt wokół wszystkich.
func _wall() -> Array[Rect2]:
	var w := cellar.get_node(^"%Wall") as WallView
	var box := Rect2()
	for id in w.victim_ids():
		var r := w.victim_box(id)
		if r.has_area():
			box = r if not box.has_area() else box.merge(r)
	return _one(_at(w, box))


## Druki pozwoleń w otwartej zakładce MASZYNY.
func _permits() -> Array[Rect2]:
	var box := Rect2()
	if panel.tabs() == null:
		return []
	for n: Node in panel.tabs().find_children("*", "MachinePermit", true, false):
		var c := n as Control
		if c.is_visible_in_tree():
			box = c.get_global_rect() if not box.has_area() else box.merge(c.get_global_rect())
	return _one(box)


## Klikalne rzeczy na ekranie (pod `root`) – małe okno ma ich nie zasłaniać. `skip` – sam samouczek.
static func clickable(root: Node, skip: Node) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var view := root.get_viewport().get_visible_rect().size
	var todo: Array[Node] = [root]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		if n == skip or n is CanvasItem and not (n as CanvasItem).visible \
				or n is CanvasLayer and not (n as CanvasLayer).visible:
			continue
		var c := n as Control
		if c != null and c.mouse_filter == Control.MOUSE_FILTER_STOP and (c.focus_mode != Control.FOCUS_NONE \
				or c is BaseButton or c.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND):
			var r := c.get_global_rect()
			if r.get_area() < view.x * view.y * CLICKABLE_MAX:
				out.append(r)
		todo.append_array(n.get_children())
	return out
