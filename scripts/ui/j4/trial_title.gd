# TrialTitle – przełącznik układu planszy „OSTATECZNA PRÓBA” (Grafik, 21.12.2026; autor: „6 wariantów – każdy na
# filmiku, zobaczyć z całością gry”). Warianty z arkusza makiet art/v3/makiety/uklad_grenze.py:
#   inter   – dzisiejsza plansza (części v6 InterDisplay, kadr przechylony) – DOMYŚLNY, nic się nie zmienia;
#   a       – kadr prosto (×1,16), „OSTATECZNA” na dolnej listwie ramy, „PRÓBA” łukiem R1200, Grenze Gotisch Black;
#   a_shear – jak a, litery pochylone 8° (osobny atlas `_sh`);
#   a2      – jak a, łuk R900 i większa „PRÓBA”;
#   c1      – kadr prosto (×1,08), napis po przekątnej −8° z perspektywą (litery rosną w prawo);
#   t       – dzisiejszy układ (kadr przechylony, napis −5° na miejscach części v6), krój Grenze.
# Wybór: statyczne `ReelBonusBanner.layout_id` (sondy: argument `--trial-layout=<id>`). Animacje wejścia/wyjścia
# banera bez zmian – zmienia się tylko docelowy układ kadru i krój/położenie liter.
# Litery z atlasu assets/ui/trial_grenze/ (art/v3/gen_trial_grenze.py; 3 warstwy na glif: back, inner, face).
# Pozycja/obrót/skala każdej litery liczone ze ścieżki (łuk albo prosta) i szerokości FAKTYCZNEGO tekstu (EN/PL).
# Współrzędne układów w px ekranu względem punktu C banera (środek pola, y 470) – z makiety (pole 1400 px, C = 700).
class_name TrialTitle
extends RefCounted

const META_JSON := "res://assets/ui/trial_grenze/glyphs.json"
const ID_GLYPHS := "trial_grenze_glyphs_%s"
const IDS := ["inter", "a", "a_shear", "a2", "c1", "t"]
## układy: frame – null (kadr jak dziś: PANEL_QUAD) albo [środek względem C, skala ramy 642×402] (kadr prosto);
## big/small – styl atlasu, rozmiar kroju (px; [od, do] – perspektywa), rozstaw (px przy 100), ścieżka linii bazowej:
## arc = (x, y środka linii bazowej, R) – „uśmiech” (środek okręgu nad napisem), line = (x, y środka linii bazowej, °),
## normal – przesunięcie po normalnej (px, w górę)
const LAYOUTS := {
	# a / a_shear / a2: makieta A przesunięta w górę (kadr ×1,10 zamiast ×1,16, odstęp nadtytułu od „PRÓBY” 70 px
	# zamiast 103) – „PRÓBA” kończy się nad dymkiem demona (y ≈ 815); łuki współśrodkowe
	"a": {"frame": [Vector2(0, -190), 1.10],
		"big": {"style": "big", "size": [267, 267], "track": 2.0, "arc": Vector3(0, 276, 1200)},
		"small": {"style": "small", "size": [70, 70], "track": 7.0, "arc": Vector3(0, 38, 962)}},
	"a_shear": {"frame": [Vector2(0, -190), 1.10],
		"big": {"style": "big_sh", "size": [267, 267], "track": 2.0, "arc": Vector3(0, 276, 1200)},
		"small": {"style": "small_sh", "size": [70, 70], "track": 7.0, "arc": Vector3(0, 38, 962)}},
	"a2": {"frame": [Vector2(0, -190), 1.10],
		"big": {"style": "big", "size": [311, 311], "track": 2.0, "arc": Vector3(0, 294, 900)},
		"small": {"style": "small", "size": [70, 70], "track": 7.0, "arc": Vector3(0, 38, 644)}},
	"c1": {"frame": [Vector2(0, -140), 1.08],
		"big": {"style": "big", "size": [178, 251], "track": 3.0, "line": Vector3(-1, 196, -8)},
		"small": {"style": "small", "size": [67, 79], "track": 7.0, "line": Vector3(-126, 16, -8)}},
	# t: miejsca części v6 (BIG_OFF / SMALL_OFF, −5°); nadtytuł 30 px wyżej, „PRÓBA” 12 px niżej – inaczej
	# „OSTATECZNA” zakrywa akcent „Ó” (gotyk ma wyższe akcenty niż Inter)
	"t": {"frame": null,
		"big": {"style": "big", "size": [210, 210], "track": 2.0, "line": Vector3(6, 295, -5)},
		"small": {"style": "small", "size": [86, 86], "track": 6.0, "line": Vector3(2, 99, -5)}},
}
const CAP_EM := 0.63  # wersalik Grenze w em

static var _meta: Dictionary = {}


static func is_glyph(id: String) -> bool:
	return LAYOUTS.has(id) and available(id)


static func available(id: String) -> bool:
	var l: Dictionary = LAYOUTS.get(id, {})
	if l.is_empty():
		return false
	for w: String in ["big", "small"]:
		var st: String = (l[w] as Dictionary)["style"]
		if not UiAssets.has_file(StringName(ID_GLYPHS % st)) or _meta_of(st).is_empty():
			return false
	return true


static func _meta_of(style: String) -> Dictionary:
	if _meta.is_empty() and FileAccess.file_exists(META_JSON):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(META_JSON))
		if d is Dictionary:
			_meta = d
	return _meta.get(style, {})


## Słowo ułożone na ścieżce: litery względem zaczepu (środek wersalika w połowie słowa).
class Word:
	var atlas: Texture2D
	var anchor := Vector2.ZERO  # względem C
	var size := Vector2.ZERO  # przybliżony prostokąt słowa (px)
	var cap := 0.0  # wysokość wersalika w środku słowa (px)
	## litery: [Transform2D (względem zaczepu), Rect2 warstwy 0 w atlasie, krok warstwy, przesunięcie pudełka]
	var glyphs: Array = []
	var _spec: Dictionary = {}

	func build(text: String, spec: Dictionary) -> void:
		_spec = spec
		var st: String = spec["style"]
		var m := TrialTitle._meta_of(st)
		atlas = UiAssets.texture(StringName(TrialTitle.ID_GLYPHS % st))
		glyphs = []
		var gl: Dictionary = m.get("glyphs", {})
		var kern: Dictionary = m.get("kern", {})
		var fs := float(m.get("font_size", 100))
		var sz: Array = spec["size"]
		var trk: float = spec["track"]
		var n := text.length()
		# rozmiary liter (perspektywa), zaliczki, kerning – w px ekranu
		var szs: Array[float] = []
		var adv: Array[float] = []
		var pre: Array[float] = []
		for i in n:
			var ls := roundf(float(sz[0]) + (float(sz[1]) - float(sz[0])) * (float(i) / maxf(1.0, float(n - 1))))
			szs.append(ls)
			var ch := text[i]
			var g: Dictionary = gl.get(ch, gl.get(" ", {"adv": fs * 0.3}))
			pre.append(float(kern.get(text[i - 1] + ch, 0.0)) * ls / fs if i > 0 else 0.0)
			adv.append(float(g["adv"]) * ls / fs + trk * ls / 100.0)
		var total := 0.0
		for i in n:
			total += adv[i] + pre[i]
		total -= trk * szs[n - 1] / 100.0 if n > 0 else 0.0
		var smid := 0.5 * (float(sz[0]) + float(sz[1]))
		cap = smid * TrialTitle.CAP_EM
		anchor = _at(0.0) + _normal(0.0) * cap * 0.5
		size = Vector2(total, cap * 1.6)
		var s := -total * 0.5
		for i in n:
			s += pre[i]
			var ch := text[i]
			var g: Dictionary = gl.get(ch, {})
			var a := _ang(s + adv[i] * 0.5)
			if not g.is_empty() and float((g["rect"] as Array)[2]) > 0.0:
				var r: Array = g["rect"]
				var off: Array = g["off"]
				var k := szs[i] / fs
				glyphs.append([Transform2D(a, Vector2(k, k), 0.0, _at(s) - anchor),
					Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3])), float(g["step"]),
					Vector2(float(off[0]), float(off[1]))])
			s += adv[i]

	## Punkt linii bazowej po długości łuku `s` od środka słowa.
	func _at(s: float) -> Vector2:
		if _spec.has("arc"):
			var v: Vector3 = _spec["arc"]
			var th := s / v.z
			return Vector2(v.x + v.z * sin(th), v.y - v.z + v.z * cos(th))
		var l: Vector3 = _spec["line"]
		return Vector2(l.x, l.y) + Vector2.from_angle(deg_to_rad(l.z)) * s

	func _ang(s: float) -> float:
		if _spec.has("arc"):
			var v: Vector3 = _spec["arc"]
			return -s / v.z
		return deg_to_rad((_spec["line"] as Vector3).z)

	## Normalna „w górę” w punkcie `s`.
	func _normal(s: float) -> Vector2:
		var a := _ang(s)
		return Vector2(sin(a), -cos(a))

	## Punkt linii bazowej pod poziomym przesunięciem `dx` od środka (względem zaczepu) – krople z liter.
	func base_at(dx: float) -> Vector2:
		return _at(dx) - anchor

	## Rysuje warstwy `layers` (0 back, 1 inner, 2 face) w `ci`: zaczep w `at`, skala `sc`, kolor `mod`.
	func draw(ci: CanvasItem, at: Vector2, sc: Vector2, mod: Color, layers: Array = [0, 1, 2]) -> void:
		if atlas == null or mod.a <= 0.0 or sc.x == 0.0 or sc.y == 0.0:
			return
		var base := Transform2D(0.0, sc, 0.0, at)
		for k: int in layers:
			for g: Array in glyphs:
				var r: Rect2 = g[1]
				ci.draw_set_transform_matrix(base * (g[0] as Transform2D))
				ci.draw_texture_rect_region(atlas, Rect2(g[3] as Vector2, r.size),
					Rect2(r.position + Vector2(float(g[2]) * k, 0.0), r.size), mod)
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
