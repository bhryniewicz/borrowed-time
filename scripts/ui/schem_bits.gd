# Klocki Stołu kreślarskiego i oferty schematu (M5; makieta ScreenSchematics v141, system designu – D56): węzeł
# pergaminu (ramka stanu 58×58 + rysunek tuszem / sylwetka / kłódka / pieczęć) w skali ×3, płaskie panele
# z krawędzią `ink` (CSS `.sx-*`), teksty stanu węzła. Dane tylko z `snapshot.run.schematics.nodes[]` – nic nie liczy.
# v3 (G6): grafiki Stołu, oferty, Warsztatu i Lady to ilustracje tuszem – wpis manifestu `scale` 1 + `display_scale`
# + `filter: linear`; rozmiar na ekranie i filtr liczy `art()` (niżej), UI pikselowe zostaje Nearest.
class_name SchemBits
extends RefCounted

const S := 3  # skala pergaminu (siatka 640×360)
const NODE_PX := 58  # ramka węzła (px grafiki)
const INK_AT := Vector2(5, 5)  # rysunek 48×48 w ramce
const LOCK_AT := Vector2(21, 21)
const SEAL_AT := Vector2(48, 48)
const SEAL_GOAL_AT := Vector2(24, 52)
const FRAME := {
	"bought": &"schem_node_bought", "available": &"schem_node_available", "goal": &"schem_node_goal",
	"locked": &"schem_node_locked", "legendary_locked": &"schem_node_legendary",
}
const TIER_KEYS := ["", "UI_TIER_1", "UI_TIER_2", "UI_TIER_3"]


## Kolor podpisu stanu (makieta STCOL).
static func state_color(st: String) -> Color:
	match st:
		"bought", "goal":
			return Pal.SCAB
		"available":
			return Pal.VOID
	return Pal.FLESH_DARK


## Maszyna startowa postaci (pole `start` węzła ze snapshotu – Q-211) – węzeł bez pieczęci, podpis `STARTING`.
static func is_start(n: Dictionary) -> bool:
	return bool(n.get("start", false))


## Nieznana Maszyna (AC M5: po śmierci drzewko puste poza startową): cel albo zamknięty tier II+ bez `known` –
## `???` zamiast nazwy i opisu; znane – sylwetka i opis.
static func unknown(n: Dictionary) -> bool:
	return str(n.get("state", "")) in ["goal", "locked"] and int(n.get("tier", 1)) > 1 \
		and not bool(n.get("known", false))


## Węzeł: Control (58×58)×skala z warstwami grafik; `selected` – narożniki `blood`.
static func node_art(n: Dictionary, selected := false, scale := S) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.custom_minimum_size = Vector2(NODE_PX, NODE_PX) * scale
	c.size = c.custom_minimum_size
	var st := str(n.get("state", "locked"))
	_layer(c, FRAME.get(st, &"schem_node_locked"), Vector2.ZERO, scale)
	var mid := str(n.get("machine", ""))
	if st == "bought" or st == "available":
		_layer(c, StringName("schem_ink_" + mid), INK_AT, scale)
	elif st == "goal" and bool(n.get("known", false)):
		_layer(c, StringName(str(n.get("silhouette_id", ""))), INK_AT, scale)
	if st == "legendary_locked":
		_layer(c, &"icon_lock_closed", LOCK_AT, scale)
	if st == "bought" and not is_start(n):
		_layer(c, &"schem_seal", SEAL_AT, scale)
	if st == "goal":
		_layer(c, &"schem_seal_goal", SEAL_GOAL_AT, scale)
	if selected:
		_layer(c, &"schem_node_selected", Vector2.ZERO, scale)
	return c


## E1 (Stół 1:1 ze wzorcem v3): węzeł w dowolnym rozmiarze ekranu `px` (ramka 58×58 siatki → px). Warstwy jak
## `node_art`; pliki v3 to siatka ×3 (ramka 174, rysunek 144, pieczęć 33), więc rozmiar = plik × px / 174.
static func node_art_px(n: Dictionary, selected := false, px := 130.0) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.custom_minimum_size = Vector2(px, px)
	c.size = c.custom_minimum_size
	var k := px / float(NODE_PX * S)
	var st := str(n.get("state", "locked"))
	_layer_px(c, FRAME.get(st, &"schem_node_locked"), Vector2.ZERO, k)
	var mid := str(n.get("machine", ""))
	if st == "bought" or st == "available":
		_layer_px(c, StringName("schem_ink_" + mid), INK_AT, k)
	elif st == "goal" and bool(n.get("known", false)):
		_layer_px(c, StringName(str(n.get("silhouette_id", ""))), INK_AT, k)
	if st == "legendary_locked":
		_layer_px(c, &"icon_lock_closed", LOCK_AT, k, Vector2(16, 16) * S)
	if st == "bought" and not is_start(n):
		_layer_px(c, &"schem_seal", SEAL_AT, k)
	if st == "goal":
		_layer_px(c, &"schem_seal_goal", SEAL_GOAL_AT, k)
	if selected:
		_layer_px(c, &"schem_node_selected", Vector2.ZERO, k)
	return c


## Warstwa węzła w skali `k` (px ekranu / px pliku ×3); `box` – stały kadr (px siatki ×3) zamiast rozmiaru pliku.
static func _layer_px(c: Control, id: StringName, at: Vector2, k: float, box := Vector2.ZERO) -> void:
	var r := TextureRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.texture = UiAssets.texture(id)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	UiAssets.linear(r)
	var sz := box if box != Vector2.ZERO else Vector2(r.texture.get_size())
	r.size = (sz * k).round()
	r.custom_minimum_size = r.size
	r.position = (at * S * k).round()
	c.add_child(r)


static func _layer(c: Control, id: StringName, at: Vector2, scale: int) -> void:
	var r := art(id, scale)
	r.position = at * scale
	c.add_child(r)


## Nazwa węzła (`???` dla nieznanej Maszyny i legendarnych).
static func name_of(n: Dictionary) -> String:
	if bool(n.get("legendary", false)) or unknown(n):
		return "???"
	return TranslationServer.translate(str(n.get("name_key", "")))


static func family_name(fam: String) -> String:
	return TranslationServer.translate("UI_FAMILY_%s" % fam.to_upper())


## Podpis stanu pod węzłem: STARTING / BOUGHT (· OFFER) / LOCKED / VERDICT 34/30 / BUY · 1:15 / NOT IN THIS LIFE.
static func status_text(n: Dictionary) -> String:
	var st := str(n.get("state", ""))
	match st:
		"legendary_locked":
			return TranslationServer.translate("UI_SCHEM_NOT_THIS_LIFE")
		"bought":
			if is_start(n):
				return TranslationServer.translate("UI_SCHEM_STARTING")
			return TranslationServer.translate("UI_SCHEM_BOUGHT_OFFER" if bool(n.get("offered", false))
				else "UI_SCHEM_BOUGHT")
		"locked":
			return TranslationServer.translate("UI_SCHEM_LOCKED")
		"goal":
			var g: Dictionary = n.get("goal", {})
			return TranslationServer.translate("UI_SCHEM_GOAL_FMT").format({
				"fam": family_name(str(n.get("family", ""))), "n": int(g.get("victims", 0)),
				"need": int(g.get("victims_need", 0))})
	return TranslationServer.translate("UI_SCHEM_BUY_FMT").format({"sand": price_short(n.get("price", {}))})


## Piasek ceny `m:ss` (zaokrąglenie w górę – ułamek po zniżce Warsztatu, P-036); "" gdy piasek 0 (tier I, P-032 –
## bez „0:00”, Q-116).
static func sand_text(price: Dictionary) -> String:
	var s := ceili(float(price.get("sand_s", 0.0)))
	return Hourglass.format_seconds(s) if s > 0 else ""


static func has_sand(price: Dictionary) -> bool:
	return ceili(float(price.get("sand_s", 0.0))) > 0


## Cena bez żadnej waluty, piasku, Złomu i kryształów.
static func is_free(price: Dictionary) -> bool:
	if has_sand(price):
		return false
	for k: String in ["blood", "souls", "scrap", "crystals"]:
		if int(price.get(k, 0)) > 0:
			return false
	return true


## Krótka cena do przycisku/podpisu (`BUY · {sand}`): piasek `m:ss`; bez piasku – waluty i Złom (`15 BLOOD`);
## cena zerowa – `FREE` (Q-116, D83). Liczby tylko z `price` węzła (F9).
static func price_short(price: Dictionary) -> String:
	if has_sand(price):
		return sand_text(price)
	if is_free(price):
		return TranslationServer.translate("UI_PRICE_FREE")
	var parts: Array[String] = []
	for k: Array in [["blood", "HUD_BLOOD"], ["souls", "HUD_SOULS"], ["scrap", "HUD_SCRAP"]]:
		if int(price.get(k[0], 0)) > 0:
			parts.append("%d %s" % [int(price[k[0]]), TranslationServer.translate(k[1])])
	return " · ".join(parts)


## `{n} SLOT` / `{n} SLOTS` (Gniazda bryły).
static func slots_text(n: int) -> String:
	return TranslationServer.translate("UI_SLOTS_FMT" if n == 1 else "UI_SLOTS_PL_FMT").format({"n": n})


## Linia `VERDICT · TIER II · 2 SLOTS`.
static func line_text(n: Dictionary) -> String:
	var t := int(n.get("tier", 1))
	var tier := TranslationServer.translate("UI_SCHEM_TIER_FMT").format({
		"t": TranslationServer.translate(TIER_KEYS[clampi(t, 1, 3)])})
	return "%s · %s · %s" % [family_name(str(n.get("family", ""))), tier, slots_text(int(n.get("slot_size", 1)))]


## Opis Maszyny (`desc_args` snapshotu) + reguła szczególna (`TextFmt.text(def, "rule_key")` – Q-095, Q-107).
static func desc_text(n: Dictionary) -> String:
	var t := TranslationServer.translate(str(n.get("desc_key", ""))).format(n.get("desc_args", {}))
	var def := DB.machine(StringName(str(n.get("machine", "")))) as MachineDef
	if def != null and def.rule_key != "":
		t += " " + TextFmt.text(def, "rule_key")
	return t


## Cel węzła (Q-107): [[tekst, ma, potrzeba]] – `SCHEM_GOAL_FAMILY_FMT` + tier III `SCHEM_GOAL_LOOT_<F>_FMT`.
static func goal_lines(n: Dictionary) -> Array:
	var g: Dictionary = n.get("goal", {})
	var fam := str(g.get("family", n.get("family", "")))
	var out: Array = []
	if int(g.get("victims_need", 0)) > 0:
		out.append([TranslationServer.translate("SCHEM_GOAL_FAMILY_FMT").format({"family": family_name(fam),
			"n": int(g.get("victims", 0)), "max": int(g.get("victims_need", 0))}),
			int(g.get("victims", 0)), int(g.get("victims_need", 0))])
	if int(g.get("loot_need", 0)) > 0:
		out.append([TranslationServer.translate("SCHEM_GOAL_LOOT_%s_FMT" % fam.to_upper()).format({
			"n": int(g.get("loot", 0)), "max": int(g.get("loot_need", 0))}),
			int(g.get("loot", 0)), int(g.get("loot_need", 0))])
	return out


## E1: cel pełnym zdaniem (`Kill or spare 30 victims in verdict machines`) – [[tekst, ma, potrzeba]]; Trofea/Ocaleni
## tier III – dotychczasowe linie `SCHEM_GOAL_LOOT_<F>_FMT`.
static func goal_full_lines(n: Dictionary) -> Array:
	var g: Dictionary = n.get("goal", {})
	var fam := str(g.get("family", n.get("family", "")))
	var out: Array = []
	for line: Array in goal_lines(n):
		out.append(line)
	if int(g.get("victims_need", 0)) > 0 and not out.is_empty():
		out[0] = [TranslationServer.translate("SCHEM_GOAL_FULL_FMT").format({"family": family_name(fam).to_lower(),
			"max": int(g.get("victims_need", 0))}), int(g.get("victims", 0)), int(g.get("victims_need", 0))]
	return out


## Tooltip węzła: nazwa · stan, cel (gdy niespełniony i niekupiony).
static func tooltip(n: Dictionary) -> String:
	var t := "%s · %s" % [name_of(n), status_text(n)]
	if str(n.get("state", "")) != "bought" and not bool(n.get("legendary", false)):
		for line: Array in goal_lines(n):
			t += "\n" + str(line[0])
	return t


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


## Pasek postępu `.sx-bar` + `34 / 30` (Silkscreen 24).
static func goal_bar(have: int, need: int) -> HBoxContainer:
	var row := UiBits.hbox(12)
	var bar := box(Pal.VOID_2, 3, Vector4(3, 3, 3, 3))
	bar.custom_minimum_size = Vector2(0, 18)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fill_holder := Control.new()
	fill_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := ColorRect.new()
	fill.color = Pal.FLESH
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.anchor_bottom = 1.0
	fill.anchor_right = clampf(float(have) / maxf(1.0, float(need)), 0.0, 1.0)
	fill_holder.add_child(fill)
	bar.add_child(fill_holder)
	row.add_child(bar)
	row.add_child(UiBits.label("%d / %d" % [have, need], &"LabelTitle"))
	return row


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


## Koszt plakietkami (Warsztat, MASZYNY, Stół): piasek `m:ss`, Krew, Dusze, Złom, kryształ (`crystal_any`); brak
## środków danej waluty (`why` = `no_sand` / `no_blood` / `no_souls` / `no_scrap` / `no_crystal`) – ramka i liczba
## `alarm` (F9). `big` – ikona w kadrze 24×28 + Silkscreen 24, ramka `ink` (karta-pergamin MASZYN); inaczej
## ikona ×1 + Silkscreen 16, ramka `panel` (Warsztat). Wspólne od 18.12.2026 (przegląd zakładek).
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
			row.add_child(cost_chip(k[1], str(int(cost[k[0]])), why == k[2], big))
	return row


static func cost_chip(icon_id: StringName, text: String, poor: bool, big := true) -> PanelContainer:
	var c := box(Pal.VOID, 2, Vector4(6, 2, 8, 2), Pal.ALARM if poor else (Pal.INK if big else Pal.PANEL))
	var r := UiBits.hbox(6)
	r.add_child(UiAssets.boxed(icon_id, Vector2(24, 28)) if big else UiBits.icon(icon_id, 1))
	r.add_child(UiBits.label(text, &"LabelTitle" if big else &"LabelLabel", Pal.ALARM if poor else Pal.BONE))
	c.add_child(r)
	return c


## Plakietka z samym tekstem (FREE, cykl, rodzina…): tło `void`, krawędź `edge`, Silkscreen 16.
static func text_chip(text: String, edge: Color = Pal.INK, color: Variant = Pal.BONE) -> PanelContainer:
	var c := box(Pal.VOID, 2, Vector4(10, 4, 10, 4), edge)
	c.add_child(UiBits.label(text, &"LabelLabel", color))
	return c


## Budowa Maszyny z akcji `build_machine` z available_actions (Warsztat, MASZYNY): tylko `GameAPI.decide`.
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


## Maszyna (sprite spoczynku) w Warsztacie i na Stole: v3 `<art_id>` (192×192, ×0,5 = 96 px) z wariantem krwi;
## `mult` – powiększenie względem pola 96 px (pixel art: skala z manifestu × mult).
static func machine_art(art_id: StringName, mult := 1.0) -> TextureRect:
	return art(art_id, 0, mult)
