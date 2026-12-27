# Klocki schematów i MASZYN (M5; dawniej Stół kreślarski i oferta schematu – wyrzucone 21.12.2026, schematy
# wypadają tylko z bonusu automatu): płaskie panele z krawędzią `ink` (CSS `.sx-*`), plakietki kosztu, podpis stanu
# schematu Maszyny, ilustracje v3. Dane tylko z `snapshot.run.schematics.nodes[]` – nic nie liczy.
# v3 (G6): ilustracje tuszem – wpis manifestu `scale` 1 + `display_scale` + `filter: linear`; rozmiar na ekranie
# i filtr liczy `art()` (niżej), UI pikselowe zostaje Nearest.
class_name SchemBits
extends RefCounted

const S := 3  # skala siatki 640×360 (domyślna skala `art`)
const TIER_KEYS := ["", "UI_TIER_1", "UI_TIER_2", "UI_TIER_3"]


## Maszyna startowa postaci (pole `start` węzła ze snapshotu – Q-211) – węzeł bez pieczęci, podpis `STARTING`.
static func is_start(n: Dictionary) -> bool:
	return bool(n.get("start", false))


## Nieznana Maszyna (AC M5: po śmierci drzewko puste poza startową): cel albo zamknięty tier II+ bez `known` –
## `???` zamiast nazwy i opisu; znane – sylwetka i opis.
static func unknown(n: Dictionary) -> bool:
	return str(n.get("state", "")) in ["goal", "locked"] and int(n.get("tier", 1)) > 1 \
		and not bool(n.get("known", false))


## Nazwa węzła (`???` dla nieznanej Maszyny i legendarnych).
static func name_of(n: Dictionary) -> String:
	if bool(n.get("legendary", false)) or unknown(n):
		return "???"
	return TranslationServer.translate(str(n.get("name_key", "")))


static func family_name(fam: String) -> String:
	return TranslationServer.translate("UI_FAMILY_%s" % fam.to_upper())


## Podpis stanu schematu: STARTING / IN HAND / NOT IN THIS LIFE; bez schematu – NO SCHEMATIC (schematów się nie
## kupuje – wypadają z bonusu automatu, 21.12.2026).
static func status_text(n: Dictionary) -> String:
	match str(n.get("state", "")):
		"legendary_locked":
			return TranslationServer.translate("UI_SCHEM_NOT_THIS_LIFE")
		"bought":
			return TranslationServer.translate("UI_SCHEM_STARTING" if is_start(n) else "UI_MACHINES_IN_HAND")
	return TranslationServer.translate("UI_NO_SCHEMATIC")


## `{n} SLOT` / `{n} SLOTS` (Gniazda bryły).
static func slots_text(n: int) -> String:
	return TranslationServer.translate("UI_SLOTS_FMT" if n == 1 else "UI_SLOTS_PL_FMT").format({"n": n})


## Gniazda widać tylko przy włączonym limicie (floor.slots_block – ta sama flaga co MachineSystem.has_slots_for;
## autor 24.12.2026: limit na razie wyłączony, więc znika też z ekranów).
static func slots_shown() -> bool:
	return bool(DB.balance.get_value("floor.slots_block", false))


## Linia `VERDICT · TIER II`; przy włączonym limicie Gniazd także `· 2 SLOTS`.
static func line_text(n: Dictionary) -> String:
	var t := int(n.get("tier", 1))
	var tier := TranslationServer.translate("UI_SCHEM_TIER_FMT").format({
		"t": TranslationServer.translate(TIER_KEYS[clampi(t, 1, 3)])})
	var line := "%s · %s" % [family_name(str(n.get("family", ""))), tier]
	return "%s · %s" % [line, slots_text(int(n.get("slot_size", 1)))] if slots_shown() else line


## Płaski panel jak `.sx-box` / `.sx-res`: tło z tokenu, krawędź `ink` (twarde krawędzie, bez AA).
static func flat(bg: Color, border := 3, pad := Vector4(16, 12, 16, 12), border_color := Pal.INK) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border_color
	sb.set_border_width_all(border)
	sb.content_margin_left = pad.x
	sb.content_margin_top = pad.y
	sb.content_margin_right = pad.z
	sb.content_margin_bottom = pad.w
	sb.anti_aliasing = false
	return sb


static func box(bg: Color, border := 3, pad := Vector4(16, 12, 16, 12), border_color := Pal.INK) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override(&"panel", flat(bg, border, pad, border_color))
	return p


## Kwadracik rodziny (kolor ramki rodziny, krawędź `ink`).
static func fam_dot(fam: String, px := 12, border := 2) -> Panel:
	var p := Panel.new()
	p.custom_minimum_size = Vector2(px, px)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override(&"panel", flat(Pal.FAMILY_FRAME.get(StringName(fam), Pal.PANEL), border,
		Vector4.ZERO))
	return p


## Zasoby w górnym pasku: [ikona, liczba].
static func res_box(icon_id: StringName, text: String, icon_scale := 2) -> PanelContainer:
	var p := box(Pal.VOID_2, 3, Vector4(14, 6, 14, 6))
	var row := UiBits.hbox(10)
	row.add_child(UiBits.icon(icon_id, icon_scale))
	row.add_child(UiBits.label(text, &"LabelTitle"))
	p.add_child(row)
	return p


## Koszt plakietkami (MASZYNY): piasek `m:ss`, Krew, Dusze, Złom, kryształ (`crystal_any`); brak
## środków danej waluty (`why` = `no_sand` / `no_blood` / `no_souls` / `no_scrap` / `no_crystal`) – ramka i liczba
## `alarm` (F9). `big` – ikona w kadrze 24×28 + Silkscreen 24, ramka `ink` (karta-pergamin MASZYN); inaczej
## ikona ×1 + Silkscreen 16, ramka `panel`. Wspólne od 18.12.2026 (przegląd zakładek).
const COST_CHIPS := [["blood", &"icon_blood", "no_blood"], ["souls", &"icon_soul", "no_souls"],
	["scrap", &"icon_scrap", "no_scrap"], ["crystal_any", &"icon_crystal_quartz", "no_crystal"]]


static func cost_chips(cost: Dictionary, why: String, big := true) -> HBoxContainer:
	var row := UiBits.hbox(6)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	if float(cost.get("sand_s", 0.0)) > 0.0:
		row.add_child(cost_chip(&"ui_hourglass_small", Hourglass.format_seconds(ceili(float(cost["sand_s"]))),
			why == "no_sand", big))
	for k: Array in COST_CHIPS:
		if int(cost.get(k[0], 0)) > 0:
			row.add_child(cost_chip(CurrencySkin.icon(k[1]), str(int(cost[k[0]])), why == k[2], big))
	return row


static func cost_chip(icon_id: StringName, text: String, poor: bool, big := true) -> PanelContainer:
	var c := box(Pal.VOID, 2, Vector4(6, 2, 8, 2), Pal.ALARM if poor else (Pal.INK if big else Pal.PANEL))
	var r := UiBits.hbox(6)
	var px := Vector2(32, 32) if String(icon_id).begins_with("icon_crystal_") else Vector2(24, 28)  # mały kamień: 32 px
	r.add_child(UiAssets.boxed(icon_id, px) if big else UiBits.icon(icon_id, 1))
	r.add_child(UiBits.label(text, &"LabelTitle" if big else &"LabelLabel", Pal.ALARM if poor else Pal.BONE))
	c.add_child(r)
	return c


## Plakietka z samym tekstem (FREE, cykl, rodzina…): tło `void`, krawędź `edge`, Silkscreen 16.
static func text_chip(text: String, edge: Color = Pal.INK, color: Variant = Pal.BONE) -> PanelContainer:
	var c := box(Pal.VOID, 2, Vector4(10, 4, 10, 4), edge)
	c.add_child(UiBits.label(text, &"LabelLabel", color))
	return c


## Budowa Maszyny na pierwszym wolnym miejscu (dawna siatka; z gniazdami – nests/place_mode.gd): `GameAPI.decide`.
## Zwraca, czy się udało.
static func build_machine(a: Dictionary) -> bool:
	if a.is_empty():
		return false
	var r := GameAPI.decide({"id": "build_machine", "params": a.get("params", {})})
	return bool(r.get("ok", false))


# --- v3 (G6) – ilustracje tuszem --------------------------------------------------------------------------------
# Rozmiar na ekranie i filtr z UiAssets (display_scale / filter z data/assets.json); skala pixel artu `pixel_scale`
# przeliczana przez UiAssets względem dawnej skali (`_old_scale` – np. rysunek tuszem ×3 na Stole, ×2 na karcie
# oferty), `mult` – dodatkowe powiększenie.
static func art_size(id: StringName, pixel_scale := 0, mult := 1.0) -> Vector2:
	return (UiAssets.screen_size(id, pixel_scale) * mult).round()


static func art(id: StringName, pixel_scale := 0, mult := 1.0) -> TextureRect:
	var r := TextureRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_art(r, id, pixel_scale, mult)
	return r


static func set_art(r: TextureRect, id: StringName, pixel_scale := 0, mult := 1.0) -> void:
	UiAssets.set_sprite(r, id, pixel_scale)
	r.custom_minimum_size = art_size(id, pixel_scale, mult)
	r.size = r.custom_minimum_size


## Maszyna (sprite spoczynku) w Warsztacie: v3 `<art_id>` (192×192, ×0,5 = 96 px) z wariantem krwi;
## `mult` – powiększenie względem pola 96 px (pixel art: skala z manifestu × mult).
static func machine_art(art_id: StringName, mult := 1.0) -> TextureRect:
	return art(art_id, 0, mult)
