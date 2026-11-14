# Klocki ekranów M11 (wybór postaci, plansza odblokowania, wybór Paktu – spec docs/grafika/ekrany/character_select.md,
# character_unlock.md, pact_choice.md): żetony górnego paska, klawisze podpowiedzi, kropka rodziny, dither ×3, tekst
# celu odblokowania, nazwa z auto-zmniejszeniem. Tylko formatowanie danych ze snapshotu (`characters[]`, API §4.9) –
# nic nie liczy (postęp = current / target z systemu).
class_name CharBits
extends RefCounted

## Klucze tekstów celów (kind z CharacterSystem.progress) – teksty Mechanika (Q-202).
const GOAL_KEYS := {
	"lives_played": "GOAL_LIVES_FMT", "recruited_total": "GOAL_RECRUITED_FMT",
	"best_life_s": "GOAL_SURVIVE_FMT", "best_years": "GOAL_YEARS_FMT",
}
## Krycie welonu `void` nad tłem ilustracji v3 (ekrany postaci) – ROBOCZE, wygląd
const DIM := 0.62


## Postacie ze snapshotu w kolejności `order`.
static func characters(snap: Dictionary) -> Array:
	var out: Array = (snap.get("characters", []) as Array).duplicate()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("order", 0)) < int(b.get("order", 0)))
	return out


static func find(chars: Array, id: String) -> int:
	for i in chars.size():
		if str((chars[i] as Dictionary).get("id", "")) == id:
			return i
	return 0


static func tr_key(key: String, args: Dictionary = {}) -> String:
	if key == "":
		return ""
	var t := TranslationServer.translate(key)
	return t.format(args) if not args.is_empty() else t


## Wartość celu do tekstu: czas `m:ss`, reszta liczba całkowita.
static func goal_value(kind: String, v: float) -> String:
	if kind == "best_life_s":
		var s := int(floor(v))
		return "%d:%02d" % [s / 60, s % 60]
	return str(int(floor(v)))


## {kind_text, label, done, progress} wiersza `UnlockGoalRow`.
static func goal_view(g: Dictionary) -> Dictionary:
	var kind := str(g.get("kind", ""))
	var cur := float(g.get("current", 0.0))
	var target := float(g.get("target", 0.0))
	var done := bool(g.get("met", false))
	var key := str(GOAL_KEYS.get(kind, ""))
	var label := tr_key(key, {"current": goal_value(kind, minf(cur, target)), "target": goal_value(kind, target)}) \
		if key != "" else kind.to_upper()
	return {
		"kind_text": TranslationServer.translate("UI_AFTER_LIVES" if kind == "lives_played" else "UI_REQUIREMENT"),
		"label": label, "done": done, "progress": clampf(cur / target, 0.0, 1.0) if target > 0.0 else 1.0,
	}


## Liczba rzymska (zapis numeru – nie reguła): Krąg, `BEGIN LIFE <n>` na wyborze postaci v6. n < 1 → "".
static func to_roman(n: int) -> String:
	var vals := [1000, 900, 500, 400, 100, 90, 50, 40, 10, 9, 5, 4, 1]
	var syms := ["M", "CM", "D", "CD", "C", "XC", "L", "XL", "X", "IX", "V", "IV", "I"]
	var out := ""
	for i in vals.size():
		while n >= vals[i]:
			out += syms[i]
			n -= vals[i]
	return out


## Liczba rzymska Kręgu (alias `to_roman`).
static func roman(n: int) -> String:
	return to_roman(n)


## Żeton górnego paska (`.cs-chip` / `.pc-chip`): ikona + tekst Silkscreen 24; `scab` = ramka scab, inaczej panel.
static func chip(text: String, icon_id: StringName = &"", icon_scale := 2, scab := true) -> PanelContainer:
	var p := UiBits.panel(&"PanelChipScab" if scab else &"PanelChipPanel")
	p.custom_minimum_size = Vector2(0, 48)
	var row := UiBits.hbox(10)
	if icon_id != &"":
		row.add_child(UiBits.icon(icon_id, icon_scale))
	row.add_child(UiBits.label(text, &"LabelTitle", Pal.BONE if scab else Pal.BONE_SHADE))
	p.add_child(row)
	return p


## Podpowiedzi klawiszy: [[klawisze…], podpis] → rząd z klawiszami `PanelKeycap`.
static func key_hints(items: Array, keycap_color := Pal.BONE_SHADE, text_color := Pal.FLESH_DARK) -> HBoxContainer:
	var row := UiBits.hbox(18)
	for it: Array in items:
		var grp := UiBits.hbox(6)
		for k: String in it[0]:
			var kc := UiBits.panel(&"PanelKeycap")
			kc.custom_minimum_size = Vector2(28, 28)
			var l := UiBits.label(k, &"LabelLabel", keycap_color)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			kc.add_child(l)
			grp.add_child(kc)
		grp.add_child(UiBits.label(str(it[1]), &"LabelLabel", text_color))
		row.add_child(grp)
	return row


## Kropka rodziny / gałęzi 12×12 z obrysem ink 2 (`.bt-famdot`, `.c-br i`).
static func dot(color: Color, size := 12) -> Control:
	var outer := ColorRect.new()
	outer.color = Pal.INK
	outer.custom_minimum_size = Vector2(size, size)
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var inner := ColorRect.new()
	inner.color = color
	inner.position = Vector2(2, 2)
	inner.size = Vector2(size - 4, size - 4)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.add_child(inner)
	return outer


## Przyciemnienie tła ilustracji (v3, 09.11.2026 – zamiast ditheru ×3: warstwa `void` z alfą, jak ciemny welon
## na zrzutach v3). `amount` = krycie 0..1.
static func dither(rect: Rect2, amount := DIM) -> ColorRect:
	var t := ColorRect.new()
	t.color = Color(Pal.VOID, amount)
	t.position = rect.position
	t.size = rect.size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## Grafika w ramce `box` (v3, G3). Ilustracja v3 (manifest `filter: linear` – UiAssets): dopasowana z zachowaniem
## proporcji (większa od ramki albo `fit` przy teksturze ≥ ½ ramki), filtr z manifestu (z mipmapami, gdy import je
## ma). Stary pixel art (np. `_reduced` bez wersji v3): największa całkowita skala mieszcząca się w ramce, Nearest.
## Pozycję (np. środek dołu) ustawia wołający.
static func art(id: StringName, box: Vector2, fit := false) -> TextureRect:
	var r := TextureRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_art(r, id, box, fit)
	return r


static func set_art(r: TextureRect, id: StringName, box: Vector2, fit := false) -> void:
	var tex := UiAssets.texture(id, Vector2i(box / 2.0))
	var ts := Vector2(tex.get_size())
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	var k := minf(box.x / ts.x, box.y / ts.y)
	var sz := ts * float(maxi(1, floori(k)))
	if (UiAssets.is_art(id) and fit and ts.y * 2.0 >= box.y) or k < 1.0:
		sz = (ts * k).round()
	r.texture_filter = UiAssets.texture_filter(id) if UiAssets.is_art(id) else CanvasItem.TEXTURE_FILTER_NEAREST
	r.custom_minimum_size = sz
	r.size = sz


## Etykieta Silkscreen w rozmiarze `size` (wyjątki ekranów 40 / 96); gdy tekst nie mieści się w `max_w`, rozmiar
## spada do `fallback` (PL: „ZEGARMISTRZ” w 96 px).
static func big_label(text: String, size: int, color: Color, max_w := 0.0, fallback := 0) -> Label:
	var l := UiBits.label(text, &"LabelPlaque", color)
	var s := size
	if max_w > 0.0 and fallback > 0:
		var f := l.get_theme_font(&"font")
		if f != null and f.get_string_size(text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > max_w:
			s = fallback
	l.add_theme_font_size_override(&"font_size", s)
	l.uppercase = true
	return l


## Twardy cień tekstu (np. nazwa z cieniem `scab` 4 px).
static func text_shadow(l: Label, color: Color, off: int) -> void:
	l.add_theme_color_override(&"font_shadow_color", color)
	l.add_theme_constant_override(&"shadow_offset_x", off)
	l.add_theme_constant_override(&"shadow_offset_y", off)
	l.add_theme_constant_override(&"shadow_outline_size", 0)


## Akcja z available_actions o danym id i parametrze (np. begin_life {character}); {} gdy brak.
static func action(id: StringName, key: String, value: String) -> Dictionary:
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == id and str((a.get("params", {}) as Dictionary).get(key, "")) == value:
			return a
	return {}


## Kotwica kontenera o rozmiarze z treści: `anchor` (0 / 0.5 / 1 w osi) + przesunięcie; rośnie od kotwicy
## (prawy/dolny brzeg – w lewo/w górę, środek – w obie strony).
static func pin(c: Control, anchor: Vector2, offset: Vector2) -> void:
	c.anchor_left = anchor.x
	c.anchor_right = anchor.x
	c.anchor_top = anchor.y
	c.anchor_bottom = anchor.y
	c.offset_left = offset.x
	c.offset_right = offset.x
	c.offset_top = offset.y
	c.offset_bottom = offset.y
	c.grow_horizontal = Control.GROW_DIRECTION_BEGIN if anchor.x >= 1.0 else (
		Control.GROW_DIRECTION_BOTH if anchor.x > 0.0 else Control.GROW_DIRECTION_END)
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN if anchor.y >= 1.0 else (
		Control.GROW_DIRECTION_BOTH if anchor.y > 0.0 else Control.GROW_DIRECTION_END)


# --- E4 (v3 1:1, 09.11.2026): klocki wspólne wyboru postaci, planszy odblokowania i Końca życia ---

## Prostokąt z twardą ramką (płaski chrome UI v3): tło `bg`, krawędź `border` `w` px; marginesy treści `pad`.
static func box(bg: Color, border: Color, w := 3, pad := 0) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.anti_aliasing = false
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(w)
	sb.set_content_margin_all(pad)
	p.add_theme_stylebox_override(&"panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## Nagłówek sekcji `■ STARTS WITH ────` (kwadracik `color`, etykieta 16, linia `panel` do końca wiersza).
static func section(text: String, color := Pal.BLOOD) -> HBoxContainer:
	var row := UiBits.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(dot(color, 10))
	var l := UiBits.label(text, &"LabelLabel", Pal.BONE_SHADE)
	l.uppercase = true
	row.add_child(l)
	var line := ColorRect.new()
	line.color = Pal.PANEL
	line.custom_minimum_size = Vector2(0, 2)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(line)
	return row


## Krótka nazwa postaci do miniatury rostera (`THE BUTCHER` → `BUTCHER`; przedrostek z `UI_THE_PREFIX`, PL pusty).
static func short_name(c: Dictionary) -> String:
	var n := TranslationServer.translate(str(c.get("name_key", "")))
	var pre := TranslationServer.translate("UI_THE_PREFIX")
	if pre != "UI_THE_PREFIX" and pre != "" and n.begins_with(pre):
		return n.substr(pre.length())
	return n


## Miniatura rostera v3 (`size` ~110 px): popiersie z `thumb_id` (zablokowana – `_locked` + kłódka), pasek podpisu
## u dołu (nazwa / `???`), ramka `alarm` przy zaznaczeniu, plakietka `NEW`. Klik → `on_click`.
static func roster_thumb(c: Dictionary, size: Vector2, sel: bool, on_click: Callable) -> Control:
	var unlocked := bool(c.get("unlocked", false))
	var root := Control.new()
	root.custom_minimum_size = size
	root.size = size
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var bg := box(Pal.VOID_2, Pal.ALARM if sel else Pal.PANEL, 4 if sel else 3)
	bg.size = size
	root.add_child(bg)
	var clip := Control.new()
	clip.clip_contents = true
	clip.position = Vector2(4, 4)
	clip.size = size - Vector2(8, 8)
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(clip)
	var tid := str(c.get("thumb_id", ""))
	var pic := art(StringName(tid if unlocked else tid + "_locked"), clip.size, true)
	if not unlocked:
		pic.modulate = Color(1, 1, 1, 0.55)  # sylwetka przygaszona (ilustracja v3 – alfa dozwolona)
	pic.position = Vector2(roundf((clip.size.x - pic.size.x) / 2), clip.size.y - pic.size.y)
	clip.add_child(pic)
	var strip := ColorRect.new()
	strip.color = Color(Pal.VOID, 0.86)
	strip.position = Vector2(0, clip.size.y - 26)
	strip.size = Vector2(clip.size.x, 26)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(strip)
	var nm := UiBits.label(short_name(c) if unlocked else "???", &"LabelLabel", Pal.BONE if sel else Pal.BONE_SHADE)
	nm.uppercase = true
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nm.clip_text = true
	nm.position = strip.position
	nm.size = strip.size
	clip.add_child(nm)
	if not unlocked and UiAssets.has(&"icon_lock_closed"):
		var lk := UiAssets.boxed(&"icon_lock_closed", Vector2(22, 22))
		lk.position = Vector2(size.x - 32, 8)
		root.add_child(lk)
	if unlocked and bool(c.get("new", false)):
		var nb := UiBits.panel(&"PanelBadgeBone")
		nb.add_child(UiBits.label(TranslationServer.translate("UI_NEW"), &"LabelDark"))
		root.add_child(nb)
		nb.reset_size()
		nb.position = Vector2(size.x - 8 - nb.size.x, 10)
	root.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			on_click.call())
	return root


## Ikona Maszyny startowej (`icon_machine_<id>`, v3 192×192) w polu `box`; brak wpisu → `art_id` Maszyny.
static func machine_icon(mdef: Resource, box_size: Vector2) -> TextureRect:
	if mdef == null:
		return art(&"icon_machine_sand_cage", box_size, true)
	var id := StringName("icon_machine_%s" % str(mdef.get("id")))
	if not UiAssets.has(id):
		id = StringName(str(mdef.get("art_id")))
	return art(id, box_size, true)
