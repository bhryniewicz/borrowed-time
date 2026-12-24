# BonusTitle – słowo ułożone z atlasu liter Grenze Gotisch (bonus_glyphs, art/v3/gen_bonus_title.py; 3 warstwy na
# glif: back, inner, face), prosto (FLAT) albo na łuku.
# Napis nazwy bonusu przy wejściu (BonusStampEntry). Pozycja i obrót każdej litery
# liczone z szerokości FAKTYCZNEGO tekstu (EN/PL).
class_name BonusTitle
extends RefCounted

const META_JSON := "res://assets/ui/bonus_entry/bonus_glyphs.json"
const ATLAS := &"bonus_glyphs"
const FLAT := 0.0  # promień: bez łuku, litery prosto w jednej linii
const CAP_EM := 0.63  # wersalik Grenze w em

static var _meta: Dictionary = {}

var atlas: Texture2D
var width := 0.0  # długość słowa (px)
var _r := 0.0  # promień łuku („uśmiech” – środek okręgu nad napisem)
var _anchor := Vector2.ZERO
## litery: [Transform2D (względem zaczepu), Rect2 warstwy 0 w atlasie, krok warstwy, przesunięcie pudełka]
var _glyphs: Array = []


static func _data() -> Dictionary:
	if _meta.is_empty() and FileAccess.file_exists(META_JSON):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(META_JSON))
		if d is Dictionary:
			_meta = d
	return _meta


## Układa `text` krojem `px` na łuku o promieniu `radius` (FLAT – prosto); dłuższe niż `max_w` dostaje mniejszy krój.
func build(text: String, px: float, radius: float, max_w: float) -> void:
	atlas = UiAssets.texture(ATLAS)
	_r = radius
	_layout(text, px)
	if width > max_w:
		_layout(text, floorf(px * max_w / width))


func _layout(text: String, px: float) -> void:
	var m := _data()
	var gl: Dictionary = m.get("glyphs", {})
	var kern: Dictionary = m.get("kern", {})
	var fs := float(m.get("font_size", 100))
	var k := px / fs
	var track := px * 0.02
	var adv: Array[float] = []
	var pre: Array[float] = []
	width = -track
	for i in text.length():
		var g: Dictionary = gl.get(text[i], gl.get(" ", {"adv": fs * 0.3}))
		pre.append(float(kern.get(text[i - 1] + text[i], 0.0)) * k if i > 0 else 0.0)
		adv.append(float(g["adv"]) * k + track)
		width += adv[i] + pre[i]
	_anchor = Vector2(0, -px * CAP_EM * 0.5)  # środek wersalika w połowie słowa
	_glyphs.clear()
	var s := -width * 0.5
	for i in text.length():
		s += pre[i]
		var g: Dictionary = gl.get(text[i], {})
		if not g.is_empty() and float((g["rect"] as Array)[2]) > 0.0:
			var r: Array = g["rect"]
			var off: Array = g["off"]
			var at := Vector2(s, 0.0) if _r == FLAT else Vector2(_r * sin(s / _r), _r * cos(s / _r) - _r)
			var rot := 0.0 if _r == FLAT else -(s + adv[i] * 0.5) / _r
			_glyphs.append([Transform2D(rot, Vector2(k, k), 0.0, at - _anchor),
				Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3])), float(g["step"]),
				Vector2(float(off[0]), float(off[1]))])
		s += adv[i]


## Rysuje słowo w `ci`: środek w `at`, skala `sc`, kolor `mod`.
func draw(ci: CanvasItem, at: Vector2, sc: Vector2, mod: Color) -> void:
	if atlas == null or mod.a <= 0.0:
		return
	var base := Transform2D(0.0, sc, 0.0, at)
	for layer in 3:  # back, inner, face – cały napis warstwa po warstwie
		for g: Array in _glyphs:
			var r: Rect2 = g[1]
			ci.draw_set_transform_matrix(base * (g[0] as Transform2D))
			ci.draw_texture_rect_region(atlas, Rect2(g[3] as Vector2, r.size),
				Rect2(r.position + Vector2(float(g[2]) * layer, 0.0), r.size), mod)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
