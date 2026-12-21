# Automat 3×3 w prawym panelu Piwnicy (decyzja autora 16.12.2026; tlo: docs/automat/AUTOMAT.md §3).
# Akcja pull_lever -> spin(): koszt reels.cost_sand s piasku, cols × rows pol losowanych niezaleznie wagami
# (strumien Rng &"reels"), linia trafiona = wszystkie pola linii z tym samym symbolem placacym (res + amount z danych).
# Linie (reels.lines, listy indeksow pol): 3 wiersze, 2 przekatne, 3 kolumny (kolumna = jeden beben; zyczenie autora
# 19.12.2026) – wszystkie liczone tak samo (wyplata, tier_huge_lines, moc klasy, okrzyki, Ocalony, respin).
# Symbol scatter (seal): >= reels.scatter_min gdziekolwiek = wygrana "bonus" (na razie bez wyplaty, line -1).
# Wyplaty: Krew/Dusze przez Run.earn (currency_changed), piasek przez Hourglass.add_sand (sand_added) – zrodlo "reels".
# Moc klasy (czaszka; ReelClassPower w polu class_power, akcja reels_class_power): uzbrojone efekty rozlicza
# spin_normal (_armed_effect), Cofnij beben – _respin. Opis regul: scripts/systems/reel_class_power.gd.
# Logika natychmiastowa (animacja, blokada wajchy i dzwieki – UI). Nie tickuje (poza Run.systems, jak HandSystem).
# Wszystkie liczby: DB.balance reels.* (ROBOCZE). Zdarzenie reels_spun.
# Maszyna bonusowa (reels.bonus, zyczenie autora 16.12.2026): wyzwalacze reels.bonus.triggers – zwykly spin z
# tier >= tier_min (domyslnie wielka wygrana, tier 3) albo trafiona linia 3× sym_line ("" = wylaczone); wygrana
# placi swoje -> mode "bonus" na reels.bonus.spins darmowych spinow. Ta sama akcja pull_lever bez kosztu
# kreci reels.bonus.reel_count (3) bebny, po jednym symbolu z osobnego worka nagrod (strumien &"reels_bonus"; zyczenie
# autora 17.12.2026): kazdy beben placi swoja nagrode (× 1), trojka (wszystkie takie same) = kazda × line_mult.
# Po ostatnim spinie mode wraca do "normal".
# Zdarzenie reels_bonus_spun. Tryb przetrwa zapis zycia (pola skryptu -> SaveCodec).
# Ocalony na bebnach (zyczenie autora 17.12.2026): linia 3× symbol z res "survivor" (reels.symbols, id survivor) =
# wygrana {res survivor, amount = liczba Ocalonych} bez waluty; kazdy Ocalony czeka (survivor_pending) na wybor
# gracza akcja reels_survivor_pick {target executioner|confessor|alembic}: Kat / Spowiednik = darmowa rekrutacja
# istniejaca sciezka (SurvivorSystem.spawn_external + HelperSystem.recruit free), Alembik = SurvivorSystem.decide
# (pierwszy wolny kociol; wycena Dusz reels.survivor.souls_value). Dostepnosc jak przy karcie Ocalonego
# (HelperSystem.can_add_class / wolny kociol). Dopoki pending > 0 w trybie normal, pull_lever wylaczone
# (reels_survivor_pending); w trybie bonus najpierw bonus (wybor wylaczony – reels_bonus_first). Gdy przy spinie
# zadna z 3 opcji nie jest dostepna, Ocalony idzie domyslna trasa karty (Chor → kociol → Prog; reels_spun
# .survivor_routed) – bez martwego punktu; to samo dla zaleglych, gdy opcje zgasly (pull_lever wtedy wlaczone).
# Pauzy piasku (logika, ReelPause.sync po kazdej zmianie): tryb bonus -> Hourglass.PAUSE_REELS_BONUS, czekajacy
# Ocalony (survivor_pending > 0) -> PAUSE_REELS_SURVIVOR; UI doklada tylko wlasne pauzy animacji (*_ANIM).
# Okrzyki nad automatem (kontrakt art/anim_v3/reels_bonus_src/okrzyki/README.md „Eskalacja”; UI nie liczy regul):
# streak = zwykle spiny z wygrana pod rzad (pusty zeruje, bonus nie rusza); shout_for() -> shout_tier 0–4,
# shout_mult (pieczec ×N, 0 = brak), shout_mult_src (skad mult: streak|payout|seal, "" = brak), shout_streak.
# Liczby: reels.shout.* (ROBOCZE).
class_name ReelSystem
extends RefCounted

const STREAM: StringName = &"reels"
const STREAM_BONUS: StringName = &"reels_bonus"
## Tryb automatu (snapshot reels.mode, decide().result.mode).
const MODE_NORMAL := "normal"
const MODE_BONUS := "bonus"
## Nagroda bonusu: darmowe odblokowanie schematu (SchematicSystem.grant, zrodlo reels).
const RES_SCHEMATIC := "schematic"
const ACTION_PULL: StringName = &"pull_lever"
## kind akcji pull_lever – boty go pomijaja (BotBase.allow_reels), wiec automat nie zmienia przebiegu symulacji.
const KIND: StringName = &"reels"
const WHY_DISABLED: StringName = &"reels_disabled"
const WHY_NO_SAND: StringName = &"no_sand"
## Zrodla w currency_changed / sand_added / sand_removed.
const SOURCE_WIN: StringName = &"reels"
const SOURCE_COST: StringName = &"reels_spin"
## Waluty wygranej (kontrakt reels_spun.wins[].res).
const RES_BLOOD := "blood"
const RES_SOULS := "souls"
const RES_SAND := "sand"
const RES_BONUS := "bonus"
## Linia ocalonych (reels_spun.wins[].res; amount = liczba Ocalonych do wyboru).
const RES_SURVIVOR := "survivor"
## Akcja wyboru losu Ocalonego z automatu i cele (params.target; snapshot reels.survivor_options[].id).
const ACTION_SURVIVOR_PICK: StringName = &"reels_survivor_pick"
const TARGET_EXECUTIONER := "executioner"
const TARGET_CONFESSOR := "confessor"
const TARGET_ALEMBIC := "alembic"
const SURVIVOR_TARGETS: Array[String] = [TARGET_EXECUTIONER, TARGET_CONFESSOR, TARGET_ALEMBIC]
const WHY_SURVIVOR_PENDING: StringName = &"reels_survivor_pending"
const WHY_BONUS_FIRST: StringName = &"reels_bonus_first"
## Poziomy wygranej (reels_spun.tier).
const TIER_NONE := 0
const TIER_SMALL := 1
const TIER_BIG := 2
const TIER_HUGE := 3
## Zakres poziomu okrzyku wygranej (reels_spun.wins[].grade; wartosci per symbol w danych).
const GRADE_MIN := 1
const GRADE_MAX := 3
## Poziomy okrzyku spinu (reels_spun.shout_tier): 0 brak (pusty spin, Wielki Strzal, bonus), 1–3 z grade, 4 eskalacja.
const SHOUT_NONE := 0
const SHOUT_TOP := 3
const SHOUT_ESCALATED := 4
## Zrodlo mnoznika okrzyku (reels_spun.shout_mult_src): seria, wyplata linii ponad baze, linia + pieczecie.
const SHOUT_SRC_STREAK := "streak"
const SHOUT_SRC_PAYOUT := "payout"
const SHOUT_SRC_SEAL := "seal"

## Ostatnia siatka (id symboli wierszami; pusta przed pierwszym spinem) i trafione linie (indeksy reels.lines).
var grid: Array[String] = []
var hit_lines: Array[int] = []
## Ostatnie wygrane (ksztalt jak reels_spun.wins), suma i poziom.
var last_wins: Array = []
var last_total: Dictionary = _zero_total()
var last_tier: int = TIER_NONE
## Liczba spinow w tym zyciu.
var spins: int = 0
## Tryb (MODE_NORMAL / MODE_BONUS), pozostale darmowe spiny bonusu i licznik spinow bonusowych w zyciu.
var mode: String = MODE_NORMAL
var bonus_spins_left: int = 0
var bonus_spin_n: int = 0
## Ostatni wynik bonusu (payload reels_bonus_spun; {} przed pierwszym).
var last_bonus: Dictionary = {}
## Ocaleni z automatu czekajacy na wybor (reels_survivor_pick).
var survivor_pending: int = 0
## Zwykle spiny z wygrana pod rzad (lacznie z ostatnim; pusty zeruje, spiny bonusu nie licza i nie zeruja).
var streak: int = 0
## Okrzyk ostatniego zwyklego spinu (ksztalt shout_for: shout_tier, shout_mult, shout_mult_src, shout_streak).
var last_shout: Dictionary = _no_shout()
## Moc klasy (czaszka nad bebnami; akcja reels_class_power; snapshot reels.class_power).
var class_power: ReelClassPower = ReelClassPower.new()


static func enabled() -> bool:
	return bool(DB.balance.get_value("reels.enabled", false))


static func cols() -> int:
	return int(DB.balance.get_value("reels.cols", 0))


static func rows() -> int:
	return int(DB.balance.get_value("reels.rows", 0))


## Koszt spinu w sekundach piasku.
static func cost_sand_s() -> float:
	return maxf(0.0, float(DB.balance.get_value("reels.cost_sand", 0.0)))


static func scatter_min() -> int:
	return int(DB.balance.get_value("reels.scatter_min", 0))


## Id symboli z reels.symbols (kolejnosc z danych).
static func symbol_ids() -> Array[String]:
	var out: Array[String] = []
	for s: Variant in _arr("reels.symbols"):
		if s is Dictionary:
			out.append(str((s as Dictionary).get("id", "")))
	return out


## Wagi symboli (kolejnosc jak symbol_ids). Wild bez flagi reel_wild_enabled ma wage 0 (ReelWild.enabled).
static func symbol_weights() -> Array:
	var out: Array = []
	var wild_on := ReelWild.enabled()
	for s: Variant in _arr("reels.symbols"):
		if s is Dictionary:
			var d: Dictionary = s
			out.append(0.0 if bool(d.get("wild", false)) and not wild_on else float(d.get("weight", 0.0)))
	return out


## Definicja symbolu z reels.symbols ({} = nieznany).
static func symbol_def(id: String) -> Dictionary:
	for s: Variant in _arr("reels.symbols"):
		if s is Dictionary and str((s as Dictionary).get("id", "")) == id:
			return s
	return {}


static func is_scatter(id: String) -> bool:
	return bool(symbol_def(id).get("scatter", false))


## Definicje linii (tablice indeksow pol) z reels.lines.
static func line_defs() -> Array:
	var out: Array = []
	for l: Variant in _arr("reels.lines"):
		if l is Array:
			var cells: Array[int] = []
			for c: Variant in l:
				cells.append(int(c))
			out.append(cells)
	return out


## Indeksy linii (z line_defs) trafionych: wszystkie pola z tym samym symbolem, wild (ReelWild) pasuje do kazdego.
## Pole puste albo spoza siatki = linia nietrafiona.
static func hits(g: Array, lines: Array) -> Array[int]:
	var out: Array[int] = []
	for i in lines.size():
		if ReelWild.line_sym(g, lines[i]) != "":
			out.append(i)
	return out


## Wygrane dla siatki w kolejnosci pokazu: linie placace wg indeksu, potem scatter.
## Element: {line, sym, cells, res, amount, grade, wild_cells}. sym = symbol linii (z wildami: symbol pozostalych
## pol; same wildy: reels.wild.all_wild_sym), wild_cells = pola tej wygranej zajete przez wild ([] bez wilda).
## Linia symbolu scatter albo bez res nie placi. Scatter: wildy dobijaja do reels.scatter_min (ReelWild.scatter_wilds).
static func wins_for(g: Array) -> Array:
	var out: Array = []
	var lines := line_defs()
	for i in lines.size():
		var cells: Array[int] = lines[i]
		var sym := ReelWild.line_sym(g, cells)
		if sym == "":
			continue
		var d := symbol_def(sym)
		var res := str(d.get("res", ""))
		if is_scatter(sym) or not [RES_BLOOD, RES_SOULS, RES_SAND, RES_SURVIVOR].has(res):
			continue
		out.append({
			"line": i, "sym": sym, "cells": cells.duplicate(), "res": res, "amount": d.get("amount", 0),
			"grade": grade_of(sym), "wild_cells": ReelWild.cells_in(g, cells),
		})
	var need := scatter_min()
	for sym: String in symbol_ids():
		if not is_scatter(sym) or need <= 0:
			continue
		var cells: Array[int] = []
		for idx in g.size():
			if str(g[idx]) == sym:
				cells.append(idx)
		var wilds := ReelWild.scatter_wilds(g, sym, cells.size())
		if cells.size() + wilds.size() >= need:
			cells.append_array(wilds)
			cells.sort()
			out.append({"line": -1, "sym": sym, "cells": cells, "res": RES_BONUS, "amount": 0, "grade": grade_of(sym),
				"wild_cells": wilds})
	return out


## Poziom okrzyku symbolu (reels.symbols[].grade, przyciety do GRADE_MIN..GRADE_MAX; brak pola = GRADE_MIN).
static func grade_of(id: String) -> int:
	return clampi(int(symbol_def(id).get("grade", GRADE_MIN)), GRADE_MIN, GRADE_MAX)


## Suma wyplat {blood, souls, sand} (bonus nie wchodzi).
static func total_of(wins: Array) -> Dictionary:
	var t := _zero_total()
	for w: Variant in wins:
		var res := str((w as Dictionary)["res"])
		if t.has(res):
			t[res] += (w as Dictionary)["amount"]
	return t


## Poziom: 0 brak; 3 gdy linii >= reels.tier_huge_lines; 2 gdy symbol z reels.tier_big_syms (scatter po sym);
## inaczej 1.
static func tier_of(wins: Array) -> int:
	if wins.is_empty():
		return TIER_NONE
	var line_n := 0
	var big := false
	var big_syms: Array = _arr("reels.tier_big_syms")
	for w: Variant in wins:
		if int((w as Dictionary)["line"]) >= 0:
			line_n += 1
		if big_syms.has(str((w as Dictionary)["sym"])):
			big = true
	var huge := int(DB.balance.get_value("reels.tier_huge_lines", 0))
	if huge > 0 and line_n >= huge:
		return TIER_HUGE
	return TIER_BIG if big else TIER_SMALL


## {ok, why}: wlaczony automat i piasek ponad koszt (spin nie moze wyzerowac Klepsydry; spin bonusowy darmowy);
## w trybie normal czekajacy Ocalony (z dostepna opcja) blokuje wajche.
func can_spin() -> Dictionary:
	if not enabled():
		return {"ok": false, "why": WHY_DISABLED}
	if mode == MODE_BONUS:
		return {"ok": true, "why": &""}
	if survivor_pending > 0 and _any_survivor_option():
		return {"ok": false, "why": WHY_SURVIVOR_PENDING}
	var cost_s := 0.0 if class_power.armed == ReelClassPower.FX_FREE_SPIN else cost_sand_s()
	if Run.sand_ticks <= DB.balance.s_to_ticks(cost_s):
		return {"ok": false, "why": WHY_NO_SAND}
	return {"ok": true, "why": &""}


## Dispatch akcji automatu z GameAPI.decide (pull_lever -> spin, reels_survivor_pick -> pick_survivor,
## reels_class_power -> moc klasy: payload reels_class_power_used + result dla respin / va banque).
func decide(id: StringName, params: Dictionary) -> Dictionary:
	if id == ACTION_SURVIVOR_PICK:
		return pick_survivor(str(params.get("target", "")))
	if id == ReelClassPower.ACTION:
		var p := class_power.use(self, params)
		if str(p["effect"]) == ReelClassPower.FX_RESPIN:
			p["result"] = _respin(int(p["reel"]))
		return p
	return spin()


## Pociagniecie wajchy (sprawdz can_spin wczesniej): w trybie bonus spin_bonus(), inaczej spin_normal().
func spin() -> Dictionary:
	return spin_bonus() if mode == MODE_BONUS else spin_normal()


## Zwykly spin: -piasek, nowa siatka, wygrane, reels_spun, potem wyplaty.
## reels.bonus.triggers wlacza tryb bonus.
## Zwraca payload reels_spun: {grid, lines, spin_n, wins, total, tier, cost, mode, bonus_triggered, bonus_spins}.
func spin_normal() -> Dictionary:
	var routed: Array = []
	_route_stuck(routed)
	var fx := class_power.take_armed()
	var cost_s := 0.0 if fx == ReelClassPower.FX_FREE_SPIN else cost_sand_s()
	if cost_s > 0.0:
		Hourglass.remove_sand(DB.balance.s_to_ticks(cost_s), SOURCE_COST)
	var ids := symbol_ids()
	var weights := symbol_weights()
	var g: Array[String] = []
	for _i in cols() * rows():
		var v: Variant = Rng.pick_weighted(STREAM, ids, weights)
		g.append(str(v) if v != null else "")
	_set_result(g)
	var cp := _armed_effect(fx, cost_s)
	spins += 1
	streak = streak + 1 if not last_wins.is_empty() else 0
	var triggered := bonus_triggered_by(last_wins, last_tier)
	last_shout = shout_for(last_wins, last_tier, triggered, streak)
	if triggered:
		mode = MODE_BONUS
		bonus_spins_left = bonus_spins_cfg()
	_add_survivors(_survivors_in(last_wins), routed)
	ReelPause.sync(self)
	var payload := {
		"grid": grid.duplicate(), "lines": hit_lines.duplicate(), "spin_n": spins, "wins": last_wins.duplicate(true),
		"total": last_total.duplicate(), "tier": last_tier, "cost": {RES_SAND: cost_s}, "mode": MODE_NORMAL,
		"bonus_triggered": triggered, "bonus_spins": bonus_spins_left, "survivor_pending": survivor_pending,
		"survivor_routed": routed, "trigger_sym": _trigger_sym_of(last_wins) if triggered else "",
		"streak": streak, "wild_cells": ReelWild.cells_of(last_wins),
	}
	payload.merge(last_shout)
	if not cp.is_empty():
		payload["class_power"] = cp
	EventBus.emit(&"reels_spun", payload)
	_pay(last_total)
	if not cp.is_empty():
		var refund := float((cp.get("refunded", {}) as Dictionary).get(RES_SAND, 0.0))
		if refund > 0.0:
			Hourglass.add_sand(DB.balance.s_to_ticks(refund), ReelClassPower.SOURCE)
		class_power.resolved(fx, cp)
	class_power.on_spin(last_wins, fx)
	return payload.duplicate(true)


## Nowa siatka -> last_wins, hit_lines, last_total, last_tier.
func _set_result(g: Array[String]) -> void:
	grid = g
	last_wins = wins_for(grid)
	hit_lines = []
	for w: Variant in last_wins:
		if int((w as Dictionary)["line"]) >= 0:
			hit_lines.append(int((w as Dictionary)["line"]))
	last_total = total_of(last_wins)
	last_tier = tier_of(last_wins)


static func _survivors_in(wins: Array) -> int:
	var n := 0
	for w: Variant in wins:
		if str((w as Dictionary)["res"]) == RES_SURVIVOR:
			n += maxi(0, int((w as Dictionary)["amount"]))
	return n


## Nowi Ocaleni z automatu: do wyboru (survivor_pending) albo – gdy zadna opcja niedostepna – domyslna trasa.
func _add_survivors(n: int, routed: Array) -> void:
	if n > 0 and not _any_survivor_option():
		for _i in n:
			routed.append(_route_default())
	else:
		survivor_pending += maxi(0, n)


## Uzbrojony efekt mocy klasy na tym spinie (last_total juz policzony): payload reels_spun.class_power
## {id, effect, ...} albo {} – free_spin {saved: {sand}}, blood_x2 {mult, extra: {blood}} (dolicza do last_total),
## refund {refunded: {sand}} (koszt wraca, gdy spin bez wygranej; 0 przy wygranej).
func _armed_effect(fx: String, cost_s: float) -> Dictionary:
	if fx == "":
		return {}
	var cp := {"id": ReelClassPower.char_id(), "effect": fx}
	match fx:
		ReelClassPower.FX_FREE_SPIN:
			cp["saved"] = {RES_SAND: cost_sand_s()}
		ReelClassPower.FX_BLOOD_X2:
			var mult := ReelClassPower.blood_mult()
			var extra := roundi(float(last_total[RES_BLOOD]) * (mult - 1.0))
			last_total[RES_BLOOD] += extra
			cp["mult"] = mult
			cp["extra"] = {RES_BLOOD: extra}
		ReelClassPower.FX_REFUND:
			cp["refunded"] = {RES_SAND: cost_s if last_wins.is_empty() else 0.0}
	return cp


## Cofnij beben (moc Zegarmistrza): przelosowuje kolumne `reel` ostatniej siatki (strumien reels), przelicza linie
## i wyplaca roznice na plus (gorszy wynik nic nie zabiera). Nowe linie Ocalonych i wyzwolenie bonusu dzialaja jak
## przy spinie. Emituje reels_spun {..., respin: true, respin_reel, total: wyplacona roznica, full_total: wynik
## siatki, cost {sand: 0}, class_power {id, effect respin, reel, paid}} i reels_class_power_resolved.
func _respin(reel: int) -> Dictionary:
	var old_total := last_total.duplicate()
	var was_empty := last_wins.is_empty()
	var old_surv := _survivors_in(last_wins)
	var g: Array[String] = grid.duplicate()
	var c := cols()
	var col := clampi(reel, 0, c - 1)
	var ids := symbol_ids()
	var weights := symbol_weights()
	for r in rows():
		var v: Variant = Rng.pick_weighted(STREAM, ids, weights)
		g[r * c + col] = str(v) if v != null else ""
	_set_result(g)
	var paid := _zero_total()
	for k: Variant in paid:
		paid[k] = max(0, last_total[k] - old_total[k])
	if was_empty and not last_wins.is_empty():
		streak += 1
	var triggered := bonus_triggered_by(last_wins, last_tier)
	last_shout = shout_for(last_wins, last_tier, triggered, streak)
	if triggered:
		mode = MODE_BONUS
		bonus_spins_left = bonus_spins_cfg()
	var routed: Array = []
	_add_survivors(_survivors_in(last_wins) - old_surv, routed)
	ReelPause.sync(self)
	var cp := {"id": ReelClassPower.char_id(), "effect": ReelClassPower.FX_RESPIN, "reel": col, "paid": paid}
	var payload := {
		"grid": grid.duplicate(), "lines": hit_lines.duplicate(), "spin_n": spins, "wins": last_wins.duplicate(true),
		"total": paid.duplicate(), "full_total": last_total.duplicate(), "tier": last_tier, "cost": {RES_SAND: 0.0},
		"mode": MODE_NORMAL, "bonus_triggered": triggered, "bonus_spins": bonus_spins_left,
		"survivor_pending": survivor_pending, "survivor_routed": routed,
		"trigger_sym": _trigger_sym_of(last_wins) if triggered else "", "streak": streak, "respin": true,
		"respin_reel": col, "class_power": cp, "wild_cells": ReelWild.cells_of(last_wins),
	}
	payload.merge(last_shout)
	EventBus.emit(&"reels_spun", payload)
	_pay(paid)
	class_power.resolved(ReelClassPower.FX_RESPIN, {"reel": col, "grid": grid.duplicate(), "paid": paid,
		"full_total": last_total.duplicate(), "old_total": old_total})
	return payload.duplicate(true)


func _pay(t: Dictionary) -> void:
	Run.earn(&"blood", int(t[RES_BLOOD]), SOURCE_WIN)
	Run.earn(&"souls", int(t[RES_SOULS]), SOURCE_WIN)
	if float(t[RES_SAND]) > 0.0:
		Hourglass.add_sand(DB.balance.s_to_ticks(float(t[RES_SAND])), SOURCE_WIN)


## Akcje dla GameAPI.available_actions() (ksztalt GameAPI._action): pull_lever {}, cost {sand_s};
## why reels_disabled | no_sand. Wolane tylko w trakcie zycia, poza nakladkami blokujacymi Piwnice.
## Przy survivor_pending > 0 dochodza 3 akcje reels_survivor_pick {target} w kolejnosci SURVIVOR_TARGETS (koszt {};
## why jak w survivor_options, w trybie bonus reels_bonus_first; preview {target, pending, souls_value (Alembik)}) –
## jedyne zrodlo opcji dla UI wyboru (papirusy), pomocnikow i botow.
func actions() -> Array[Dictionary]:
	var c := can_spin()
	var cost_s := 0.0 if mode == MODE_BONUS or class_power.armed == ReelClassPower.FX_FREE_SPIN else cost_sand_s()
	var out: Array[Dictionary] = [{
		"id": ACTION_PULL, "kind": KIND, "params": {}, "cost": {"sand_s": cost_s} if cost_s > 0.0 else {},
		"enabled": bool(c["ok"]), "why_disabled": c["why"], "label_key": "ACTION_PULL_LEVER",
	}]
	if enabled():
		out.append_array(class_power.actions(self))
	if survivor_pending <= 0:
		return out
	for o: Dictionary in survivor_options():
		var why := StringName(str(o["why"]))
		if mode == MODE_BONUS:
			why = WHY_BONUS_FIRST
		out.append({
			"id": ACTION_SURVIVOR_PICK, "kind": KIND, "params": {"target": o["id"]}, "cost": {},
			"enabled": why == &"", "why_disabled": why, "label_key": "ACTION_REELS_SURVIVOR_PICK",
			"preview": _survivor_preview(str(o["id"])),
		})
	return out


## Podglad akcji reels_survivor_pick: {target, pending; Alembik + souls_value (wycena Dusz w kotle)}.
func _survivor_preview(target: String) -> Dictionary:
	var p := {"target": target, "pending": survivor_pending}
	if target == TARGET_ALEMBIC:
		p["souls_value"] = survivor_souls_value()
	return p


## Stan do snapshot() (typy JSON). Opcje wyboru Ocalonego – tylko akcje reels_survivor_pick (actions()).
func to_json() -> Dictionary:
	return {
		"enabled": enabled(), "cols": cols(), "rows": rows(), "symbols": symbol_ids(), "lines": line_defs(),
		"grid": grid.duplicate(), "hit_lines": hit_lines.duplicate(), "spins": spins, "cost_sand": cost_sand_s(),
		"last_wins": last_wins.duplicate(true), "last_total": last_total.duplicate(), "last_tier": last_tier,
		"mode": mode, "bonus_spins_left": bonus_spins_left, "bonus_symbols": bonus_symbol_ids(),
		"bonus_spin_n": bonus_spin_n, "last_bonus": last_bonus.duplicate(true),
		"survivor_pending": survivor_pending,
		"streak": streak, "class_power": class_power.to_json(),
	}.merged(last_shout)


# --- okrzyki nad automatem (reels.shout) --------------------------------------------------------------------------

static func _no_shout() -> Dictionary:
	return {"shout_tier": SHOUT_NONE, "shout_mult": 0, "shout_mult_src": "", "shout_streak": false}


static func _shout_cfg(key: String, default: Variant) -> Variant:
	return DB.balance.get_value("reels.shout." + key, default)


## Okrzyk zwyklego spinu: {shout_tier 0–4, shout_mult (pieczec ×N; 0 = brak), shout_mult_src, shout_streak}.
## 0: brak wygranej, Wielki Strzal (tier >= TIER_HUGE) albo spin wlaczajacy bonus (okrzyk = Wielki Strzal / bonus).
## 1–3: najwyzszy poziom wygranej – tier >= TIER_BIG, pieczecie (bonus) i Ocalony = 3, inaczej grade symbolu.
## 4 (mult = najwyzszy z pasujacych): linia + pieczecie (scatter) -> reels.shout.seal_mult; streak >= tier4_streak
## i linia z grade >= tier4_grade -> min(streak, mult_max); wyplata linii >= tier4_payout_x × bazowa amount
## symbolu -> min(floor(wyplata / baza), mult_max).
## shout_mult_src: regula, ktora dala mult (SHOUT_SRC_STREAK | SHOUT_SRC_PAYOUT | SHOUT_SRC_SEAL; "" gdy mult 0); przy
## rownym mult wygrywa wczesniejsza w kolejnosci sprawdzania: per linia seria, potem wyplata; pieczecie na koncu.
## shout_streak: wygrana i streak >= reels.shout.streak_min.
static func shout_for(wins: Array, tier: int, triggered: bool, run_streak: int) -> Dictionary:
	var out := _no_shout()
	if wins.is_empty():
		return out
	var s_min := int(_shout_cfg("streak_min", 0))
	out["shout_streak"] = s_min > 0 and run_streak >= s_min
	if tier >= TIER_HUGE or triggered:
		return out
	var lvl := SHOUT_NONE
	var has_line := false
	var has_scatter := false
	var mult := 0
	var src := ""
	var mult_max := maxi(0, int(_shout_cfg("mult_max", 0)))
	var s4 := int(_shout_cfg("tier4_streak", 0))
	var g4 := int(_shout_cfg("tier4_grade", 0))
	var px := float(_shout_cfg("tier4_payout_x", 0.0))
	for w: Variant in wins:
		var d := w as Dictionary
		var res := str(d["res"])
		var g := int(d.get("grade", GRADE_MIN))
		var top := tier >= TIER_BIG or res == RES_BONUS or res == RES_SURVIVOR
		lvl = maxi(lvl, SHOUT_TOP if top else clampi(g, GRADE_MIN, GRADE_MAX))
		if int(d["line"]) < 0:
			has_scatter = true
			continue
		has_line = true
		if s4 > 0 and run_streak >= s4 and g >= g4 and mini(run_streak, mult_max) > mult:
			mult = mini(run_streak, mult_max)
			src = SHOUT_SRC_STREAK
		var base := float(symbol_def(str(d["sym"])).get("amount", 0))
		if px > 0.0 and base > 0.0 and float(d["amount"]) >= px * base \
				and mini(floori(float(d["amount"]) / base), mult_max) > mult:
			mult = mini(floori(float(d["amount"]) / base), mult_max)
			src = SHOUT_SRC_PAYOUT
	if has_line and has_scatter and mini(int(_shout_cfg("seal_mult", 0)), mult_max) > mult:
		mult = mini(int(_shout_cfg("seal_mult", 0)), mult_max)
		src = SHOUT_SRC_SEAL
	out["shout_tier"] = SHOUT_ESCALATED if mult > 0 else lvl
	out["shout_mult"] = mult
	out["shout_mult_src"] = src
	return out


# --- Ocalony z automatu (linia res survivor) ----------------------------------------------------------------------

## Cel -> klasa pomocnika ("" = Alembik).
static func _helper_class(target: String) -> StringName:
	match target:
		TARGET_EXECUTIONER:
			return &"executioner"
		TARGET_CONFESSOR:
			return &"confessor"
	return &""


## {ok, why} wyboru celu – te same warunki co przy karcie Ocalonego (bez piasku: rekrutacja z automatu darmowa).
static func survivor_option_check(target: String) -> Dictionary:
	if not SURVIVOR_TARGETS.has(target) or Run.survivors == null or Run.helpers == null:
		return {"ok": false, "why": WHY_DISABLED}
	if target == TARGET_ALEMBIC:
		return Run.survivors.can_alembic(null)
	return Run.helpers.can_add_class(_helper_class(target))


## [{id, available, why}] w kolejnosci SURVIVOR_TARGETS (snapshot reels.survivor_options).
static func survivor_options() -> Array:
	var out: Array = []
	for t in SURVIVOR_TARGETS:
		var c := survivor_option_check(t)
		out.append({"id": t, "available": bool(c["ok"]), "why": String(c["why"])})
	return out


static func _any_survivor_option() -> bool:
	for t in SURVIVOR_TARGETS:
		if bool(survivor_option_check(t)["ok"]):
			return true
	return false


static func survivor_souls_value() -> int:
	return maxi(0, int(DB.balance.get_value("reels.survivor.souls_value", 0)))


## Wybor losu Ocalonego (sprawdz akcje wczesniej): Kat/Spowiednik – darmowa rekrutacja (helper_recruited
## {source reels, free}), Alembik – pierwszy wolny kociol (alembic_started). survivor_pending -= 1,
## zdarzenie reels_survivor_picked. Zwraca payload zdarzenia.
func pick_survivor(target: String) -> Dictionary:
	var check := survivor_option_check(target)
	var ok := survivor_pending > 0 and bool(check["ok"])
	var p := {"target": target, "ok": ok, "survivor": -1, "helper": -1, "cauldron": -1, "pending": survivor_pending}
	if not ok:
		p["why"] = String(check["why"]) if survivor_pending > 0 else "no_survivor"
		return p
	survivor_pending -= 1
	var s := Run.survivors.spawn_external(survivor_souls_value())
	p["survivor"] = s.id
	if target == TARGET_ALEMBIC:
		p["cauldron"] = Run.survivors.free_cauldron()
		Run.survivors.decide(s.id, SurvivorSystem.CHOICE_ALEMBIC)
	else:
		var r := Run.helpers.recruit(s.id, false, _helper_class(target), -1, true)
		p["helper"] = int(r.get("helper", -1))
	p["pending"] = survivor_pending
	ReelPause.sync(self)
	EventBus.emit(&"reels_survivor_picked", p.duplicate(true))
	return p


## Ocalony domyslna trasa (brak dostepnej opcji) -> miejsce (choir / alembic / threshold).
func _route_default() -> String:
	var s := Run.survivors.spawn_external(survivor_souls_value(), true)
	return String(s.state)


## Zalegli Ocaleni bez zadnej dostepnej opcji (np. kociol zajety i brak Maszyn po rozbiorce) – domyslna trasa
## przed kolejnym spinem, zeby automat nie stanal.
func _route_stuck(routed: Array) -> void:
	if survivor_pending <= 0 or _any_survivor_option():
		return
	while survivor_pending > 0:
		survivor_pending -= 1
		routed.append(_route_default())


# --- maszyna bonusowa (reels.bonus) ---------------------------------------------------------------------------

## Liczba darmowych spinow po wyzwoleniu (0 = bonus wylaczony).
static func bonus_spins_cfg() -> int:
	return maxi(0, int(DB.balance.get_value("reels.bonus.spins", 0)))


## Wyzwalacz liniowy: id symbolu z reels.bonus.triggers.sym_line ("" = wylaczony).
static func bonus_trigger_sym() -> String:
	return str(DB.balance.get_value("reels.bonus.triggers.sym_line", ""))


## Wyzwalacz poziomem: minimalny tier zwyklego spinu z reels.bonus.triggers.tier_min (0 = wylaczony).
static func bonus_trigger_tier() -> int:
	return maxi(0, int(DB.balance.get_value("reels.bonus.triggers.tier_min", 0)))


## Czy zwykly spin wlacza bonus (spins > 0): tier >= tier_min (gdy wlaczony) albo linia (line >= 0) z symbolem
## sym_line (gdy niepusty). tier < 0 = policz z wins (tier_of).
static func bonus_triggered_by(wins: Array, tier: int = -1) -> bool:
	if bonus_spins_cfg() <= 0:
		return false
	var t_min := bonus_trigger_tier()
	if t_min > 0:
		var t := tier if tier >= 0 else tier_of(wins)
		if t >= t_min:
			return true
	var sym := bonus_trigger_sym()
	if sym == "":
		return false
	for w: Variant in wins:
		if int((w as Dictionary)["line"]) >= 0 and str((w as Dictionary)["sym"]) == sym:
			return true
	return false


## Symbol, ktory wlaczyl bonus: linia sym_line (gdy trafiona), inaczej "" (wyzwolenie poziomem – wiele linii).
static func _trigger_sym_of(wins: Array) -> String:
	var sym := bonus_trigger_sym()
	if sym == "":
		return ""
	for w: Variant in wins:
		if int((w as Dictionary)["line"]) >= 0 and str((w as Dictionary)["sym"]) == sym:
			return sym
	return ""


## Id nagrod z reels.bonus.symbols (kolejnosc z danych).
static func bonus_symbol_ids() -> Array[String]:
	var out: Array[String] = []
	for s: Variant in _arr("reels.bonus.symbols"):
		if s is Dictionary:
			out.append(str((s as Dictionary).get("id", "")))
	return out


static func bonus_symbol_def(id: String) -> Dictionary:
	for s: Variant in _arr("reels.bonus.symbols"):
		if s is Dictionary and str((s as Dictionary).get("id", "")) == id:
			return s
	return {}


## Mnoznik trojki nagrody: line_mult symbolu albo reels.bonus.line_mult.
static func bonus_line_mult(id: String) -> float:
	var d := bonus_symbol_def(id)
	return float(d.get("line_mult", DB.balance.get_value("reels.bonus.line_mult", 1)))


## Liczba bebnow maszyny bonusowej (reels.bonus.reel_count).
static func bonus_reel_count() -> int:
	return maxi(1, int(DB.balance.get_value("reels.bonus.reel_count", 1)))


## Czy bebny bonusu to trojka (wszystkie takie same, niepuste).
static func bonus_is_triple(g: Array) -> bool:
	if g.size() < bonus_reel_count() or str(g[0]) == "":
		return false
	for v: Variant in g:
		if str(v) != str(g[0]):
			return false
	return true


## Nagrody bebnow bonusu (bez losowania schematow): kazdy beben swoja nagroda, mult 1 albo line_mult przy trojce.
## Element: {sym, reel, cells: [reel], res, amount, mult, ids}.
static func bonus_prizes_for(g: Array) -> Array:
	var out: Array = []
	var triple := bonus_is_triple(g)
	for i in g.size():
		var sym := str(g[i])
		var one: Array[int] = [i]
		var p := _prize(sym, one, i, bonus_line_mult(sym) if triple else 1.0)
		if not p.is_empty():
			out.append(p)
	return out


static func _prize(sym: String, cells: Array[int], reel: int, mult: float) -> Dictionary:
	var d := bonus_symbol_def(sym)
	var res := str(d.get("res", ""))
	if not [RES_BLOOD, RES_SOULS, RES_SAND, RES_SCHEMATIC].has(res):
		return {}
	var amount: Variant = d.get("amount", 0)
	amount = roundi(float(amount) * mult) if res != RES_SAND else float(amount) * mult
	return {"sym": sym, "reel": reel, "cells": cells, "res": res, "amount": amount, "mult": mult, "ids": []}


## Kandydaci na darmowy schemat: nie kupione, nie legendarne, z kupionym poprzednikiem, cel nie poza MVP.
static func schematic_candidates() -> Array[StringName]:
	var out: Array[StringName] = []
	if Run.schematics == null:
		return out
	for d in SchematicSystem.all_defs():
		if d.legendary or Run.schematics.is_bought(d.id) or not Run.schematics.prereq_ok(d) \
				or d.goal_kind() == &"not_in_mvp":
			continue
		out.append(d.id)
	return out


## Losuje schematy dla nagrod res schematic (strumien reels_bonus, bez powtorzen); brak kandydata -> fallback
## symbolu (res, amount × mult). Zmienia elementy w miejscu.
static func _resolve_schematics(prizes: Array) -> void:
	var pool := schematic_candidates()
	for p: Variant in prizes:
		var pd := p as Dictionary
		if str(pd["res"]) != RES_SCHEMATIC:
			continue
		var ids: Array = []
		for _i in int(pd["amount"]):
			if pool.is_empty():
				break
			var k := Rng.randi_range(STREAM_BONUS, 0, pool.size() - 1)
			ids.append(String(pool[k]))
			pool.remove_at(k)
		if ids.is_empty():
			var fb: Dictionary = bonus_symbol_def(str(pd["sym"])).get("fallback", {})
			var fres := str(fb.get("res", RES_BLOOD))
			var famt := float(fb.get("amount", 0)) * float(pd["mult"])
			pd["res"] = fres
			pd["amount"] = famt if fres == RES_SAND else roundi(famt)
		else:
			pd["amount"] = ids.size()
			pd["ids"] = ids


## Spin bonusowy (tryb bonus, darmowy): bebny z worka reels.bonus.symbols, nagrody, reels_bonus_spun, potem
## wyplaty i darmowe schematy. Zwraca payload reels_bonus_spun (pola w API kontraktu reels_bonus_spun).
func spin_bonus() -> Dictionary:
	var ids := bonus_symbol_ids()
	var weights: Array = []
	for id in ids:
		weights.append(float(bonus_symbol_def(id).get("weight", 0.0)))
	var g: Array[String] = []
	for _i in bonus_reel_count():
		var v: Variant = Rng.pick_weighted(STREAM_BONUS, ids, weights)
		g.append(str(v) if v != null else "")
	var prizes := bonus_prizes_for(g)
	_resolve_schematics(prizes)
	var total := _zero_total()
	var schem: Array = []
	var triple := bonus_is_triple(g)
	var jsym := str(DB.balance.get_value("reels.bonus.jackpot_sym", ""))
	var jackpot := triple and jsym != "" and g[0] == jsym
	for p: Variant in prizes:
		var pd := p as Dictionary
		if total.has(str(pd["res"])):
			total[str(pd["res"])] += pd["amount"]
		schem.append_array(pd["ids"])
	total["schematics"] = schem
	bonus_spin_n += 1
	class_power.on_bonus_spin()
	bonus_spins_left = maxi(0, bonus_spins_left - 1)
	if bonus_spins_left == 0:
		mode = MODE_NORMAL
	ReelPause.sync(self)
	last_bonus = {
		"grid": g.duplicate(), "prizes": prizes, "total": total, "triple": triple, "jackpot": jackpot,
		"spins_left": bonus_spins_left, "spin_n": bonus_spin_n, "mode": MODE_BONUS, "big": jackpot,
	}
	EventBus.emit(&"reels_bonus_spun", last_bonus.duplicate(true))
	_pay(total)
	for id: Variant in schem:
		Run.schematics.grant(StringName(str(id)), SOURCE_WIN)
	return last_bonus.duplicate(true)


static func _zero_total() -> Dictionary:
	return {RES_BLOOD: 0, RES_SOULS: 0, RES_SAND: 0}


static func _arr(path: String) -> Array:
	var v: Variant = DB.balance.get_value(path, [])
	return v if v is Array else []
