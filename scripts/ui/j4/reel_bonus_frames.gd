# ReelBonusFrames – taśmy maszyny bonusowej (przemiana, komunikat, nagrody) po id wpisu z data/assets.json
# (`spriteframes`, `animations`). Ładowanie leniwe w tle (ResourceLoader.load_threaded_request) od chwili, gdy UI zna
# wynik (trafione 3 stemple firmy / wynik spinu bonusowego); `get_sf` dociąga synchronicznie, gdy wątek nie zdążył;
# `release` zwalnia pliki po użyciu (taśmy przemiany i komunikatu to ok. 60 MB tekstur każde).
# Klatka w chwili `t` liczona z czasów klatek SpriteFrames (`duration` w tikach, `speed` = fps) – oś czasu jest
# w ReelBonusTime, nic nie gra samo (zgodnie z nagraniem --write-movie co do klatki).
class_name ReelBonusFrames
extends RefCounted

var _sf: Dictionary = {}  # ścieżka → SpriteFrames
var _waiting: Dictionary = {}  # ścieżki, na które właśnie czeka get_sf
var _ends: Dictionary = {}  # "ścieżka|anim" → PackedFloat32Array narastających końców klatek (s)


static func path_of(id: StringName) -> String:
	var p := str(UiAssets.entry(id).get("spriteframes", ""))
	return "res://" + p if p != "" else ""


## Prośba o wczytanie w tle SpriteFrames wpisów `ids` (bez powtórzeń; brak pliku – pomija).
func request(ids: Array) -> void:
	for id: Variant in ids:
		var p := path_of(StringName(str(id)))
		if p == "" or _sf.has(p) or not ResourceLoader.exists(p):
			continue
		var st := ResourceLoader.load_threaded_get_status(p)
		if st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE or st == ResourceLoader.THREAD_LOAD_FAILED:
			ResourceLoader.load_threaded_request(p, "SpriteFrames")


## Gotowe bez czekania? (wątek skończył albo już w pamięci)
func ready(id: StringName) -> bool:
	var p := path_of(id)
	if p == "":
		return false
	if _sf.has(p):
		return true
	if _waiting.has(p):
		return false
	if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_LOADED:
		_sf[p] = ResourceLoader.load_threaded_get(p)
		return true
	return false


## SpriteFrames wpisu `id` – dociąga (czeka na wątek albo ładuje), null gdy brak pliku.
func get_sf(id: StringName) -> SpriteFrames:
	var p := path_of(id)
	if p == "":
		return null
	if not _sf.has(p):
		if _waiting.has(p):
			return null  # wejście z kolejki odroczonej w środku czekania – drugi odbiór wywracał silnik
		var st := ResourceLoader.load_threaded_get_status(p)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS or st == ResourceLoader.THREAD_LOAD_LOADED:
			_waiting[p] = true
			var got: Resource = ResourceLoader.load_threaded_get(p)
			_waiting.erase(p)
			_sf[p] = got
		elif ResourceLoader.exists(p):
			_sf[p] = load(p)
		else:
			_sf[p] = null
	return _sf[p] as SpriteFrames


## Zwalnia SpriteFrames wpisów `ids` (tekstury idą z pamięci, gdy nikt ich nie trzyma).
func release(ids: Array) -> void:
	for id: Variant in ids:
		var p := path_of(StringName(str(id)))
		if p == "":
			continue
		if not _sf.has(p) and ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			ResourceLoader.load_threaded_get(p)  # wątek musi zostać odebrany, inaczej trzyma zasób
		_sf.erase(p)
		for k: String in _ends.keys():
			if k.begins_with(p + "|"):
				_ends.erase(k)


func release_all() -> void:
	_sf.clear()
	_ends.clear()


## Narastające końce klatek animacji wpisu (s); pusta, gdy brak.
func ends(id: StringName) -> PackedFloat32Array:
	var p := path_of(id)
	var anim := UiAssets.anim_name(id)
	var key := "%s|%s" % [p, anim]
	if _ends.has(key):
		return _ends[key]
	var out := PackedFloat32Array()
	var sf := _sf.get(p) as SpriteFrames
	if sf == null or not sf.has_animation(anim):
		return out  # bez zapisu w pamięci podręcznej – może jeszcze się wczytać
	var fps := maxf(1.0, sf.get_animation_speed(anim))
	var acc := 0.0
	for i in sf.get_frame_count(anim):
		acc += sf.get_frame_duration(anim, i) / fps
		out.append(acc)
	_ends[key] = out
	return out


## Długość animacji (s); 0 – brak.
func length(id: StringName) -> float:
	var e := ends(id)
	return e[e.size() - 1] if not e.is_empty() else 0.0


## Indeks klatki w chwili `t` (s od startu): przed startem 0, po końcu ostatnia (albo -1 przy `hide_after`);
## `loop` – zawijanie.
func index_at(id: StringName, t: float, loop := false, hide_after := false) -> int:
	var e := ends(id)
	if e.is_empty():
		return -1
	var total := e[e.size() - 1]
	if loop:
		t = fposmod(t, total)
	elif t >= total:
		return -1 if hide_after else e.size() - 1
	return mini(e.bsearch(maxf(t, 0.0), false), e.size() - 1)


## Klatka (tekstura) w chwili `t`; null – brak / ukryta.
func frame(id: StringName, t: float, loop := false, hide_after := false) -> Texture2D:
	var i := index_at(id, t, loop, hide_after)
	if i < 0:
		return null
	var sf := _sf.get(path_of(id)) as SpriteFrames
	return sf.get_frame_texture(UiAssets.anim_name(id), i) if sf != null else null


## Klatka o numerze `i` (np. odtwarzanie od tyłu); null – brak.
func frame_n(id: StringName, i: int) -> Texture2D:
	var sf := _sf.get(path_of(id)) as SpriteFrames
	var anim := UiAssets.anim_name(id)
	if sf == null or not sf.has_animation(anim) or sf.get_frame_count(anim) == 0:
		return null
	return sf.get_frame_texture(anim, clampi(i, 0, sf.get_frame_count(anim) - 1))


func count(id: StringName) -> int:
	var sf := _sf.get(path_of(id)) as SpriteFrames
	var anim := UiAssets.anim_name(id)
	return sf.get_frame_count(anim) if sf != null and sf.has_animation(anim) else 0


## Rysuje klatkę `tex` wpisu `id`: kotwica (`anchor`) w punkcie `at`, skala `display_scale` × `k`, odbicie w poziomie.
static func draw(ci: CanvasItem, id: StringName, tex: Texture2D, at: Vector2, k := 1.0, flip := false,
		mod := Color.WHITE) -> void:
	if tex == null:
		return
	var e := UiAssets.entry(id)
	var ds := float(e.get("display_scale", 1.0)) * k
	var an: Array = e.get("anchor", [0, 0])
	var a := Vector2(float(an[0]), float(an[1])) * ds
	var sz := tex.get_size() * ds
	if flip:
		ci.draw_set_transform(at, 0.0, Vector2(-1, 1))
		ci.draw_texture_rect(tex, Rect2(-a, sz), false, mod)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		ci.draw_texture_rect(tex, Rect2((at - a).round() if k == 1.0 else at - a, sz), false, mod)
