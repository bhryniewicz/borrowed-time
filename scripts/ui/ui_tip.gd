# UiTip – jeden wygląd wszystkich dymków Piwnicy i prawego panelu (24.12.2026): karteczka w stylu druków firmy – papier
# `bone`, pasek `scab` u góry, pismo maszynowe tuszem. Wygląd leży w Theme (art/theme/gen_theme.py): `PanelTooltip`
# (ramka), `LabelTip` (tekst), `LabelTipHead` (nagłówek) oraz `TooltipPanel` / `TooltipLabel` – dymki silnika
# z `tooltip_text`.
# Węzeł UiTip (jeden, dodaje go Piwnica) ustawia dymki silnika: pod wskazanym elementem albo nad nim – nigdy na nim ani
# na sąsiadach w wierszu; długi tekst zawija się do MAX_W, a wielowierszowy dymek panelu staje z lewej, na polu gry.
class_name UiTip
extends Node

const MAX_W := 420.0
const GAP := 8.0
const EDGE := 8.0  # od krawędzi ekranu
const TALL := 90.0  # wyższy dymek elementu panelu staje obok, żeby nie zasłaniał bębnów
const BIG_OWNER := 260.0  # duży element (np. cały ekran) – dymek zostaje przy kursorze; `tip_rect()` elementu
# podaje mniejszą część pod kursorem (węzeł paska trasy)


static func panel() -> PanelContainer:
	return UiBits.panel(&"PanelTooltip")


## Tekst dymku; `w` > 0 – zawijany do tej szerokości.
static func text(t: String, w := 0.0) -> Label:
	var l := UiBits.label(t, &"LabelTip")
	if w > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = w
	return l


static func head(t: String) -> Label:
	return UiBits.label(t, &"LabelTipHead")


## Miejsce dymku `tip` przy elemencie `owner` (px ekranu): pod nim, a gdy brak miejsca – nad nim; `aside` – z lewej.
static func place(tip: Vector2, owner: Rect2, view: Vector2, aside := false) -> Vector2:
	var at := Vector2(owner.get_center().x - tip.x * 0.5, owner.end.y + GAP)
	if aside:
		at = Vector2(owner.position.x - GAP - tip.x, owner.get_center().y - tip.y * 0.5)
	elif at.y + tip.y > view.y - EDGE:
		at.y = owner.position.y - GAP - tip.y
	return at.clamp(Vector2.ONE * EDGE, (view - tip - Vector2.ONE * EDGE).max(Vector2.ONE * EDGE)).round()


func _init() -> void:
	name = "UiTip"


func _enter_tree() -> void:
	get_tree().node_added.connect(_on_node_added)


func _exit_tree() -> void:
	get_tree().node_added.disconnect(_on_node_added)


func _on_node_added(n: Node) -> void:
	if n is PopupPanel and (n as PopupPanel).theme_type_variation == &"TooltipPanel":
		_arrange.call_deferred(n)  # po ustawieniu tekstu przez silnik, przed narysowaniem klatki


func _arrange(p_popup: Variant) -> void:
	if not is_instance_valid(p_popup):
		return
	var popup := p_popup as PopupPanel
	var c := popup.get_parent() as Control
	var labels := popup.find_children("*", "Label", true, false)
	if c == null or labels.is_empty():
		return
	var l := labels[0] as Label
	if l.get_combined_minimum_size().x > MAX_W:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = MAX_W
	popup.reset_size()
	popup.size_changed.connect(_place_popup.bind(popup, c))  # wysokość po zawinięciu znana chwilę później
	_place_popup(popup, c)


func _place_popup(popup: PopupPanel, c: Control) -> void:
	var part: Rect2 = c.call(&"tip_rect") if c.has_method(&"tip_rect") else Rect2(Vector2.ZERO, c.size)
	var owner_r := c.get_global_transform_with_canvas() * part
	if maxf(owner_r.size.x, owner_r.size.y) > BIG_OWNER:
		return
	var tip := Vector2(popup.size)
	var aside := tip.y > TALL and _in_side_panel(c)
	popup.position = Vector2i(place(tip, owner_r, c.get_viewport_rect().size, aside))


func _in_side_panel(c: Node) -> bool:
	while c != null:
		if c is SidePanelJ4:
			return true
		c = c.get_parent()
	return false
