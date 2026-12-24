# ReelSkillTape – klatki taśm wyładowań (`skill_bolt_*` z data/assets.json: `cell`, `cols`, `count`). Taśmy niosą samą
# jasność; barwę daje materiał węzła (skill_bolt.gdshader). Czytane wątkiem i oddawane po pokazie (`tapes` trzyma
# wołający), więc nie przechodzą przez stałą pamięć podręczną UiAssets.
class_name ReelSkillTape
extends RefCounted

## Taśmy „Burzy” (pozostałe umiejętności podają swoje listy: ReelSkillShow.tape_ids()).
const IDS: Array[StringName] = [&"skill_bolt_0", &"skill_bolt_1", &"skill_bolt_2", &"skill_bolt_3", &"skill_bolt_hit",
	&"skill_bolt_arc", &"skill_bolt_jump", &"skill_bolt_crawl", &"skill_bolt_scorch"]


static func path(id: StringName) -> String:
	return "res://" + String(UiAssets.entry(id).get("file", ""))


static func request(ids := IDS) -> void:
	for id in ids:
		if UiAssets.has_file(id):
			ResourceLoader.load_threaded_request(path(id))


static func collect(ids := IDS) -> Dictionary:
	var out := {}
	for id in ids:
		if UiAssets.has_file(id):
			out[id] = ResourceLoader.load_threaded_get(path(id))
	return out


## Biały kafel – prostokąt z UV dla shaderów warstw.
static func white() -> Texture2D:
	var im := Image.create(2, 2, false, Image.FORMAT_L8)
	im.fill(Color(1, 1, 1))
	return ImageTexture.create_from_image(im)


static func draw(ci: CanvasItem, tapes: Dictionary, id: StringName, f: int, at: Vector2, power: float) -> void:
	draw_col(ci, tapes, id, f, at, Color(1, 1, 1, power))


## Klatka `f` lewym górnym rogiem w `at` (układ bieżącego przekształcenia).
static func draw_col(ci: CanvasItem, tapes: Dictionary, id: StringName, f: int, at: Vector2, col: Color) -> void:
	var tex: Texture2D = tapes.get(id)
	if tex == null or col.a <= 0.0:
		return
	var e := UiAssets.entry(id)
	var cs: Array = e["cell"]
	var sz := Vector2(float(cs[0]), float(cs[1]))
	var cols := int(e["cols"])
	ci.draw_texture_rect_region(tex, Rect2(at, sz), Rect2(Vector2(f % cols, f / cols) * sz, sz), col)


## Przeskok `skill_bolt_jump` / `_arc` od `a` do `b`; `fat` – grubość w poprzek względem długości.
static func link(ci: CanvasItem, tapes: Dictionary, id: StringName, f: int, a: Vector2, b: Vector2, power: float,
		fat := 1.0) -> void:
	var e := UiAssets.entry(id)
	var an: Array = e["anchor"]
	var x0 := float(an[0])
	var span := float((e["cell"] as Array)[0]) - x0 - (24.0 if id == &"skill_bolt_arc" else 20.0)
	var k := (b - a).length() / span
	ci.draw_set_transform(a, (b - a).angle(), Vector2(k, k * fat))
	draw(ci, tapes, id, f, Vector2(-x0, -float(an[1])), power)
	ci.draw_set_transform(Vector2.ZERO)
