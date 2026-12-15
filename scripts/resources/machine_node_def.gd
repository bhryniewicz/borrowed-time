# Wezel (zebatka) drzewka Maszyny – data/upgrade_nodes/<id>.tres (M10, U1, D3, perki/02 §2, §4.1).
# Pliki GENEROWANE: tools/data/gen_upgrade_nodes.py z tabeli docs/perki/02_drzewko_maszyny.md (D39; do czasu tabeli
# D269 – szkielet tests/fixtures/upgrade_nodes_skeleton.md) – nie edytuj recznie (zmiana tabeli = regeneracja).
# D269 (21.11.2026): 4 galezie × 5 pierscieni × 3 tory + KEYSTONE = 64, waluta per wezel (currency), styl plytki
# (style) i wezly planowane (planned – efekt zamowiony, wezel widoczny i niekupowalny, nie blokuje toru).
# Klasa – Mechanik; tresc (stat, wartosc, nazwa) – Projektant perkow.
# Kod nie zalezy od tresci: stat to StringName z data/stats.json, efekt nakladany przez EffectSystem (typ
# upgrade_stat_mod, zrodlo node:<id>). Stan wezla (installed/available/poor/locked) liczy UpgradeTreeSystem.
# Specyfikacja: docs/mechaniki/03_maszyny.md §11, docs/mechaniki/API.md §2.5.
class_name MachineNodeDef
extends Resource

const BRANCHES: Array[StringName] = [&"drive", &"spring", &"hook", &"floor"]
const KINDS: Array[StringName] = [&"hub", &"normal", &"notable", &"keystone"]
const OPS: Array[StringName] = [&"add", &"mult", &"layer", &"set"]
const STATUSES: Array[StringName] = [&"placeholder", &"draft", &"ready"]
## D269: charakter wezla (ksztalt plytki – Grafik): flat (plaski, kolo) | cond (warunkowy, szesciokat) | flaw (z wada,
## kwadrat) | notable | keystone. Hub: pusty.
const STYLES: Array[StringName] = [&"flat", &"cond", &"flaw", &"notable", &"keystone"]
const NORMAL_STYLES: Array[StringName] = [&"flat", &"cond", &"flaw"]
const CURRENCIES: Array[StringName] = [&"blood", &"souls"]
const STATUS_IMPLEMENTED := "implemented"
const MAX_RANK := 5
const LANES := 3

## drive_tm_3, spring_so_3 (NOTABLE), hook_keystone, hub (D269: <gałąź>_<tor>_<k>).
@export var id: StringName = &""
## drive | spring | hook | floor (hub: pusty).
@export var branch: StringName = &""
## Tor 0–2; -1 = keystone i hub.
@export var lane: int = -1
## Pierscien k (odleglosc od napedu, 0 = pierwszy); keystone = dlugosc galezi; hub = -1.
@export var ring: int = -1
## hub | normal | notable | keystone.
@export var kind: StringName = &"normal"
## D269: flat | cond | flaw | notable | keystone (STYLES; notable/keystone = kind). Hub: pusty.
@export var style: StringName = &"flat"
## D269 etap 1: wezel [N] – efekt zamowiony u Mechanika (stat spoza rejestru albo typ planned w effects_catalog.json).
## Widoczny w drzewku, niekupowalny (stan/powod planned), NIE blokuje toru (UpgradeTreeSystem.reachable traktuje go
## jak spelniony, gdy sam jest osiagalny). Zdjecie flagi = wezel kupowalny (wtedy efekty musza byc implemented).
@export var planned: bool = false
## Ranga I–V (kolor ramki: ash-light, flesh-dark, flesh, blood, alarm); hub 0.
@export_range(0, 5) var rank: int = 1
## Kod toru (hs, sp, dc, bc, bl, tt, rg, wv, so, tr, sv, at) albo keystone/notable – teksty STAT_<KOD>_*.
@export var code: StringName = &""
## D269 (21.11.2026; zastepuje D255 currency_by_branch): waluta ceny PER WEZEL – blood | souls (kolumna cur tabeli).
@export var currency: StringName = &""
## Dokladnie jedno z cost_blood / cost_souls > 0 (= currency); cost_sand_s = doplata piasku (NOTABLE 15 s, KEYSTONE
## 45 s, zwykle 0). Generator wpisuje cene trybu currency (balance.json → upgrade_tree.ring_cost_<waluta>[k],
## notable_cost_*, keystone_cost_*); UpgradeTreeSystem bierze ceny z tych pol tylko przy price_mode = "node". # ROBOCZE
@export var cost_blood: int = 0
@export var cost_souls: int = 0
@export var cost_sand_s: int = 0
## Glowny efekt: stat z rejestru, op add|mult|set, wartosc w jednostkach statu (mult 0.98 = −2%). # ROBOCZE (D3)
@export var stat: StringName = &""
@export var op: StringName = &"add"
@export var value: float = 0.0
## Ta sama premia „po ludzku” (UI, tabela): shown −2 + unit "%" -> „−2%”. unit: % | pts | s | count | step | nth.
@export var shown: float = 0.0
@export var unit: String = ""
## Dodatkowe mody (wezel z kilkoma statami, D145 wariant B): [{stat, op, value, shown?, unit?}].
@export var extra: Array[Dictionary] = []
## Sasiedzi po rurach (wzdluz toru, poprzecznie co drugi pierscien, hub ↔ k=0, keystone ↔ konce torow). Lista
## symetryczna (rysunek rur, nawigacja klawiatura); kierunek – one_way_to, warunki – requires_all.
@export var neighbors: Array[StringName] = []
## Z1 (decyzja autora 14.11.2026 feedback): rury jednokierunkowe – sasiedzi, do ktorych piasek plynie TYLKO z tego
## wezla (wejscie do tego wezla od nich zablokowane): bok -> srodek na pierscieniach poprzecznych, koniec toru ->
## keystone. Podzbior neighbors.
@export var one_way_to: Array[StringName] = []
## Z1: wezel otwiera sie dopiero, gdy WSZYSTKIE z listy sa zainstalowane (oprocz rury z neighbors) – tor srodkowy
## na pierscieniach poprzecznych 2, 4, 6: poprzednik w torze + wezly tego pierscienia z obu torow bocznych.
@export var requires_all: Array[StringName] = []
## Z2: dowolne efekty z data/effects_catalog.json wykonywane przy zakupie (EffectSystem.apply_effect, zrodlo
## node:<id>) – obok modow stat/extra, np. [{"type": "counter_item_unlock", "item": "press"}].
@export var effects: Array[Dictionary] = []
@export var name_key: String = ""
## Ikona 16×16 w data/assets.json (Grafik).
@export var icon_id: StringName = &""
## Pozycja na rysunku 960×700 (×3 na ekranie; perki/02 §2.4) i rozmiar zebatki (16/24/32/48).
@export var pos: Vector2 = Vector2.ZERO
@export var gear_size: int = 24
## placeholder (kupuje sie i nic nie zmienia) | draft | ready.
@export var status: StringName = &"draft"
@export_multiline var note: String = ""


func source() -> StringName:
	return StringName("node:%s" % id)


func is_hub() -> bool:
	return kind == &"hub"


## D269: wezel warunkowy (style cond) – UI pokazuje zeton stanu (nodes[].active/.counter).
func is_conditional() -> bool:
	return style == &"cond"


## Typy efektow wezla razem z zagniezdzonymi (event_hook / periodic → effect) – kontrola katalogu.
func effect_types() -> Array[String]:
	var out: Array[String] = []
	for e in effects:
		out.append(str(e.get("type", "")))
		var inner: Variant = e.get("effect", null)
		if inner is Dictionary:
			out.append(str((inner as Dictionary).get("type", "")))
	return out


## Wszystkie mody wezla: glowny + extra (bez glownego przy pustym stat).
func mods() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if stat != &"":
		out.append({"stat": stat, "op": op, "value": value, "shown": shown, "unit": unit})
	for e in extra:
		out.append({"stat": StringName(str(e.get("stat", ""))), "op": StringName(str(e.get("op", "add"))),
			"value": float(e.get("value", 0.0)), "shown": float(e.get("shown", 0.0)), "unit": str(e.get("unit", ""))})
	return out


func to_json() -> Dictionary:
	return {
		"id": String(id), "branch": String(branch), "lane": lane, "ring": ring, "kind": String(kind), "rank": rank,
		"style": String(style), "planned": planned, "currency": String(currency),
		"code": String(code), "stat": String(stat), "op": String(op), "value": value, "shown": shown, "unit": unit,
		"extra": extra.duplicate(true), "neighbors": neighbors.map(func(n: StringName) -> String: return String(n)),
		"one_way_to": one_way_to.map(func(n: StringName) -> String: return String(n)),
		"requires_all": requires_all.map(func(n: StringName) -> String: return String(n)),
		"effects": effects.duplicate(true),
		"name_key": name_key, "icon_id": String(icon_id), "pos": [pos.x, pos.y], "gear_size": gear_size,
		"status": String(status), "cost_blood": cost_blood, "cost_souls": cost_souls, "cost_sand_s": cost_sand_s,
	}


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id == &"":
		out.append("brak id")
	if not KINDS.has(kind):
		out.append("kind '%s' spoza %s" % [kind, KINDS])
	if not STATUSES.has(status):
		out.append("status '%s' spoza %s" % [status, STATUSES])
	if kind == &"hub":
		if branch != &"" or stat != &"" or cost_sand_s != 0 or cost_blood != 0 or cost_souls != 0 or planned:
			out.append("hub bez galezi, statu, ceny i planned")
		return out
	if not STYLES.has(style):
		out.append("style '%s' spoza %s" % [style, STYLES])
	elif kind == &"normal" and not NORMAL_STYLES.has(style):
		out.append("wezel normal ma style flat | cond | flaw (jest '%s')" % style)
	elif kind != &"normal" and style != kind:
		out.append("%s ma style %s (jest '%s')" % [kind, kind, style])
	if not CURRENCIES.has(currency):
		out.append("currency '%s' spoza %s (D269)" % [currency, CURRENCIES])
	elif (currency == &"blood" and cost_souls > 0) or (currency == &"souls" and cost_blood > 0):
		out.append("cena w innej walucie niz currency '%s'" % currency)
	if not BRANCHES.has(branch):
		out.append("branch '%s' spoza %s" % [branch, BRANCHES])
	if kind == &"keystone":
		if lane != -1:
			out.append("keystone ma lane -1")
	elif lane < 0 or lane >= LANES:
		out.append("lane %d poza 0–%d" % [lane, LANES - 1])
	if ring < 0:
		out.append("ring < 0")
	if rank < 1 or rank > MAX_RANK:
		out.append("rank %d poza 1–%d" % [rank, MAX_RANK])
	if cost_blood < 0 or cost_souls < 0 or cost_sand_s < 0:
		out.append("ujemna cena")
	if (cost_blood > 0) == (cost_souls > 0):
		out.append("cena w dokladnie jednej walucie (cost_blood albo cost_souls > 0 – D255)")
	if neighbors.is_empty():
		out.append("brak sasiadow")
	if neighbors.has(id):
		out.append("wezel sasiaduje sam ze soba")
	for n in one_way_to:
		if not neighbors.has(n):
			out.append("one_way_to '%s' spoza neighbors" % n)
	if requires_all.has(id):
		out.append("wezel wymaga sam siebie (requires_all)")
	for e in effects:
		if str(e.get("type", "")) == "":
			out.append("efekt bez type")
	# D269: kupowalny wezel tylko z efektami implemented; planowany – typy musza byc w katalogu (planned albo
	# implemented). Staty spoza rejestru (zamowione) sprawdza DB._validate_m10 (planowanym wolno).
	var catalog := _catalog_status()
	if not catalog.is_empty():
		for t in effect_types():
			if t == "":
				continue
			if not catalog.has(t):
				out.append("efekt '%s' spoza effects_catalog.json" % t)
			elif not planned and catalog[t] != STATUS_IMPLEMENTED:
				out.append("kupowalny wezel z efektem '%s' (%s) – ustaw planned albo zaimplementuj" % [t, catalog[t]])
	for m in mods():
		if not OPS.has(StringName(str(m["op"]))):
			out.append("op '%s' spoza %s" % [m["op"], OPS])
	if status != &"placeholder" and stat == &"" and effects.is_empty():
		out.append("wezel %s bez statu i efektow (status placeholder albo stat/effects)" % status)
	if name_key == "":
		out.append("brak name_key")
	return out


## {typ: status} z data/effects_catalog.json (pusty, gdy DB jeszcze bez katalogu).
static func _catalog_status() -> Dictionary:
	var out := {}
	for e: Variant in DB.effects:
		if e is Dictionary:
			out[str((e as Dictionary).get("id", ""))] = str((e as Dictionary).get("status", ""))
	return out
