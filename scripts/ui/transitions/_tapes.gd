# Taśmy przejść (25.12.2026): grafiki po id z data/assets.json, wczytane w tle i oddane po użyciu (razem ok. 100 MB,
# dlatego nie przez pamięć UiAssets). Rysowanie klatki: pozycja = lewy górny róg, skala z `display_scale`.
extends RefCounted

var tint := Color.WHITE  # barwa i alfa kolejnych rysunków
var _ids: Array[StringName] = []
var _tex: Dictionary = {}
var _asked := false


func _init(ids: Array[StringName]) -> void:
	_ids = ids


## Wczytywanie w wątku, z wyprzedzeniem.
func prepare() -> void:
	if _asked:
		return
	_asked = true
	for id in _ids:
		if ResourceLoader.exists(_path(id)):
			ResourceLoader.load_threaded_request(_path(id))


func release() -> void:
	take()  # niedokończone wczytywanie trzeba odebrać
	_tex.clear()
	_asked = false


## Zwolnienie z `_exit_tree`: dopiero po zamknięciu sceny. Czekający load_threaded_get opróżnia kolejkę wywołań
## odroczonych, a te (np. ReelBonusPrize._attach) dokładałyby węzły do sceny w trakcie jej rozbierania.
## Wyjście z gry: kolejka już nie ruszy, dlatego właściciel woła release() wcześniej, na `quit_requested`.
func release_later() -> void:
	var me := self  # wywołanie odroczone musi trzymać obiekt – właściciel zaraz znika
	(func() -> void: me.release()).call_deferred()


## Wszystkie tekstury gotowe (czeka na resztę wczytywania).
func take() -> void:
	if not _asked:
		return
	for id in _ids:
		if not _tex.has(id) and ResourceLoader.exists(_path(id)):
			_tex[id] = ResourceLoader.load_threaded_get(_path(id)) as Texture2D


func texture(id: StringName) -> Texture2D:
	return _tex.get(id)


func size_of(id: StringName) -> Vector2:
	return Vector2(UiAssets.frame_size(id)) * UiAssets.display_scale(id)


func frames(id: StringName) -> int:
	return maxi(1, int(UiAssets.entry(id).get("frames", 1)))


func fps(id: StringName) -> float:
	return float(UiAssets.entry(id).get("fps", 0.0))


## Klatka `f` w `at`; `flip` (-1 = odbicie w osi).
func draw(ci: CanvasItem, id: StringName, at: Vector2, f := 0, flip := Vector2.ONE) -> void:
	var t: Texture2D = _tex.get(id)
	if t == null:
		return
	var src := Vector2(UiAssets.frame_size(id))
	var k := UiAssets.display_scale(id)
	var reg := Rect2(Vector2(src.x * clampi(f, 0, frames(id) - 1), 0), src)
	ci.draw_texture_rect_region(t, Rect2(at.round(), src * k * flip), reg, tint)


## Kafel pionowy przewinięty o `scroll` px w górę, na wysokość `height`.
func tile_y(ci: CanvasItem, id: StringName, x: float, scroll: float, height: float, mirror := false) -> void:
	var step := size_of(id).y
	var y := -fposmod(scroll, step)
	while y < height:
		draw(ci, id, Vector2(x, y), 0, Vector2(-1, 1) if mirror else Vector2.ONE)
		y += step


func _path(id: StringName) -> String:
	return "res://" + str(UiAssets.entry(id).get("file", ""))
