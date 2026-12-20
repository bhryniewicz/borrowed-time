# Z01 (14.11.2026): ekrany projektowane w 1920×1080 na ekranie o innych proporcjach (aspect=expand, D27).
# Przy 16:10 (1280×800, Steam Deck) wirtualny ekran to 1920×1200, przy 4:3 1920×1440, przy 21:9 ~2520×1080 – nadwyżka
# `extra` = rozmiar viewportu − 1920×1080 (nigdy ujemna: expand tylko dokłada). ScreenFit rozkłada nadwyżkę na
# bezpośrednie dzieci „sceny” (węzła w układzie 1920×1080) wg ich prostokąta w projekcie:
#   - tło / panel / kontener na całą wysokość / szerokość (przyciemnienie, rama, panel boczny) → `stretch`,
#   - przyklejony do dolnej / prawej krawędzi (dolny pas, dymek, przyciski) → przesunięty o całą nadwyżkę (`end`),
#   - przyklejony do górnej / lewej krawędzi (górny pasek) → zostaje (`start`),
#   - reszta (treść) → przesunięta proporcjonalnie do położenia (`center`: środek ekranu +½ nadwyżki).
# Rozciągają się tylko tła, panele i kontenery; inna warstwa na cały ekran (Control ze skryptem / bez) przesuwa się
# jako całość na środek. `layer` (tylko z meta): rozciąga węzeł i stosuje reguły do jego dzieci.
# Wyjątki per węzeł: meta `fit_x` / `fit_y` = &"start" | &"end" | &"center" | &"stretch" | &"skip" | &"layer".
# Oś z kotwicą ≠ 0 i węzły `top_level` są pomijane – już się dopasowują. Tło TextureRect rozciągnięte
# dostaje KEEP_ASPECT_COVERED (ilustracja się nie zniekształca – przycina brzegi). Przy zmianie rozmiaru okna
# (`size_changed`) układ liczy się od nowa z zapamiętanego prostokąta projektu (meta `fit_r`).
# Tylko układ – nic nie liczy.
class_name ScreenFit
extends RefCounted

const DESIGN := Vector2(1920, 1080)
const EDGE := 24.0  # „dotyka krawędzi” – margines ekranu UI 24 px
const META_R := &"fit_r"
const META_X := &"fit_x"
const META_Y := &"fit_y"


## Nadwyżka ekranu ponad projekt 1920×1080 (px wirtualne).
static func extra(ci: CanvasItem) -> Vector2:
	if ci == null or not ci.is_inside_tree():
		return Vector2.ZERO
	return (ci.get_viewport_rect().size - DESIGN).max(Vector2.ZERO).round()


## Rozmiar ekranu (viewport) – nigdy mniejszy niż projekt.
static func screen(ci: CanvasItem) -> Vector2:
	return DESIGN + extra(ci)


## Podpina dopasowanie: liczy po zbudowaniu ekranu (deferred) i przy każdej zmianie rozmiaru okna.
## `design` – rozmiar sceny w projekcie, gdy to nie cały ekran (np. prawa połowa menu 960×1080).
## Lambda trzyma WeakRef, nie węzeł: ekran zwolniony przed wywołaniem odroczonym (testy: autofree) albo przed
## zmianą rozmiaru okna nie daje „Lambda capture at index 0 was freed”.
static func attach(stage: Control, design := DESIGN) -> void:
	var ref: WeakRef = weakref(stage)
	var run := func() -> void:
		var s := ref.get_ref() as Control
		if s != null and s.is_inside_tree():
			apply(s, extra(s), design)
	run.call_deferred()
	if stage.is_inside_tree():
		stage.get_viewport().size_changed.connect(run)


## Rozkłada nadwyżkę `ex` na dzieci `stage` (prostokąty w układzie projektu 1920×1080 rodzica).
static func apply(stage: Node, ex: Vector2, design := DESIGN) -> void:
	for c: Node in stage.get_children():
		if c is Control:
			_place(c as Control, ex, design)
		elif c is Node2D:
			_place_2d(c as Node2D, ex, design)


## Oznacza węzeł regułą (np. `ScreenFit.mark(bar, &"start", &"end")` – dolny pasek).
static func mark(n: Node, x: StringName, y: StringName) -> void:
	n.set_meta(META_X, x)
	n.set_meta(META_Y, y)


static func _place(c: Control, ex: Vector2, design: Vector2) -> void:
	if c.top_level:
		return
	if not c.has_meta(META_R):
		c.set_meta(META_R, Rect2(c.position, c.size))
	var r: Rect2 = c.get_meta(META_R)
	var bg := _stretchable(c)
	# oś z kotwicą ≠ 0 dopasowuje się sama (np. CharBits.pin do prawej) – tu jej nie ruszamy
	var mx := &"skip" if c.anchor_left != 0.0 or c.anchor_right != 0.0 \
		else _mode(c, META_X, r.position.x, r.size.x, design.x, bg)
	var my := &"skip" if c.anchor_top != 0.0 or c.anchor_bottom != 0.0 \
		else _mode(c, META_Y, r.position.y, r.size.y, design.y, bg)
	if mx == &"skip" and my == &"skip":
		return
	var layer := mx == &"layer" or my == &"layer"
	var pos := Vector2(_axis_pos(mx, r.position.x, r.size.x, design.x, ex.x),
		_axis_pos(my, r.position.y, r.size.y, design.y, ex.y))
	var sz := r.size
	if layer or mx == &"stretch":
		sz.x += ex.x
	if layer or my == &"stretch":
		sz.y += ex.y
	if layer:
		pos = r.position
	if mx == &"skip":
		pos.x = c.position.x
		sz.x = c.size.x
	if my == &"skip":
		pos.y = c.position.y
		sz.y = c.size.y
	c.position = pos
	if sz != c.size:
		if c is TextureRect and sz != r.size:
			var t := c as TextureRect
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			if t.stretch_mode == TextureRect.STRETCH_SCALE:
				t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		c.custom_minimum_size = c.custom_minimum_size.min(sz)
		c.size = sz
	if layer:
		apply(c, ex, r.size)


static func _place_2d(n: Node2D, ex: Vector2, design: Vector2) -> void:
	if n.top_level:
		return
	if not n.has_meta(META_R):
		n.set_meta(META_R, Rect2(n.position, Vector2.ZERO))
	var r: Rect2 = n.get_meta(META_R)
	var mx := _mode(n, META_X, r.position.x, 0.0, design.x, false)
	var my := _mode(n, META_Y, r.position.y, 0.0, design.y, false)
	n.position = Vector2(_axis_pos(mx, r.position.x, 0.0, design.x, ex.x),
		_axis_pos(my, r.position.y, 0.0, design.y, ex.y))


static func _mode(n: Node, key: StringName, p: float, s: float, d: float, bg: bool) -> StringName:
	if n.has_meta(key):
		return n.get_meta(key)
	if p <= EDGE and p + s >= d - EDGE:
		return &"stretch" if bg else &"center"
	if p + s >= d - EDGE and p > EDGE:
		return &"end"
	if p <= EDGE:
		return &"start"
	return &"center"


## Tło / panel / kontener – można rozciągnąć (rysuje się po swoim rozmiarze albo układa dzieci). Zwykła warstwa
## (Control ze skryptem rysującym w układzie projektu, np. krawędzie drzewka) – nie: przesuwa się jako całość.
static func _stretchable(c: Control) -> bool:
	return c is ColorRect or c is TextureRect or c is NinePatchRect or c is Panel or c is PanelContainer \
		or c is Container


## `center` – proporcjonalnie do położenia środka elementu w projekcie (środek ekranu +½, przy dole prawie +1):
## sąsiednie elementy przesuwają się prawie tak samo, więc się nie nachodzą.
static func _axis_pos(mode: StringName, p: float, s: float, d: float, e: float) -> float:
	match mode:
		&"end":
			return p + e
		&"center":
			return p + roundf(e * clampf((p + s * 0.5) / d, 0.0, 1.0))
	return p
