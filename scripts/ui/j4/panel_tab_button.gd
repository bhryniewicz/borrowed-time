# PanelTabButton – zakładka prawego panelu v6 = KAMIENNA TABLICZKA we wnęce pod licznikami (24.12.2026, autor:
# „kamienne tabliczki… zintegrować w nasz dzisiejszy layout, trochę rozsunąć kolumny”; wcześniej ikony w trzech łukach).
# Płyta, wnęka z gzymsem i kolumnami oraz ikony spoczynku: art/v3/gen_side_panel_tabs.py z pikseli samej ramy (kafel
# bębna, belka, kolumna). Arkusz `panel_tab_stones`: kolumny = zakładki, wiersze = ROW_*; położenie płyty i środek ikony
# z side-panel-slots.json (`_tab_stone`, `_tab_icon_c`).
# Stany: spoczynek (wypukła, ikona `_stone` – szara z jaśniejszym brzegiem), najechana / fokus (o ton jaśniejsza, wyżej
# o LIFT, ikona `_lit`), wciśnięta (SINK w głąb muru, bez boku), OTWARTA (`active`: zostaje wciśnięta; krawędź, pasek
# w rowku i ikona w kolorze zakładki – TabSignal `open`, nieruchoma), CZEKA (`fresh`: zwykła płyta i szara, poruszająca
# się ikona + pulsujący czerwony kamień w rogu – autor 24.12.2026: ma nie wyglądać jak otwarta), zablokowana (ciemny
# kamień, ikona `_off`). Otwarta wygrywa z sygnałem.
# `dimmed` (otwarta jest inna zakładka) – sam stan, wygląd jak w spoczynku: otwartą odróżnia wciśnięcie i kolor.
# Alembik z `marked` – ikona `_ready` (iskry przy butelce). Bez napisu i dymka (autor 18–19.12.2026; `text` zostaje
# przezroczysty dla testów i czytników). „Ogranicz ruch” – bez unoszenia i zapadania, zmienia się tylko kamień.
class_name PanelTabButton
extends Button

const ICON_SIZE := Vector2i(64, 72)  # rozmiar pliku ikony (placeholder, gdy brak)
const STONES := &"panel_tab_stones"
const ROW_IDLE := 0
const ROW_HOVER := 1
const ROW_DOWN := 2
const ROW_OFF := 3
const LIFT := 1.0  # płyta siedzi w murze – najechana ledwie się wysuwa
const SINK := 2.0
const EDGE_W := 2.0  # barwna krawędź otwartej tabliczki
const BAR_GLOW: Array[Vector2] = [Vector2(6, 0.10), Vector2(3, 0.16)]  # poświata paska: [px, krycie]
## znacznik „czeka coś nowego”: arkusz klatek w prawym górnym rogu płyty, żar tam i z powrotem co STUD_STEP_S
const STUD := &"panel_tab_stud"
const STUD_SIZE := Vector2(18, 18)
const STUD_IN := Vector2(12, 12)  # środek znacznika od rogu lica
const STUD_LOOP: Array[int] = [0, 1, 2, 2, 1, 0]
const STUD_STEP_S := 0.2
const STUD_GLOW: Array[float] = [0.0, 0.10, 0.20]  # poświata (krycie) dla klatki
## zakładka, która przy `marked` pokazuje wariant `_ready`
const READY_TABS: Array[StringName] = [&"alembic"]

var tab: StringName = &""
## pole przycisku w jego układzie (dla sond) – ustawia setup
var arch := Rect2()
## coś gotowego (READY_TABS: ikona `_ready`)
var marked := false:
	set(v):
		if marked != v:
			marked = v
			queue_redraw()

## otwarta zakładka – ustawia PanelTabs
var active := false:
	set(v):
		if active != v:
			active = v
			queue_redraw()
## w zakładce czeka coś nowego (znacznik w rogu, ikona się rusza) – ustawia PanelTabs
var fresh := false:
	set(v):
		if fresh != v:
			fresh = v
			queue_redraw()
## inna zakładka otwarta
var dimmed := false

var _signal: TabSignal  # ikona, gdy `fresh` albo otwarta
var _icon_c := Vector2()  # środek ikony w układzie przycisku
var _col := 0  # kolumna arkusza tabliczek
var _stone: Texture2D
var _stud: Control  # znacznik – nad ikoną, własne odświeżanie
var _stud_frame := -1
var _stud_t := 0.0


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var empty := StyleBoxEmpty.new()
	for st: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(st, empty)
	for c: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color",
			&"font_disabled_color", &"font_focus_color"]:
		add_theme_color_override(c, Color(Pal.VOID, 0.0))
	tooltip_text = ""
	for sig: Signal in [mouse_entered, mouse_exited, button_down, button_up]:
		sig.connect(queue_redraw)
	_signal = TabSignal.new()
	add_child(_signal)
	_stud = Control.new()
	_stud.name = "Stud"
	_stud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stud.visible = false
	_stud.draw.connect(_draw_stud)
	add_child(_stud)


## Środek ikony (układ przycisku) – cel lotu zdobyczy.
func icon_center() -> Vector2:
	return _icon_c


## Zdobycz wpadła do zakładki: ikona podskakuje i od razu zaczyna świecić (także przy chwilowo zablokowanej).
func announce() -> void:
	fresh = true
	_signal.hop()
	queue_redraw()


## `id` – zakładka (ikona), `key` – klucz nazwy, `rect` – pole klikania w układzie rodzica.
func setup(id: StringName, key: String, rect: Rect2) -> void:
	tab = id
	_signal.tab = id
	name = "Tab_%s" % String(id)
	position = rect.position
	size = rect.size
	arch = Rect2(Vector2.ZERO, rect.size)
	_icon_c = arch.get_center()
	for i in PanelTabs.TABS.size():
		if PanelTabs.TABS[i][0] != id:
			continue
		_col = i
		var c: Variant = (SidePanelSlots.meta("_tab_icon_c", {}) as Dictionary).get(str(PanelTabs.TABS[i][3]), null)
		if c is Array:
			_icon_c = Vector2(float(c[0]), float(c[1])) - position
	_stone = UiAssets.texture(STONES)
	text = tr(key)
	queue_redraw()


func _draw() -> void:
	var mode := get_draw_mode()
	var pressed_now := mode == DRAW_PRESSED or mode == DRAW_HOVER_PRESSED
	var over := not disabled and (mode != DRAW_NORMAL or has_focus())
	var open := active and not disabled
	var row := ROW_IDLE
	if disabled:
		row = ROW_OFF
	elif open or pressed_now:
		row = ROW_DOWN
	elif over:
		row = ROW_HOVER
	var dy := 0.0
	if not Settings.reduce_motion:
		dy = SINK if row == ROW_DOWN else (-LIFT if row == ROW_HOVER else 0.0)
	_draw_stone(row, dy, open)
	var news := fresh and not disabled and not open
	_stud.visible = news
	_stud.position = stud_center() + Vector2(0, dy)
	var sig := news or open or _signal.hopping()
	var tinted := open or _signal.hopping()
	var icon := icon_id(over)
	if tinted:  # sygnał barwi zwykłą ikonę
		icon = StringName(String(icon).trim_suffix("_stone").trim_suffix("_off"))
	var tex := UiAssets.texture(icon, ICON_SIZE)
	var o := (_icon_c - tex.get_size() * 0.5 + Vector2(0, dy)).round()
	if sig:
		_signal.place(tex, o, open and not _signal.hopping(), not tinted)
	else:
		_signal.visible = false
		draw_texture(tex, o)


func _process(delta: float) -> void:
	if not _stud.visible:
		return
	_stud_t += delta
	var f: int = STUD_LOOP.max() if Settings.reduce_motion else STUD_LOOP[int(_stud_t / STUD_STEP_S) % STUD_LOOP.size()]
	if f != _stud_frame:
		_stud_frame = f
		_stud.queue_redraw()


## Środek znacznika „czeka coś nowego” (układ przycisku).
func stud_center() -> Vector2:
	var m := SidePanelSlots.meta("_tab_stone", {}) as Dictionary
	if m.is_empty():
		return Vector2(size.x - STUD_IN.x, STUD_IN.y)
	var f: Array = m["face"]
	return Vector2(_icon_c.x - float(m["icon_x"]) + float(f[0]) + float(f[2]) - STUD_IN.x,
		float(m["y"]) - position.y + float(f[1]) + STUD_IN.y)


func _draw_stud() -> void:
	var f := maxi(0, _stud_frame)
	var r := Rect2(-STUD_SIZE * 0.5, STUD_SIZE)
	for g: float in [4.0, 2.0]:  # poświata schodkami, róg ścięty jak na siatce pikseli
		var a := STUD_GLOW[f] * (0.6 if g > 2.0 else 1.0)
		if a > 0.0:
			var c := Color(Pal.ALARM, a)
			var side := Vector2(4.0 + g, r.size.y - 8.0)
			_stud.draw_rect(Rect2(r.position + Vector2(4, -g), Vector2(r.size.x - 8.0, r.size.y + g * 2.0)), c)
			_stud.draw_rect(Rect2(r.position + Vector2(-g, 4), side), c)
			_stud.draw_rect(Rect2(r.end.x - 4.0, r.position.y + 4.0, side.x, side.y), c)
	_stud.draw_texture_rect_region(UiAssets.texture(STUD, Vector2i(54, 18)), r,
		Rect2(Vector2(f * STUD_SIZE.x, 0), STUD_SIZE))


func _draw_stone(row: int, dy: float, open: bool) -> void:
	var m := SidePanelSlots.meta("_tab_stone", {}) as Dictionary
	if _stone == null or m.is_empty():
		return
	var cell := Vector2(float(m["cell"][0]), float(m["cell"][1]))
	var at := Vector2(_icon_c.x - float(m["icon_x"]), float(m["y"]) - position.y + dy)
	draw_texture_rect_region(_stone, Rect2(at, cell), Rect2(Vector2(_col, row) * cell, cell))
	if not open:
		return
	var col: Color = (TabSignal.KIND[tab] as Array)[2]
	var f: Array = m["face"]  # x, y, szer., wys., ścięcie rogu
	var r := Rect2(at + Vector2(float(f[0]), float(f[1])), Vector2(float(f[2]), float(f[3]))).grow(-EDGE_W)
	var k := float(f[4]) - 1.0
	var a := r.position
	var z := r.end
	draw_polyline(PackedVector2Array([Vector2(a.x + k, a.y), Vector2(z.x - k, a.y), Vector2(z.x, a.y + k),
		Vector2(z.x, z.y - k), Vector2(z.x - k, z.y), Vector2(a.x + k, z.y), Vector2(a.x, z.y - k),
		Vector2(a.x, a.y + k), Vector2(a.x + k, a.y), Vector2(z.x - k, a.y)]), col, EDGE_W)
	var b: Array = m["bar"]
	var bar := Rect2(at + Vector2(float(b[0]), float(b[1])), Vector2(float(b[2]), float(b[3])))
	for g in BAR_GLOW:
		draw_rect(bar.grow(g.x), Color(col, g.y))
	draw_rect(bar, col)


## Id ikony w manifeście dla bieżącego stanu (`lit` – najechany / wciśnięty / fokus);
## otwarta zakładka – zwykła, koloruje ją TabSignal.
func icon_id(lit: bool) -> StringName:
	var base := "panel_tab_%s" % String(tab)
	if disabled:
		return StringName(base + "_off")
	if active:
		return StringName(base)
	if marked and READY_TABS.has(tab):
		base += "_ready"
	return StringName(base + ("_lit" if lit else "_stone"))
