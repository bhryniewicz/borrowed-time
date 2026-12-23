# Klocki ekranów menu M12 (menu główne, pauza, ustawienia, intro, ostrzeżenie, credits – 03_ekrany §16 w HD,
# spec docs/grafika/ekrany/menu.md). Przyciski = akcje z GameAPI.available_actions() (enabled / why_disabled);
# UI niczego nie liczy, ustawienia zmienia Settings.set_value (wyjątek z kamienia M12 §2). Dźwięki UI – AudioHub
# (id z data/audio.json; brak pliku = cisza). Kolory tylko Pal / Theme.
class_name MenuBits
extends RefCounted

## Szerokość i wysokość przycisku okna menu (PlaqueButton 64 px; szerokość rośnie do napisu).
const BUTTON_W := 468
const BUTTON_H := 64


## Akcja o id (pierwsza pasująca; z `params` – dokładnie te parametry). {} gdy brak na liście.
static func find(id: StringName, params: Dictionary = {}) -> Dictionary:
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] != id:
			continue
		if params.is_empty() or (a.get("params", {}) as Dictionary) == params:
			return a
	return {}


static func all_of(id: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == id:
			out.append(a)
	return out


## Tekst powodu blokady (`WHY_*` z CSV).
static func why_text(a: Dictionary) -> String:
	var why := str(a.get("why_disabled", ""))
	return TranslationServer.translate("WHY_%s" % why.to_upper()) if why != "" else ""


## Przycisk okna menu = PlaqueButton 64 px (15.11: nowa tabliczka wszędzie). `variation` dawnych wariantów Theme:
## `ButtonPrimary` → wyróżniona (`primary`), `ButtonWarn` → napis `alarm` (`warn`), inne – zwykła. Dźwięki
## najechania i kliknięcia gra sama tabliczka.
static func button(text: String, variation: StringName = &"ButtonMenu", w := BUTTON_W) -> PlaqueButton:
	var b := PlaqueButton.make(text, Vector2(w, BUTTON_H), variation == &"ButtonPrimary")
	b.warn = variation == &"ButtonWarn"
	return b


## Przycisk akcji: tekst z `label_key` akcji (albo `key`), disabled + tooltip `WHY_*` wg listy. Brak akcji → ukryty.
static func action_button(id: StringName, key := "", variation: StringName = &"ButtonMenu", params: Dictionary = {},
		w := BUTTON_W) -> PlaqueButton:
	var a := find(id, params)
	var b := button(TranslationServer.translate(key if key != "" else str(a.get("label_key", id))), variation, w)
	sync(b, a)
	b.pressed.connect(func() -> void:
		var act := find(id, params)
		if not act.is_empty() and bool(act.get("enabled", false)):
			GameAPI.decide({"id": id, "params": act.get("params", {})}))
	return b


## Odświeża stan przycisku z akcji (enabled / why_disabled).
static func sync(b: Button, a: Dictionary) -> void:
	b.visible = not a.is_empty()
	b.disabled = a.is_empty() or not bool(a.get("enabled", false))
	b.tooltip_text = why_text(a)


## Szachownica 1 px gry `void` (×3) pod nakładką – dither zamiast przezroczystości (03_ekrany §16).
static func checker(parent: Control) -> TextureRect:
	var t := TextureRect.new()
	t.texture = UiAssets.texture(&"theme_9p_checker")
	t.stretch_mode = TextureRect.STRETCH_TILE
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	t.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(t)
	return t


## v3 (09.11.2026): przyciemnienie pod nakładką menu – półprzezroczysty `void` (system v3: „przyciemnienie ekranu
## pod nakładką to półprzezroczysty void”; zastępuje szachownicę 1 px w ustawieniach, pauzie, credits i ABANDON).
const DIM_ALPHA := 0.72


static func dim(parent: Control) -> ColorRect:
	var r := ColorRect.new()
	r.name = "Dim"
	r.color = Color(Pal.VOID, DIM_ALPHA)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(r)
	return r


## v3: ilustracja po id z data/assets.json w rozmiarze ekranowym `display` (px 1920×1080, proporcje zachowane;
## Vector2.ZERO = rozmiar pliku). Filtr z manifestu (UiAssets: ilustracje v3 liniowo, UI zostaje Nearest).
static func art(id: StringName, display := Vector2.ZERO) -> TextureRect:
	var sz := display if display != Vector2.ZERO else Vector2(UiAssets.texture(id, Vector2i(64, 64)).get_size())
	return UiAssets.boxed(id, sz)


## v3: ramka okna w kolorze `c` (ABANDON – `blood`; tło `void-2`, krawędź 4; StyleBoxFlat rozmywa cień – bez cienia).
static func window_frame(col: VBoxContainer, c: Color) -> void:
	var win := col.get_parent() as PanelContainer
	if win == null:
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = Pal.VOID_2
	sb.set_border_width_all(4)
	sb.border_color = c
	sb.content_margin_left = 48
	sb.content_margin_right = 48
	sb.content_margin_top = 44
	sb.content_margin_bottom = 44
	win.add_theme_stylebox_override(&"panel", sb)


## Pełnoekranowe tło `void` (menu główne, intro, ostrzeżenie – zasłania Piwnicę pod spodem).
static func backdrop(parent: Control, color: Color = Pal.VOID) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(r)
	return r


## Okno menu (PanelMenuWindow) o szerokości `w`, wyśrodkowane; zwraca kolumnę treści.
## v3: okna menu mają stałą wysokość 824 px (y 128…952 na 1920×1080, rendery m12-*); `h` = 0 – wg treści.
static func window(parent: Control, w: int, sep := 20, h := 0) -> VBoxContainer:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(center)
	var win := UiBits.panel(&"PanelMenuWindow")
	win.name = "Window"
	win.custom_minimum_size = Vector2(w, h)
	center.add_child(win)
	var col := UiBits.vbox(sep)
	win.add_child(col)
	return col


## Tytuł okna Silkscreen 32 (`alarm` tylko przy utracie postępu) + kreska `blood` 4 px pod spodem.
static func title(text: String, alarm := false) -> VBoxContainer:
	var box := UiBits.vbox(8)
	var l := UiBits.label(text, &"LabelPlaque", Pal.ALARM if alarm else Pal.BONE)
	l.uppercase = true
	box.add_child(l)
	var bar := ColorRect.new()
	bar.color = Pal.BLOOD
	bar.custom_minimum_size = Vector2(0, 4)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(bar)
	return box


## Akapit krojem maszynowym (Special Elite) z zawijaniem (PL dłuższe o 20–30%), z obrysem – czytelny na tle ekranu.
static func body(text: String, color: Color = Pal.BONE_SHADE, px := 26) -> Label:
	var l := StaffFileBits.typed(text, px, color)
	l.add_theme_color_override(&"font_outline_color", Pal.INK)
	l.add_theme_constant_override(&"outline_size", 6)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(1, 0)
	return l


## Napis krojem menu (Grenze Gotisch) i drobny druk (Silkscreen PL, wersaliki) – te same co w Ustawieniach.
static func gothic(text: String, px: int, color: Color) -> Label:
	return SettingsScreen._gothic(text, px, color)


static func silk(text: String, px: int, color: Color) -> Label:
	return SettingsScreen._print(text, px, color)


## Czas `m:ss` z sekund (zapis życia – podgląd CONTINUE; liczba z Save.run_info, UI tylko formatuje).
static func mmss(s: float) -> String:
	var t := int(ceil(maxf(0.0, s)))
	return "%d:%02d" % [t / 60, t % 60]


## Blip demona przy pisaniu – wyrzucony 21.12.2026 (decyzja autora: pikselowe „pikanie” głosu demona niepotrzebne;
## pliki w assets/sfx/_nieuzywane/). Funkcja zostaje jako no-op, bo woła ją intro.
static func blip(_text: String, _idx: int) -> void:
	pass
