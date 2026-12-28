# Tabliczka zapowiedzi przy wejściu (27.12.2026): kto nim przyjdzie – ikona rodzaju i liczba, boss sama ikona; kreska
# prowadzi do początku drogi. W walce kurczy się do tych, którzy jeszcze nie weszli. Dane: wpis
# `run.phase.incoming.paths[]`. Ikony: `icons_waves_<rodzaj>_next` / `_now` (data/assets.json).
extends Control

const ICON := 48.0
const ICON_SMALL := 32.0
const PAD := Vector4(8, 5, 8, 5)
const CELL_GAP := 4
const COL_GAP := 9
const LINE := 3.0
const DOT := 7.0
const LINE_IN := 14.0  # koniec kreski od brzegu pola
const ROW := 3  # komórek w rzędzie
const EDGE := Vector2(20, 16)  # od brzegów pola
const FIGHT_UP := Vector2(0, -16)  # w walce nad głowami idących z boku
## Miejsca w px pola 1401×1080: róg tabliczki i w którą stronę rośnie. Na ścianie obok wejścia, nad drogą albo obok
## wyrwy; z boku nad rogiem obchodu i obok gniazda pod ścianą we wszystkich układach (geometria: test_nests_view.gd).
const SPOTS := {
	"nw": [Vector2(247, 222), Vector2(1, -1)], "n": [Vector2(800, 222), Vector2(1, -1)],
	"n1": [Vector2(292, 222), Vector2(-1, -1)], "n2": [Vector2(1152, 222), Vector2(1, -1)],
	"ne": [Vector2(1152, 222), Vector2(-1, -1)], "e": [Vector2(1385, 398), Vector2(-1, -1)],
	"w": [Vector2(20, 398), Vector2(1, -1)], "w_edge": [Vector2(20, 398), Vector2(1, -1)],
	"s1": [Vector2(650, 906), Vector2(1, 1)], "s2": [Vector2(930, 906), Vector2(1, 1)]}
const SIDES: Array[String] = ["e", "w", "w_edge"]

var path_id := ""
var _start := Vector2.ZERO  # początek drogi, px pola
var _k := 1.0
var _box: PanelContainer
var _sig := ""
var _small := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `start` – początek drogi w px pola, `k` – skala pola względem projektu 1080 px.
func setup(id: String, start: Vector2, k: float) -> void:
	path_id = id
	_start = start
	_k = k


## Wpis wejścia z `incoming` ({} – nikt tędy nie idzie), `boss` – "" / mini / main.
func sync(entry: Dictionary, boss: String, now: bool) -> void:
	visible = not entry.is_empty()
	if not visible:
		return
	var sig := "%s|%s|%s|%s" % [entry["kinds"], boss, now, TranslationServer.get_locale()]
	if sig == _sig:
		return
	_sig = sig
	_small = now
	_build(entry["kinds"], boss)


## Obrys tabliczki w px pola.
func rect() -> Rect2:
	return Rect2(_box.position, _box.size) if _box != null else Rect2()


func _build(kinds: Array, boss: String) -> void:
	if _box != null:
		_box.free()
	_box = SchemBits.box(Pal.VOID_2, 3, PAD, Pal.ALARM if boss != "" else Pal.FLESH)
	var list := UiBits.vbox(2)
	_box.add_child(list)
	var cells: Array[Control] = []
	if boss != "":
		cells.append(_cell("miniboss" if boss == "mini" else "boss", 0, tr("UI_BOSS_%s_NAME" % boss.to_upper())))
	for k: Dictionary in kinds:
		var w := str(k["weight"])
		cells.append(_cell(w, int(k["count"]), tr("WEIGHT_%s" % w.to_upper())))
	var in_row := _in_row(cells.size())
	for i in cells.size():
		if i % in_row == 0:
			var row := UiBits.hbox(COL_GAP)
			row.alignment = BoxContainer.ALIGNMENT_BEGIN
			list.add_child(row)
		list.get_child(-1).add_child(cells[i])
	add_child(_box)
	_box.reset_size()
	var spot: Array = SPOTS[path_id]
	var corner := (spot[0] as Vector2) + (FIGHT_UP if _small and path_id in SIDES else Vector2.ZERO)
	var at := corner * _k - _box.size * (Vector2.ONE - (spot[1] as Vector2)) * 0.5
	_box.position = at.clamp(EDGE, get_parent_control().size - EDGE - _box.size).round()
	queue_redraw()


## Cztery mieszczą się w jednym rzędzie (z boku dwa na dwa); na dole miejsca jest na wszystkie.
func _in_row(n: int) -> int:
	if path_id.begins_with("s"):
		return maxi(1, n)
	if path_id in SIDES:
		return 2 if n == ROW + 1 else ROW
	return ROW + 1 if n == ROW + 1 or n > 2 * ROW else ROW


## Komórka: ikona i liczba; `n` = 0 – sama ikona (boss).
func _cell(kind: String, n: int, title: String) -> Control:
	var row := UiBits.hbox(CELL_GAP)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var id := StringName("icons_waves_%s_%s" % [kind, "now" if _small else "next"])
	var px := ICON_SMALL if _small else ICON
	var icon := TextureRect.new()
	icon.texture = UiAssets.texture(id)
	UiAssets.apply_filter(icon, id)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(px, px)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	row.tooltip_text = title
	if n > 0:
		row.add_child(UiBits.label(str(n), &"LabelTitle", Pal.BONE))
		row.tooltip_text = tr("UI_ROAD_WAITING_FMT" if _small else "UI_ROAD_KIND_FMT").format({"name": title, "n": n})
	return row


func _draw() -> void:
	if _box == null or _small:
		return
	var r := rect()
	var to := _start.clamp(Vector2(LINE_IN, 0.0), Vector2(get_parent_control().size.x - LINE_IN, INF))
	var from := to.clamp(r.position + Vector2.ONE * DOT, r.end - Vector2.ONE * DOT)
	draw_line(from, to, Pal.VOID, LINE + 4.0)
	draw_circle(to, DOT + 2.0, Pal.VOID)
	draw_line(from, to, Pal.FLESH, LINE)
	draw_circle(to, DOT, Pal.BONE)
