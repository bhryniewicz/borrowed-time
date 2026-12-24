# Klocki ekranów menu M12 (menu główne, pauza, ustawienia, ostrzeżenie, credits – 03_ekrany §16 w HD,
# spec docs/grafika/ekrany/menu.md). Przyciski = akcje z GameAPI.available_actions() (enabled / why_disabled);
# Stare okna z ramką (window / title / checker) usunięte 24.12.2026.
# UI niczego nie liczy, ustawienia zmienia Settings.set_value (wyjątek z kamienia M12 §2). Dźwięki UI – AudioHub
# (id z data/audio.json; brak pliku = cisza). Kolory tylko Pal / Theme.
class_name MenuBits
extends RefCounted


## Akcja o id (pierwsza pasująca; z `params` – dokładnie te parametry). {} gdy brak na liście.
static func find(id: StringName, params: Dictionary = {}) -> Dictionary:
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] != id:
			continue
		if params.is_empty() or (a.get("params", {}) as Dictionary) == params:
			return a
	return {}


## Tekst powodu blokady (`WHY_*` z CSV).
static func why_text(a: Dictionary) -> String:
	var why := str(a.get("why_disabled", ""))
	return TranslationServer.translate("WHY_%s" % why.to_upper()) if why != "" else ""


## Odświeża stan przycisku z akcji (enabled / why_disabled).
static func sync(b: Button, a: Dictionary) -> void:
	b.visible = not a.is_empty()
	b.disabled = a.is_empty() or not bool(a.get("enabled", false))
	b.tooltip_text = why_text(a)


## Przyciemnienie pod nakładką menu – półprzezroczysty `void`.
const DIM_ALPHA := 0.72


static func dim(parent: Control) -> ColorRect:
	var r := ColorRect.new()
	r.name = "Dim"
	r.color = Color(Pal.VOID, DIM_ALPHA)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(r)
	return r


## Pełnoekranowe tło `void` (menu główne, ostrzeżenie – zasłania Piwnicę pod spodem).
static func backdrop(parent: Control, color: Color = Pal.VOID) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(r)
	return r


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
