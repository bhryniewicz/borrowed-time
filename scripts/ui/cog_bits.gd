# Klocki drzewka Maszyny (M10; spec docs/grafika/ekrany/upgrade_tree.md): teksty węzła (nazwa, premia, wartość
# z jednostką), kolory rang, ikony – wyłącznie z definicji węzła (`MachineNodeDef.to_json()` / `preview` akcji
# `buy_upgrade`) i pól `shown`/`unit`/`total` systemu. UI nie liczy premii (F9): `shown` i `total.shown_*` są z danych.
# Teksty Projektanta (`NODE_*`, `STAT_*`) mogą jeszcze nie istnieć – wtedy kod premii wielkimi literami.
class_name CogBits
extends RefCounted

const ROMAN: Array[String] = ["", "I", "II", "III", "IV", "V"]
## Rozmiar kadru zębatki (px rysunku) i płytki wg `kind`.
const CANVAS := {"normal": 32, "notable": 40, "keystone": 48, "hub": 60}
const PLATE := {"normal": 24, "notable": 30, "keystone": 34}
## v3: kadr ikony premii na płytce (px rysunku) – malowany kafel 128×128 wypełnia płytkę bez nitowanej ramki.
const ICON_IN := {"normal": 20, "notable": 26, "keystone": 30}
const BRANCHES: Array[String] = ["drive", "spring", "hook", "floor"]


static func kind_of(n: Dictionary) -> String:
	var k := str(n.get("kind", "normal"))
	return k if CANVAS.has(k) else "normal"


static func canvas_of(n: Dictionary) -> int:
	return int(CANVAS[kind_of(n)])


static func is_hub(n: Dictionary) -> bool:
	return str(n.get("kind", "")) == "hub"


## Ranga I–V → kolor ramki płytki (README systemu: `ash-light`, `flesh-dark`, `flesh`, `blood`, `alarm`).
static func rank_color(rank: int) -> Color:
	return [Pal.ASH_LIGHT, Pal.ASH_LIGHT, Pal.FLESH_DARK, Pal.FLESH, Pal.BLOOD, Pal.ALARM][clampi(rank, 0, 5)]


## Ramka zablokowanej płytki: `panel`, dla rangi IV–V `scab` (README SchemNode).
static func locked_frame(rank: int) -> Color:
	return Pal.SCAB if rank >= 4 else Pal.PANEL


static func _tr_or(key: String, fallback: String) -> String:
	var t := TranslationServer.translate(key)
	return fallback if t == key or t == "" else t


## Nazwa premii: najpierw etykieta statu węzła `UI_UT_STAT_<STAT>` (D269 – w torze każdy pierścień ma inny stat, a suma
## `total` liczy się po stacie), potem `STAT_<CODE>_NAME` (Projektant), etykieta toru `UI_UT_LANE_<CODE>`, kod.
static func stat_name(n: Dictionary) -> String:
	var code := str(n.get("code", ""))
	var by_code := _tr_or("STAT_%s_NAME" % code.to_upper(), _tr_or("UI_UT_LANE_%s" % code.to_upper(), code.to_upper()))
	var st := str(n.get("stat", ""))
	return by_code if st == "" else _tr_or("UI_UT_STAT_%s" % st.to_upper(), by_code)


## Opis premii: `STAT_<CODE>_DESC` z `{v}` = `shown` węzła (Projektant, Q-194); bez tekstu – pusty.
## Krótka nazwa premii do kolumny TOTALS (`UI_UT_SHORT_<KOD>` – etykieta ekranu ≤ 10 znaków); brak – pełna.
static func short_name(n: Dictionary) -> String:
	var code := str(n.get("code", ""))
	return _tr_or("UI_UT_SHORT_%s" % code.to_upper(), stat_name(n))


## Krótka nazwa statu z `extra` węzła (drugi mod, np. limit zabójstw ŁAŃCUCHA OKUPU): `UI_UT_SHORT_STAT_<STAT>`
## (etykieta ekranu ≤ 10 znaków); brak – id statu wielkimi literami.
static func extra_short_name(stat: String) -> String:
	return _tr_or("UI_UT_SHORT_STAT_%s" % stat.to_upper(), stat.to_upper())


## Opis węzła: własny `NODE_<ID>_DESC` (gdy jest – np. węzeł z `extra`), inaczej `STAT_<KOD>_DESC`.
## Spec (perki/02 §4.4): `{v}` = `shown`, `{x<i>}` = `extra[i].shown` – liczby z danych (TextFmt), bez reguł.
static func stat_desc(n: Dictionary) -> String:
	var spec := {"v": ["@shown", "num"]}
	var node_key := "NODE_%s_DESC" % str(n.get("id", "")).to_upper()
	if str(n.get("id", "")) != "" and TranslationServer.translate(node_key) != node_key:
		var extra: Array = n.get("extra", [])
		for i in extra.size():
			spec["x%d" % i] = ["@extra.%d.shown" % i, "num"]
		return TextFmt.desc(node_key, spec, n)
	var key := "STAT_%s_DESC" % str(n.get("code", "")).to_upper()
	if TranslationServer.translate(key) == key:
		return ""
	return TextFmt.desc(key, spec, n)


## Nazwa węzła: `NODE_*_NAME`; zwykłe węzły bez własnej nazwy – nazwa premii.
static func name_of(n: Dictionary) -> String:
	if is_hub(n):
		return _tr_or(str(n.get("name_key", "")), TranslationServer.translate("UI_UT_HUB"))
	return _tr_or(str(n.get("name_key", "")), stat_name(n))


## Czy węzeł ma własną nazwę do podpisu na drzewku (NOTABLE, KEYSTONE).
static func has_title(n: Dictionary) -> bool:
	return kind_of(n) in ["notable", "keystone"]


static func branch_name(b: String) -> String:
	return TranslationServer.translate("UI_UT_BRANCH_%s" % b.to_upper()) if b != "" else ""


static func _signed(v: float) -> String:
	return ("+" if v > 0.0 else "") + TextFmt.fmt(v, "num")


## Wartość w jednostkach tabeli: `+3%`, `-2 S`, `+1`, `1/5 ×2` (krótko, plakietka) / `EVERY 5TH WAVE ×2`.
static func value_text(shown: float, unit: String, short := true) -> String:
	match unit:
		"%", "pts":
			return _signed(shown) + "%"
		"s":
			return _signed(shown) + " S"
		"count":
			return _signed(shown)
		"step":
			return TranslationServer.translate("UI_UT_STEP_FMT").format({"n": TextFmt.fmt(shown, "num")}) \
				if not short else _signed(shown)
		"nth":
			return TranslationServer.translate("UI_UT_NTH_SHORT_FMT" if short else "UI_UT_NTH_FMT").format(
				{"n": TextFmt.fmt(shown, "num")})
	return "" if is_zero_approx(shown) else TextFmt.fmt(shown, "num")


static func node_value(n: Dictionary, short := true) -> String:
	return value_text(float(n.get("shown", 0.0)), str(n.get("unit", "")), short)


## Przelicznik wkładu statu (jak `totals()`) na jednostki tabeli – z definicji węzła (shown / delta), bez reguł.
static func shown_scale(n: Dictionary) -> float:
	var v := float(n.get("value", 0.0))
	var delta := v - 1.0 if str(n.get("op", "")) == "mult" else v
	return float(n.get("shown", 0.0)) / delta if not is_zero_approx(delta) else 1.0


static func icon_id(n: Dictionary) -> StringName:
	return StringName(str(n.get("icon_id", "icon_cog_hub")))


static func price_text(sand_s: float) -> String:
	return TextFmt.fmt(sand_s, "mmss")


## Plakietka pod węzłem: tło `void-2`, krawędź 3 px `panel` (v3), Silkscreen 16.
## Ikona w kadrze `icon_px` (px ekranu; domyślnie klepsydra 7×8 ×2) – rozmiar nie zależy od rozdzielczości grafiki.
static func plaque(text: String, color: Color, icon: StringName = &"", icon_px := Vector2(14, 16)) -> PanelContainer:
	var p := SchemBits.box(Pal.VOID_2, 3, Vector4(10, 3, 10, 3), Pal.PANEL)  # E5b: ramka v3 `panel` 3 px
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := UiBits.hbox(6)
	if icon != &"":
		r.add_child(UiAssets.boxed(icon, icon_px))
	r.add_child(UiBits.label(text, &"LabelLabel", color))
	p.add_child(r)
	return p


# --- ceny w walutach (D255, Q-317) ------------------------------------------------------------------------------
## Waluta ceny → ikona (kropla Krwi, płomyk Duszy, klepsydra piasku).
const CUR_ICON := {"blood": &"icon_blood", "souls": &"icon_soul", "sand": &"ui_hourglass_small"}
## Kadr ikony w chipie (px ekranu; proporcje plików v3: kropla 4:5, dusza 1:1, klepsydra 7:8).
const CUR_ICON_PX := {"blood": Vector2(13, 16), "souls": Vector2(16, 16), "sand": Vector2(14, 16)}


## Kolor ramki chipu wg waluty (legenda ekranu: RED = BLOOD, WHITE = SOULS; piasek `flesh` – czas).
static func currency_ring(cur: String) -> Color:
	return {"blood": Pal.BLOOD, "souls": Pal.BONE, "sand": Pal.FLESH}.get(cur, Pal.PANEL)


## Powód `need_*` (available_actions) → waluta, której brakuje ("" – brak / inny powód).
static func short_of(why: String) -> String:
	return {"need_blood": "blood", "need_souls": "souls", "need_sand": "sand", "no_sand": "sand"}.get(why, "")


## Kwota chipu: Krew/Dusze liczbą, piasek `m:ss`; dopłata piasku z plusem (`+0:15`).
static func cost_text(cur: String, amount: float, surcharge := false) -> String:
	if cur == "sand":
		return ("+" if surcharge else "") + price_text(amount)
	return str(int(amount))


## Chip ceny: tło `void-2`, ramka 3 px w kolorze waluty, ikona + kwota (Silkscreen 16; brak środków – liczba
## `alarm`, jak na Ladzie).
static func cost_chip(cur: String, amount: float, short: bool, surcharge := false, style := &"LabelLabel",
		icon_scale := 1.0) -> PanelContainer:
	var p := SchemBits.box(Pal.VOID_2, 3, Vector4(8, 3, 10, 3), currency_ring(cur))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := UiBits.hbox(6)
	r.add_child(UiAssets.boxed(CUR_ICON.get(cur, &"ui_hourglass_small"),
		(CUR_ICON_PX.get(cur, Vector2(14, 16)) as Vector2) * icon_scale))
	r.add_child(UiBits.label(cost_text(cur, amount, surcharge), style, Pal.ALARM if short else Pal.BONE))
	p.add_child(r)
	p.tooltip_text = TranslationServer.translate("UI_UT_CUR_%s" % cur.to_upper())
	return p


## Wiersz chipów ceny węzła z `cost` {blood, souls, sand_s} systemu (D255): chip waluty gałęzi + osobny mały chip
## dopłaty piasku (NOTABLE / KEYSTONE). Tryb `formula` (cena tylko w piasku) – jeden chip piasku bez plusa.
## `why` – powód z available_actions (need_blood / need_souls / need_sand → ta liczba `alarm`).
static func cost_row(n: Dictionary, why := "", style := &"LabelLabel", icon_scale := 1.0) -> HBoxContainer:
	var row := UiBits.hbox(6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c: Dictionary = n.get("cost", {})
	var short := short_of(why)
	var main := false
	for cur: String in ["blood", "souls"]:
		if int(c.get(cur, 0)) > 0:
			row.add_child(cost_chip(cur, int(c[cur]), short == cur, false, style, icon_scale))
			main = true
	var sand := float(c.get("sand_s", n.get("price", 0)))
	if sand > 0.0 or not main:
		row.add_child(cost_chip("sand", sand, short == "sand", main, style, icon_scale))
	return row
