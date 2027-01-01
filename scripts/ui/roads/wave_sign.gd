# Okienka zapowiedzi przy drzwiach drogi (27.12.2026; 01.01.2027 prośba autora: same grafiki, bez liczb): kto tędy
# przyjdzie – każdy rodzaj stwora w osobnym okienku, boss pierwszy i w czerwonej ramce, powyżej MAX trzy kropki.
# W walce okienka maleją, gasną i zostają tylko rodzaje, które jeszcze nie weszły. Dane: wpis
# `run.phase.incoming.paths[]`. Grafiki: wycinki figur `wave_window_<rodzaj>`, boss `icons_waves_*` (data/assets.json).
extends Control

const LOOK := preload("res://scripts/ui/creature_look.gd")
const CELL := Vector2(56, 52)
const SMALL_K := 0.7
const MAX := 5
const PAD := Vector4(5, 5, 5, 5)
const GAP := 4
const DOT := 5.0
const ARM := 3.0  # wspornik między tabliczką a drzwiami
const EDGE := Vector2(20, 16)  # od brzegów pola
## Miejsca w px pola 1401×1080: róg tabliczki i w którą stronę rośnie. Obok bramy albo klapy, przy bramie bocznej nad
## nią; poza gniazdami i obchodem we wszystkich układach (geometria: test_wave_signs.gd, test_layouts_view.gd).
const SPOTS := {
	"nw": [Vector2(232, 222), Vector2(1, -1)], "n": [Vector2(780, 222), Vector2(1, -1)],
	"n1": [Vector2(332, 222), Vector2(-1, -1)], "n2": [Vector2(1078, 222), Vector2(1, -1)],
	"ne": [Vector2(1170, 222), Vector2(-1, -1)], "e": [Vector2(1385, 366), Vector2(-1, -1)],
	"w": [Vector2(20, 318), Vector2(1, -1)], "w_edge": [Vector2(20, 348), Vector2(1, -1)],
	"s1": [Vector2(650, 906), Vector2(1, 1)], "s2": [Vector2(930, 906), Vector2(1, 1)]}
const SIDES: Array[String] = ["e", "w", "w_edge"]
const CORNERS: Array[String] = ["n1", "n2"]

var path_id := ""
var _door := Rect2()  # obrys drzwi, px pola
var _k := 1.0
var _box: PanelContainer
var _sig := ""
var _small := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `door` – obrys drzwi w px pola, `k` – skala pola względem projektu 1080 px.
func setup(id: String, door: Rect2, k: float) -> void:
	path_id = id
	_door = door
	_k = k


## Wpis wejścia z `incoming` ({} – nikt tędy nie idzie), `boss` – "" / mini / main.
func sync(entry: Dictionary, boss: String, now: bool) -> void:
	visible = not entry.is_empty()
	if not visible:
		return
	var kinds := (entry["kinds"] as Array).map(func(k: Dictionary) -> String: return str(k["weight"]))
	var sig := "%s|%s|%s|%s" % [kinds, boss, now, TranslationServer.get_locale()]
	if sig == _sig:
		return
	_sig = sig
	_small = now
	_build(kinds, boss)


## Obrys tabliczki w px pola.
func rect() -> Rect2:
	return Rect2(_box.position, _box.size) if _box != null else Rect2()


func _build(kinds: Array, boss: String) -> void:
	if _box != null:
		_box.free()
	_box = SchemBits.box(Pal.VOID_2, 2, PAD, Pal.ALARM if boss != "" else Pal.FLESH)
	modulate = Pal.FLESH if _small else Color.WHITE
	var list := UiBits.vbox(GAP)
	_box.add_child(list)
	var cells: Array[Control] = []
	if boss != "":
		var id := StringName("icons_waves_%s_next" % ("miniboss" if boss == "mini" else "boss"))
		cells.append(_window(id, tr("UI_BOSS_%s_NAME" % boss.to_upper()), false))
	for w: String in kinds:
		cells.append(_window(StringName("wave_window_%s" % w), tr("WEIGHT_%s" % w.to_upper()), true))
	if cells.size() > MAX:
		for c: Control in cells.slice(MAX):
			c.free()
		cells.resize(MAX)
		cells.append(_more())
	var in_row := _in_row(cells.size())
	for i in cells.size():
		if i % in_row == 0:
			var row := UiBits.hbox(GAP)
			row.alignment = BoxContainer.ALIGNMENT_BEGIN
			list.add_child(row)
		list.get_child(-1).add_child(cells[i])
	add_child(_box)
	_box.reset_size()
	var spot: Array = SPOTS[path_id]
	var at := (spot[0] as Vector2) * _k - _box.size * (Vector2.ONE - (spot[1] as Vector2)) * 0.5
	_box.position = at.clamp(EDGE, get_parent_control().size - EDGE - _box.size).round()
	queue_redraw()


## Nad bramą boczną i między bramą a rogiem sali jest wąsko: dwa rzędy; gdzie indziej jeden.
func _in_row(n: int) -> int:
	if n <= 3 or path_id not in SIDES and (path_id not in CORNERS or n == 4):
		return maxi(1, n)
	return 2 if n == 4 else 3


## Okienko: figura stwora za ciemną ramką; nazwa w dymku.
func _window(id: StringName, title: String, creature: bool) -> Control:
	var px := (CELL * (SMALL_K if _small else 1.0)).round()
	var pane := SchemBits.box(Pal.ASH_LIGHT if creature else Pal.SCAB_DARK, 1, Vector4.ZERO, Pal.VOID)
	pane.custom_minimum_size = px
	pane.mouse_filter = Control.MOUSE_FILTER_PASS
	pane.tooltip_text = title
	pane.clip_contents = true
	var art := TextureRect.new()
	art.texture = UiAssets.texture(id)
	UiAssets.apply_filter(art, id)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if creature:
		art.material = LOOK.material()
	pane.add_child(art)
	return pane


## Wielokropek: rodzajów jest więcej.
func _more() -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.custom_minimum_size = Vector2(DOT * 5.0, CELL.y * (SMALL_K if _small else 1.0)).round()
	c.draw.connect(func() -> void:
		for i in 3:
			c.draw_rect(Rect2(Vector2(i * DOT * 2.0, roundf((c.size.y - DOT) * 0.5)), Vector2.ONE * DOT), Pal.BONE))
	return c


func _draw() -> void:
	if _box == null:
		return
	var r := rect()
	if _door.has_area():
		var mid := (r.position.max(_door.position) + r.end.min(_door.end)) * 0.5  # wspólny pas tabliczki i drzwi
		var from := mid.clamp(r.position, r.end).round()
		var to := mid.clamp(_door.position, _door.end).round()
		draw_line(from, to, Pal.VOID, ARM + 4.0)
		draw_line(from, to, Pal.FLESH, ARM)
	draw_rect(r.grow(1.0), Pal.VOID)
