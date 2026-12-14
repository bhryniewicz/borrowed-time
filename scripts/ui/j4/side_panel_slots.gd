# SidePanelSlots – sloty ramy prawego panelu Piwnicy (paczka autora 19.11.2026, `side-panel-frame.png` 413×1080).
# Pozycje [x, y, w, h] w px względem lewego górnego rogu ramy czytane z `side-panel-slots.json` obok grafiki – liczb
# układu nie przepisujemy do kodu (podmiana ramy = podmiana PNG + JSON). Brak pliku / slotu → pusty Rect2 i
# ostrzeżenie (panel się nie wywraca). Rama stoi w (0, 0) panelu, więc slot = pozycja w układzie panelu.
class_name SidePanelSlots
extends RefCounted

const PATH := "res://assets/ui/side_panel/v6/side-panel-slots.json"  # v6 (obraz autora docs/research/boczny.png, 14.12.2026)

static var _slots: Dictionary = {}
static var _loaded := false


## Slot o nazwie `id` (`hourglass`, `timer`, `blood_souls`, `chip1`…`chip4`, `build`, `build_img`, `build_label`,
## `build_sub`…) w układzie ramy / panelu.
static func rect(id: String) -> Rect2:
	_load()
	var v: Variant = _slots.get(id, null)
	if not (v is Array) or (v as Array).size() != 4:
		return Rect2()
	var a := v as Array
	return Rect2(float(a[0]), float(a[1]), float(a[2]), float(a[3]))


## Wartość pomocnicza z JSON (`_width`, `_baked_cur_icons`, `_baked_cat_icons`, `_no_hourglass`…); brak → `default`.
static func meta(key: String, default: Variant) -> Variant:
	_load()
	return _slots.get(key, default)


static func has(id: String) -> bool:
	_load()
	return _slots.has(id)


## Prostokąt obejmujący kilka slotów (np. klepsydra + timer).
static func union(ids: Array) -> Rect2:
	var out := Rect2()
	var first := true
	for id: String in ids:
		var r := rect(id)
		if r.size == Vector2.ZERO:
			continue
		out = r if first else out.merge(r)
		first = false
	return out


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		push_warning("SidePanelSlots: brak %s" % PATH)
		return
	var d: Variant = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		_slots = d
	else:
		push_warning("SidePanelSlots: nieczytelny %s" % PATH)
