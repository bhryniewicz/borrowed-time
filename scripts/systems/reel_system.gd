# Automat 3×3 w prawym panelu Piwnicy (decyzja autora 16.12.2026; tlo: docs/automat/AUTOMAT.md §3).
# Akcja pull_lever -> spin(): koszt wg reels.fuel (monety albo czas – ReelFuel),
# cols × rows pol losowanych niezaleznie wagami (strumien Rng &"reels"), linia trafiona = wszystkie pola linii
# z tym samym symbolem placacym (res + amount z danych).
# Linie (reels.lines, listy indeksow pol): 3 wiersze, 2 przekatne, 3 kolumny (kolumna = jeden beben; zyczenie autora
# 19.12.2026) – wszystkie liczone tak samo (wyplata, tier_huge_lines, moc klasy, okrzyki, Ocalony, respin).
# Pieczec (seal) = wild (decyzja autora 22.12.2026): zastepuje kazdy symbol oprocz bonusowego (ReelWild).
# Wyplaty: Krew/Dusze/Zawory (res scrap) przez Run.earn (currency_changed), piasek przez Hourglass.add_sand
# (sand_added) – zrodlo "reels".
# List gonczy (res wanted): linia = elitarny stwor w najblizszej fali (wanted_letter.gd, Run.phase.wanted).
# Moc klasy (czaszka; ReelClassPower w polu class_power, akcja reels_class_power): uzbrojone efekty rozlicza
# spin_normal (_armed_effect), Cofnij beben – _respin. Opis regul: scripts/systems/reel_class_power.gd.
# Goraca seria (Hazardzista; ReelHotStreak w polu hot): premia do wyplaty zwyklego spinu – reels_spun.hot_streak.
# Symbol "visit" (kontroler; ControllerVisit, Run.years_sys.visit): na siatce = wizyta i wybor rozporzadzenia.
# Logika natychmiastowa (animacja, blokada wajchy i dzwieki – UI). Nie tickuje (poza Run.systems).
# Wszystkie liczby: DB.balance reels.* (ROBOCZE). Zdarzenie reels_spun.
# Maszyna bonusowa (reels.bonus, zyczenie autora 16.12.2026): zwykly spin z trafiona linia 3×
# reels.bonus.triggers.sym_line (czaszka; decyzja autora 22.12.2026, wild jej nie zastepuje; "" = wylaczone)
# placi swoje -> mode "bonus" na reels.bonus.spins darmowych spinow (zdarzenie reels_bonus_started). Ta sama akcja
# pull_lever bez kosztu kreci JEDNYM WIELKIM BEBNEM (decyzja autora 24.12.2026, zastepuje 3 bebny z trojkami):
# jeden rzut = jedno pole = jedna nagroda, od razu dodana (Run.earn / Hourglass.add_sand / SchematicSystem.grant).
# Pola bebna w kolejnosci rysowania: reels.bonus.drum (id z reels.bonus.symbols); waga pola = waga nagrody / liczba
# jej pol, wiec szanse nagrod nie zaleza od liczby scianek – zaleza tylko od symbols[].weight (strumien
# &"reels_bonus"). Opis pol: bonus_fields().
# Po ostatnim spinie mode wraca do "normal".
# Pole Ocalonego (res survivor, decyzja autora 29.12.2026): jeden symbol = to samo co linia 3× na zwyklym automacie –
# ta sama sciezka _add_survivors -> survivor_pending -> reels_survivor_pick (po powrocie do trybu normal).
# Jackpot (res perk, decyzja autora 31.12.2026): zamiast wyplaty wybor perka – ulepszenie posiadanego albo nowy
# (jackpot_pick.gd, Run.jackpot); gdy nie ma czego dac, pole placi swoj fallback.
# Zdarzenie reels_bonus_spun. Tryb przetrwa zapis zycia (pola skryptu -> SaveCodec).
# Ocalony na bebnach (zyczenie autora 17.12.2026): linia 3× symbol z res "survivor" (reels.symbols, id survivor) =
# wygrana {res survivor, amount = liczba Ocalonych} bez waluty; kazdy Ocalony czeka (survivor_pending) na wybor
# gracza akcja reels_survivor_pick {target}. Opcje: reels.survivor.targets (decyzja autora 29.12.2026: alembic, coins,
# souls): Alembik = SurvivorSystem.brew (pierwszy wolny kociol; wycena Dusz reels.survivor.souls_value), monety i Dusze
# = stala kwota reels.survivor.payouts od razu (SurvivorSystem.cash). Poza lista, gotowe do wlaczenia: executioner i
# confessor = darmowa rekrutacja (HelperSystem.recruit). Dostepnosc: wolny kociol / kwota > 0 /
# HelperSystem.can_add_class. Dopoki pending > 0 w trybie normal, pull_lever wylaczone
# (reels_survivor_pending); w trybie bonus najpierw bonus (wybor wylaczony – reels_bonus_first). Gdy przy spinie
# zadna z opcji nie jest dostepna, Ocalony zamienia sie w Dusze (reels.survivor.souls_value; reels_spun
# .survivor_routed "souls") – bez martwego punktu; to samo dla zaleglych, gdy opcje zgasly (pull_lever wtedy wlaczone).
# Piasek (decyzja autora 23.12.2026): automat NIGDY nie zatrzymuje czasu – krecenie, pokaz wygranej, „prawie trafione”
# i caly bonus kosztuja czas, zeby licznik nie zdradzal wyniku. Pauza jest tylko przy decyzji: druki losu Ocalonego
# na ekranie (UI, Hourglass.PAUSE_REELS_SURVIVOR_ANIM) i oferta rozporzadzen (YearsSystem, powod shackles).
# Pomijanie animacji: flaga reels_skip_anim (stats.json) -> snapshot reels.skip_anim; czyta ja UI, zasad nie zmienia.
# Okrzyki nad automatem (kontrakt art/anim_v3/reels_bonus_src/okrzyki/README.md „Eskalacja”; UI nie liczy regul):
# streak = zwykle spiny z wygrana pod rzad (pusty zeruje, bonus nie rusza); shout_for() -> shout_tier 0–4,
# shout_mult (pieczec ×N, 0 = brak), shout_mult_src (skad mult: streak|payout, "" = brak), shout_streak.
# Liczby: reels.shout.* (ROBOCZE).
# Zepsuty beben (event broken_drum; flaga dud_next): nastepne PLATNE krecenie – zwykle albo bojowe (BattleReelSystem),
# ktorekolwiek bedzie pierwsze – kosztuje jak zawsze, ale liczy sie jak puste: zadnych linii, wyplat, bonusu, wizyty
# kontrolera ani zaklec; Deszcz monet czeka na nastepne. Payload krecenia ma wtedy dud = true. Darmowe krecenia
# (beben bonusowy, moc free_spin) nigdy nie sa zepsute i nie zuzywaja flagi (autor 31.12.2026; dud_now).
class_name ReelSystem
extends RefCounted

const ReelFuel := preload("res://scripts/systems/reel_fuel.gd")
const STREAM: StringName = &"reels"
const STREAM_BONUS: StringName = &"reels_bonus"
## Tryb automatu (snapshot reels.mode, decide().result.mode).
const MODE_NORMAL := "normal"
const MODE_BONUS := "bonus"
## Nagroda bonusu: darmowe odblokowanie schematu (SchematicSystem.grant, zrodlo reels).
const RES_SCHEMATIC := "schematic"
## Nagroda bonusu: wybor perka (amount = liczba wyborow; Run.jackpot).
const RES_PERK := "perk"
const ACTION_PULL: StringName = &"pull_lever"
## Flaga: UI pomija animacje automatu (przyszly perk; snapshot reels.skip_anim).
const FLAG_SKIP_ANIM: StringName = &"reels_skip_anim"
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
const RES_SCRAP := "scrap"
## Linia ocalonych (reels_spun.wins[].res; amount = liczba Ocalonych do wyboru).
const RES_SURVIVOR := "survivor"
## Linia listow gonczych (amount = liczba listow).
const RES_WANTED := "wanted"
const LINE_RES: Array[String] = [RES_BLOOD, RES_SOULS, RES_SAND, RES_SCRAP, RES_SURVIVOR, RES_WANTED]
const BONUS_RES: Array[String] = [RES_BLOOD, RES_SOULS, RES_SAND, RES_SCRAP, RES_SCHEMATIC, RES_SURVIVOR, RES_PERK]
## Dokladnosc szansy pola: krotki zapis dziesietny wraca z zapisu zycia bez zmiany.
const CHANCE_STEP := 0.000001
## Nagrody, ktorych moze zabraknac: pole ma wtedy fallback {res, amount}.
const FALLBACK_RES: Array[String] = [RES_SCHEMATIC, RES_PERK]
## reels_spun.survivor_routed: Ocalony bez dostepnej opcji zamieniony na Dusze.
const ROUTE_SOULS := "souls"
## Akcja wyboru losu Ocalonego z automatu i znane cele poza payouts (params.target); wlaczone: survivor_targets().
const ACTION_SURVIVOR_PICK: StringName = &"reels_survivor_pick"
const TARGET_EXECUTIONER := "executioner"
const TARGET_CONFESSOR := "confessor"
const TARGET_ALEMBIC := "alembic"
const FIXED_TARGETS: Array[String] = [TARGET_EXECUTIONER, TARGET_CONFESSOR, TARGET_ALEMBIC]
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
## Zrodlo mnoznika okrzyku (reels_spun.shout_mult_src): seria, wyplata linii ponad baze.
const SHOUT_SRC_STREAK := "streak"
const SHOUT_SRC_PAYOUT := "payout"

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
## Nastepne platne krecenie nic nie da (snapshot reels.dud_next i battle_reels.dud_next).
var dud_next: bool = false
## Zwykle spiny z wygrana pod rzad (lacznie z ostatnim; pusty zeruje, spiny bonusu nie licza i nie zeruja).
var streak: int = 0
## Okrzyk ostatniego zwyklego spinu (ksztalt shout_for: shout_tier, shout_mult, shout_mult_src, shout_streak).
var last_shout: Dictionary = _no_shout()
## Moc klasy (czaszka nad bebnami; akcja reels_class_power; snapshot reels.class_power).
var class_power: ReelClassPower = ReelClassPower.new()
## Goraca seria (tylko postac z cecha reels_hot_streak; snapshot reels.hot_streak).
var hot: ReelHotStreak = ReelHotStreak.new()
## Deszcz monet (efekt reel_convert; snapshot reels.rain).
var rain: ReelCoinRain = ReelCoinRain.new()


static func enabled() -> bool:
	return bool(DB.balance.get_value("reels.enabled", false))


static func cols() -> int:
	return int(DB.balance.get_value("reels.cols", 0))


static func rows() -> int:
	return int(DB.balance.get_value("reels.rows", 0))


## Czy UI ma pomijac animacje automatu (stat reels_skip_anim, baza reels.skip_anim).
static func skip_anim() -> bool:
	return Run.effects != null and Run.effects.has_flag(FLAG_SKIP_ANIM)


## Koszt spinu w sekundach piasku (0, gdy krecimy za monety).
static func cost_sand_s() -> float:
	return float(ReelFuel.cost().get(RES_SAND, 0.0))


## Czy nastepny spin jest darmowy (bonus albo uzbrojona moc free_spin).
func _free_now() -> bool:
	return mode == MODE_BONUS or class_power.armed == ReelClassPower.FX_FREE_SPIN


## Id symboli z reels.symbols (kolejnosc z danych).
static func symbol_ids() -> Array[String]:
	var out: Array[String] = []
	for s: Variant in _arr("reels.symbols"):
		if s is Dictionary and _in_bag(s):
			out.append(str((s as Dictionary).get("id", "")))
	return out


## Kontroler wchodzi do worka tylko, gdy bezpieczniki pozwalaja na wizyte (ControllerVisit.allowed).
static func _in_bag(s: Dictionary) -> bool:
	return not bool(s.get("visit", false)) or Run.years_sys == null or Run.years_sys.visit.allowed()


## Symbole tasmy dla UI (snapshot reels.symbols): bez kontrolera – UI wypelnia nimi krecace sie bebny i siatke startowa
## po rowno, wiec rzadki symbol wygladalby na czesty. Wylosowany kontroler jest w reels_spun.grid.
static func _tape_ids() -> Array[String]:
	return symbol_ids().filter(func(id: String) -> bool: return not ControllerVisit.is_visit_sym(id))


## Wagi symboli (kolejnosc jak symbol_ids). Kontroler: waga razy podejrzenie z umow na boku (SideDealSystem).
static func symbol_weights() -> Array:
	var out: Array = []
	for s: Variant in _arr("reels.symbols"):
		if s is Dictionary and _in_bag(s):
			var d: Dictionary = s
			var w := float(d.get("weight", 0.0))
			if bool(d.get("visit", false)) and Run.side_deals != null:
				w *= Run.side_deals.visit_mult()
			out.append(w)
	return out


## Definicja symbolu z reels.symbols ({} = nieznany).
static func symbol_def(id: String) -> Dictionary:
	for s: Variant in _arr("reels.symbols"):
		if s is Dictionary and str((s as Dictionary).get("id", "")) == id:
			return s
	return {}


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


## Wygrane dla siatki w kolejnosci pokazu: linie placace wg indeksu.
## Element: {line, sym, cells, res, amount, grade, wild_cells}. sym = symbol linii (z wildami: symbol pozostalych
## pol; same wildy: reels.wild.all_wild_sym), wild_cells = pola tej wygranej zajete przez wild ([] bez wilda).
## Linia symbolu bez res nie placi.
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
		if not LINE_RES.has(res):
			continue
		out.append({
			"line": i, "sym": sym, "cells": cells.duplicate(), "res": res, "amount": _prize(d),
			"grade": grade_of(sym), "wild_cells": ReelWild.cells_in(g, cells),
		})
	return out


## Poziom okrzyku symbolu (reels.symbols[].grade, przyciety do GRADE_MIN..GRADE_MAX; brak pola = GRADE_MIN).
static func grade_of(id: String) -> int:
	return clampi(int(symbol_def(id).get("grade", GRADE_MIN)), GRADE_MIN, GRADE_MAX)


## Kwota nagrody symbolu; czas w petli pietra × phase.reels_sand_mult.
static func _prize(d: Dictionary) -> Variant:
	var amount: Variant = d.get("amount", 0)
	if str(d.get("res", "")) == RES_SAND:
		return float(amount) * float(DB.balance.get_value("phase.reels_sand_mult", 1.0))
	return amount


## Suma wyplat {blood, souls, scrap, sand} (bonus nie wchodzi).
static func total_of(wins: Array) -> Dictionary:
	var t := _zero_total()
	for w: Variant in wins:
		var res := str((w as Dictionary)["res"])
		if t.has(res):
			t[res] += (w as Dictionary)["amount"]
	return t


## Poziom: 0 brak; 3 gdy linii >= reels.tier_huge_lines; 2 gdy symbol z reels.tier_big_syms;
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


## {ok, why}: wlaczony automat i stac na koszt (ReelFuel.block; spin bonusowy darmowy);
## w trybie normal czekajacy wybor (_choice_first) blokuje wajche.
func can_spin() -> Dictionary:
	if not enabled():
		return {"ok": false, "why": WHY_DISABLED}
	if BattleReelSystem.active():
		return {"ok": false, "why": BattleReelSystem.WHY_BATTLE_MODE}
	if mode == MODE_BONUS:
		return {"ok": true, "why": &""}
	var why := _choice_first()
	if why == &"":
		why = ReelFuel.block(ReelFuel.cost(_free_now()))
	return {"ok": why == &"", "why": why}


## Wybor z poprzedniego krecenia, ktory trzyma wajche (&"" = zaden).
func _choice_first() -> StringName:
	if survivor_waiting():
		return WHY_SURVIVOR_PENDING
	if Run.jackpot.active():
		return Run.JackpotPick.WHY_PENDING
	return ControllerVisit.WHY_VISIT if Run.years_sys.visit.active() else &""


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


## Czy krecenie, ktore wajcha zrobilaby teraz, bedzie zepsute (darmowe nigdy).
func dud_now() -> bool:
	return dud_next and (BattleReelSystem.active() or mode == MODE_NORMAL and not _free_now())


## Platne krecenie pyta raz, czy jest zepsute; flaga gasnie.
func take_dud() -> bool:
	var dud := dud_next
	dud_next = false
	return dud


## Zwykly spin: -koszt, nowa siatka, wygrane, reels_spun, potem wyplaty.
## reels.bonus.triggers wlacza tryb bonus.
## Zwraca payload reels_spun: {grid, lines, spin_n, wins, total, tier, cost, mode, bonus_triggered, bonus_spins}.
func spin_normal() -> Dictionary:
	var routed: Array = []
	_route_stuck(routed)
	var fx := class_power.take_armed()
	var dud := fx != ReelClassPower.FX_FREE_SPIN and take_dud()
	var price := ReelFuel.cost(fx == ReelClassPower.FX_FREE_SPIN)
	ReelFuel.pay(price, SOURCE_COST)
	var ids := symbol_ids()
	var weights := symbol_weights()
	var g: Array[String] = []
	for _i in cols() * rows():
		var v: Variant = Rng.pick_weighted(STREAM, ids, weights)
		g.append(str(v) if v != null else "")
	var rained := {}
	if not dud:
		ControllerVisit.bring_more(g, cols())
		rained = rain.convert(g)
	_set_result(g, dud)
	var cp := _armed_effect(fx, price)
	spins += 1
	streak = streak + 1 if not last_wins.is_empty() else 0
	var hs := hot.on_spin(total_of(last_wins), not last_wins.is_empty(), streak)
	for k: String in hs.get("extra", {}):
		last_total[k] += hs["extra"][k]
	var triggered := bonus_triggered_by(last_wins)
	last_shout = shout_for(last_wins, last_tier, triggered, streak)
	if triggered:
		mode = MODE_BONUS
		bonus_spins_left = bonus_spins_cfg()
	_add_survivors(_count_in(last_wins, RES_SURVIVOR), routed)
	var letters := _add_wanted(_count_in(last_wins, RES_WANTED))
	var visits: Array[int] = []
	if not dud:
		visits = ControllerVisit.cells_in(grid, cols())
	var payload := {
		"grid": grid.duplicate(), "lines": hit_lines.duplicate(), "spin_n": spins, "wins": last_wins.duplicate(true),
		"total": last_total.duplicate(), "tier": last_tier, "cost": price, "mode": MODE_NORMAL,
		"bonus_triggered": triggered, "bonus_spins": bonus_spins_left, "survivor_pending": survivor_pending,
		"survivor_routed": routed, "trigger_sym": _trigger_sym_of(last_wins) if triggered else "",
		"streak": streak, "wild_cells": ReelWild.cells_of(last_wins),
		"visit_cells": visits, "dud": dud,
	}
	payload.merge(last_shout)
	if not cp.is_empty():
		payload["class_power"] = cp
	if not hs.is_empty():
		payload["hot_streak"] = hs.duplicate(true)
	if not letters.is_empty():
		payload["wanted"] = letters.duplicate(true)
	if not rained.is_empty():
		payload["rain"] = rained.duplicate(true)
	EventBus.emit(&"reels_spun", payload)
	_announce_bonus(payload)
	_pay(last_total)
	if not cp.is_empty():
		ReelFuel.refund(cp.get("refunded", {}), ReelClassPower.SOURCE)
		class_power.resolved(fx, cp)
	class_power.on_spin(last_wins, fx)
	if dud:
		class_power.last_ok = false  # respin nie odzyskuje zepsutego krecenia
	hot.announce(hs)
	rain.announce(rained, spins)
	Run.phase.wanted.announce(letters)
	Run.years_sys.visit.request(payload["visit_cells"], spins)
	return payload.duplicate(true)


## Nowa siatka -> last_wins, hit_lines, last_total, last_tier; `dud` = siatka bez wygranych.
func _set_result(g: Array[String], dud: bool = false) -> void:
	grid = g
	last_wins = [] if dud else wins_for(grid)
	hit_lines = []
	for w: Variant in last_wins:
		if int((w as Dictionary)["line"]) >= 0:
			hit_lines.append(int((w as Dictionary)["line"]))
	last_total = total_of(last_wins)
	last_tier = tier_of(last_wins)


## Suma amount wygranych o tym res (Ocaleni, listy goncze).
static func _count_in(wins: Array, res: String) -> int:
	var n := 0
	for w: Variant in wins:
		if str((w as Dictionary)["res"]) == res:
			n += maxi(0, int((w as Dictionary)["amount"]))
	return n


## Nowi Ocaleni z automatu: do wyboru (survivor_pending) albo – gdy zadna opcja niedostepna – zamiana na Dusze.
func _add_survivors(n: int, routed: Array) -> void:
	if n > 0 and not _any_survivor_option():
		for _i in n:
			routed.append(_route_default())
	else:
		survivor_pending += maxi(0, n)


## Nowe listy goncze; zaplata za listy ponad limit wchodzi do last_total. Zwraca reels_spun.wanted.
func _add_wanted(n: int) -> Dictionary:
	var letters := Run.phase.wanted.add(n)
	var pay: Dictionary = letters.get("over_pay", {})
	for cur: String in pay:
		last_total[cur] += pay[cur]
	return letters


## Uzbrojony efekt mocy klasy na tym spinie (last_total juz policzony): payload reels_spun.class_power
## {id, effect, ...} albo {} – free_spin {saved: cena}, blood_x2 {mult, extra: {blood}} (dolicza do last_total),
## refund {refunded: cena} (koszt wraca, gdy spin bez wygranej; 0 przy wygranej).
func _armed_effect(fx: String, price: Dictionary) -> Dictionary:
	if fx == "":
		return {}
	var cp := {"id": ReelClassPower.char_id(), "effect": fx}
	match fx:
		ReelClassPower.FX_FREE_SPIN:
			cp["saved"] = ReelFuel.cost()
		ReelClassPower.FX_BLOOD_X2:
			var mult := ReelClassPower.blood_mult()
			var extra := roundi(float(last_total[RES_BLOOD]) * (mult - 1.0))
			last_total[RES_BLOOD] += extra
			cp["mult"] = mult
			cp["extra"] = {RES_BLOOD: extra}
		ReelClassPower.FX_REFUND:
			cp["refunded"] = price.duplicate() if last_wins.is_empty() else ReelFuel.cost(true)
	return cp


## Cofnij beben (moc Zegarmistrza): przelosowuje kolumne `reel` ostatniej siatki (strumien reels), przelicza linie
## i wyplaca roznice na plus (gorszy wynik nic nie zabiera). Nowe linie Ocalonych i wyzwolenie bonusu dzialaja jak
## przy spinie. Emituje reels_spun {..., respin: true, respin_reel, total: wyplacona roznica, full_total: wynik
## siatki, cost zerowy, class_power {id, effect respin, reel, paid}} i reels_class_power_resolved.
func _respin(reel: int) -> Dictionary:
	var old_total := last_total.duplicate()
	var was_empty := last_wins.is_empty()
	var old_surv := _count_in(last_wins, RES_SURVIVOR)
	var old_letters := _count_in(last_wins, RES_WANTED)
	var g: Array[String] = grid.duplicate()
	var c := cols()
	var col := clampi(reel, 0, c - 1)
	var ids := symbol_ids()
	var weights := symbol_weights()
	for r in rows():
		var v: Variant = Rng.pick_weighted(STREAM, ids, weights)
		g[r * c + col] = str(v) if v != null else ""
	rain.drop_col(col, c)
	_set_result(g)
	var letters := _add_wanted(_count_in(last_wins, RES_WANTED) - old_letters)
	var paid := _zero_total()
	for k: Variant in paid:
		paid[k] = max(0, last_total[k] - old_total[k])
	if was_empty and not last_wins.is_empty():
		streak += 1
	var triggered := bonus_triggered_by(last_wins)
	last_shout = shout_for(last_wins, last_tier, triggered, streak)
	if triggered:
		mode = MODE_BONUS
		bonus_spins_left = bonus_spins_cfg()
	var routed: Array = []
	_add_survivors(_count_in(last_wins, RES_SURVIVOR) - old_surv, routed)
	var cp := {"id": ReelClassPower.char_id(), "effect": ReelClassPower.FX_RESPIN, "reel": col, "paid": paid}
	var payload := {
		"grid": grid.duplicate(), "lines": hit_lines.duplicate(), "spin_n": spins, "wins": last_wins.duplicate(true),
		"total": paid.duplicate(), "full_total": last_total.duplicate(), "tier": last_tier, "cost": ReelFuel.cost(true),
		"mode": MODE_NORMAL, "bonus_triggered": triggered, "bonus_spins": bonus_spins_left,
		"survivor_pending": survivor_pending, "survivor_routed": routed,
		"trigger_sym": _trigger_sym_of(last_wins) if triggered else "", "streak": streak, "respin": true,
		"respin_reel": col, "class_power": cp, "wild_cells": ReelWild.cells_of(last_wins),
		"visit_cells": ControllerVisit.cells_in(grid, c, col),
	}
	payload.merge(last_shout)
	if not letters.is_empty():
		payload["wanted"] = letters.duplicate(true)
	EventBus.emit(&"reels_spun", payload)
	_announce_bonus(payload)
	_pay(paid)
	Run.phase.wanted.announce(letters)
	class_power.resolved(ReelClassPower.FX_RESPIN, {"reel": col, "grid": grid.duplicate(), "paid": paid,
		"full_total": last_total.duplicate(), "old_total": old_total})
	Run.years_sys.visit.request(payload["visit_cells"], spins)
	return payload.duplicate(true)


func _pay(t: Dictionary) -> void:
	Run.earn(&"blood", int(t[RES_BLOOD]), SOURCE_WIN)
	Run.earn(&"souls", int(t[RES_SOULS]), SOURCE_WIN)
	Run.earn(&"scrap", int(t[RES_SCRAP]), SOURCE_WIN)
	if float(t[RES_SAND]) > 0.0:
		Hourglass.add_sand(DB.balance.s_to_ticks(float(t[RES_SAND])), SOURCE_WIN)


## Akcje dla GameAPI.available_actions() (ksztalt GameAPI._action): pull_lever {}, cost {blood}
## albo {sand_s} (reels.fuel); why reels_disabled | no_blood | no_sand | jackpot_pending.
## Wolane tylko w trakcie zycia, poza nakladkami blokujacymi Piwnice.
## Przy survivor_pending > 0 dochodza akcje reels_survivor_pick {target} w kolejnosci survivor_targets() (koszt {};
## why jak w survivor_options, w trybie bonus reels_bonus_first; preview: _survivor_preview) –
## jedyne zrodlo opcji dla UI wyboru (papirusy), pomocnikow i botow.
func actions() -> Array[Dictionary]:
	var c := can_spin()
	var out: Array[Dictionary] = [{
		"id": ACTION_PULL, "kind": KIND, "params": {}, "cost": ReelFuel.action_cost(ReelFuel.cost(_free_now())),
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


## Podglad akcji reels_survivor_pick: {target, pending}; Alembik + souls_value (wycena Dusz w kotle), time_s (saczenie),
## free (wolne kotly); monety i Dusze + currency (blood | souls), amount.
func _survivor_preview(target: String) -> Dictionary:
	var p := {"target": target, "pending": survivor_pending}
	if target == TARGET_ALEMBIC:
		p["souls_value"] = survivor_souls_value()
		p["time_s"] = DB.balance.ticks_to_s(Run.survivors.alembic_ticks())
		p["free"] = Run.survivors.free_cauldrons()
	p.merge(survivor_payout(target))
	return p


## Stan do snapshot() (typy JSON). Opcje wyboru Ocalonego – tylko akcje reels_survivor_pick (actions()).
func to_json() -> Dictionary:
	return {
		"enabled": enabled(), "cols": cols(), "rows": rows(), "symbols": _tape_ids(), "lines": line_defs(),
		"grid": grid.duplicate(), "hit_lines": hit_lines.duplicate(), "spins": spins, "cost_sand": cost_sand_s(),
		"fuel": ReelFuel.to_json(),
		"last_wins": last_wins.duplicate(true), "last_total": last_total.duplicate(), "last_tier": last_tier,
		"mode": mode, "bonus_spins_left": bonus_spins_left, "bonus_symbols": bonus_symbol_ids(),
		"bonus_spin_n": bonus_spin_n, "last_bonus": last_bonus.duplicate(true),
		"bonus_drum": bonus_drum_json(),
		"survivor_pending": survivor_pending, "dud_next": dud_next,
		"streak": streak, "class_power": class_power.to_json(),
		"hot_streak": hot.to_json(streak), "visit": Run.years_sys.visit.to_json(),
		"skip_anim": skip_anim(), "rain": rain.to_json(),
	}.merged(last_shout)


# --- okrzyki nad automatem (reels.shout) --------------------------------------------------------------------------

static func _no_shout() -> Dictionary:
	return {"shout_tier": SHOUT_NONE, "shout_mult": 0, "shout_mult_src": "", "shout_streak": false}


static func _shout_cfg(key: String, default: Variant) -> Variant:
	return DB.balance.get_value("reels.shout." + key, default)


## Okrzyk zwyklego spinu: {shout_tier 0–4, shout_mult (pieczec ×N; 0 = brak), shout_mult_src, shout_streak}.
## 0: brak wygranej, Wielki Strzal (tier >= TIER_HUGE) albo spin wlaczajacy bonus (okrzyk = Wielki Strzal / bonus).
## 1–3: najwyzszy poziom wygranej – tier >= TIER_BIG i Ocalony = 3, inaczej grade symbolu.
## 4 (mult = najwyzszy z pasujacych): streak >= tier4_streak
## i linia z grade >= tier4_grade -> min(streak, mult_max); wyplata linii >= tier4_payout_x × bazowa amount
## symbolu -> min(floor(wyplata / baza), mult_max).
## shout_mult_src: regula, ktora dala mult (SHOUT_SRC_STREAK | SHOUT_SRC_PAYOUT; "" gdy mult 0); przy
## rownym mult wygrywa wczesniejsza w kolejnosci sprawdzania: per linia seria, potem wyplata.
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
		var top := tier >= TIER_BIG or res == RES_SURVIVOR
		lvl = maxi(lvl, SHOUT_TOP if top else clampi(g, GRADE_MIN, GRADE_MAX))
		if s4 > 0 and run_streak >= s4 and g >= g4 and mini(run_streak, mult_max) > mult:
			mult = mini(run_streak, mult_max)
			src = SHOUT_SRC_STREAK
		var base := float(symbol_def(str(d["sym"])).get("amount", 0))
		if px > 0.0 and base > 0.0 and float(d["amount"]) >= px * base \
				and mini(floori(float(d["amount"]) / base), mult_max) > mult:
			mult = mini(floori(float(d["amount"]) / base), mult_max)
			src = SHOUT_SRC_PAYOUT
	out["shout_tier"] = SHOUT_ESCALATED if mult > 0 else lvl
	out["shout_mult"] = mult
	out["shout_mult_src"] = src
	return out


# --- Ocalony z automatu (linia res survivor) ----------------------------------------------------------------------

## Opcje wlaczone teraz (kolejnosc z danych).
static func survivor_targets() -> Array[String]:
	var out: Array[String] = []
	for t: Variant in _arr("reels.survivor.targets"):
		out.append(str(t))
	return out


## Stala wyplata celu {currency, amount}; {} = cel bez wyplaty (Alembik, pomocnicy).
static func survivor_payout(target: String) -> Dictionary:
	var all: Dictionary = DB.balance.get_value("reels.survivor.payouts", {})
	if not all.has(target):
		return {}
	var row: Dictionary = all[target]
	return {"currency": str(row.get("currency", "")), "amount": int(row.get("amount", 0))}


## Bledy reels.survivor (DB.validate).
static func _validate_survivor() -> Array[String]:
	var out: Array[String] = []
	var targets := survivor_targets()
	if targets.is_empty():
		out.append("balance.json reels.survivor.targets: pusta lista")
	for t in targets:
		var pay := survivor_payout(t)
		if pay.is_empty() and not FIXED_TARGETS.has(t):
			out.append("balance.json reels.survivor.targets: nieznany cel '%s'" % t)
		elif not pay.is_empty() and (not [RES_BLOOD, RES_SOULS].has(pay["currency"]) or int(pay["amount"]) < 1):
			out.append("balance.json reels.survivor.payouts.%s: currency blood | souls, amount >= 1" % t)
	return out


## Cel -> klasa pomocnika ("" = Alembik).
static func _helper_class(target: String) -> StringName:
	match target:
		TARGET_EXECUTIONER:
			return &"executioner"
		TARGET_CONFESSOR:
			return &"confessor"
	return &""


## {ok, why} wyboru celu (rekrutacja z automatu darmowa).
static func survivor_option_check(target: String) -> Dictionary:
	if not survivor_targets().has(target) or Run.survivors == null or Run.helpers == null:
		return {"ok": false, "why": WHY_DISABLED}
	var pay := survivor_payout(target)
	if not pay.is_empty():
		var ok := int(pay["amount"]) > 0
		return {"ok": ok, "why": &"" if ok else WHY_DISABLED}
	if target == TARGET_ALEMBIC:
		return Run.survivors.can_alembic()
	return Run.helpers.can_add_class(_helper_class(target))


## [{id, available, why}] w kolejnosci survivor_targets().
static func survivor_options() -> Array:
	var out: Array = []
	for t in survivor_targets():
		var c := survivor_option_check(t)
		out.append({"id": t, "available": bool(c["ok"]), "why": String(c["why"])})
	return out


static func _any_survivor_option() -> bool:
	for t in survivor_targets():
		if bool(survivor_option_check(t)["ok"]):
			return true
	return false


## Ocalony czeka na wybor, ktory da sie zrobic (blokuje wajche i wizyte kontrolera).
func survivor_waiting() -> bool:
	return survivor_pending > 0 and _any_survivor_option()


static func survivor_souls_value() -> int:
	return maxi(0, int(DB.balance.get_value("reels.survivor.souls_value", 0)))


## Wybor losu Ocalonego (sprawdz akcje wczesniej): Alembik – pierwszy wolny kociol (alembic_started), monety / Dusze –
## stala kwota od razu, Kat/Spowiednik – darmowa rekrutacja (helper_recruited {source reels, free}).
## survivor_pending -= 1,
## zdarzenie reels_survivor_picked. Zwraca payload zdarzenia.
func pick_survivor(target: String) -> Dictionary:
	var check := survivor_option_check(target)
	var ok := survivor_pending > 0 and bool(check["ok"])
	var p := {"target": target, "ok": ok, "survivor": -1, "helper": -1, "cauldron": -1, "pending": survivor_pending,
		"currency": "", "amount": 0}
	if not ok:
		p["why"] = String(check["why"]) if survivor_pending > 0 else "no_survivor"
		return p
	survivor_pending -= 1
	var s := Run.survivors.spawn(survivor_souls_value())
	var pay := survivor_payout(target)
	p["survivor"] = s.id
	if target == TARGET_ALEMBIC:
		p["cauldron"] = Run.survivors.brew(s)
	elif not pay.is_empty():
		p.merge(pay, true)
		Run.survivors.cash(s, StringName(target), StringName(str(pay["currency"])), int(pay["amount"]))
	else:
		var r := Run.helpers.recruit(s, _helper_class(target))
		p["helper"] = int(r.get("helper", -1))
	p["pending"] = survivor_pending
	EventBus.emit(&"reels_survivor_picked", p.duplicate(true))
	return p


## Ocalony bez dostepnej opcji -> Dusze za wycene reels.survivor.souls_value (bez Progu od 22.12.2026) · ROBOCZE.
func _route_default() -> String:
	var s := Run.survivors.spawn(survivor_souls_value())
	Run.earn(&"souls", s.souls_value, SOURCE_WIN)
	return ROUTE_SOULS


## Zalegli Ocaleni bez zadnej dostepnej opcji (np. kociol zajety i brak Maszyn po rozbiorce) – zamiana na Dusze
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


## Symbol bonusowy: linia 3× reels.bonus.triggers.sym_line wlacza bonus ("" = wylaczony). Wild go nie zastepuje.
static func bonus_trigger_sym() -> String:
	return str(DB.balance.get_value("reels.bonus.triggers.sym_line", ""))


## Czy zwykly spin wlacza bonus (spins > 0): trafiona linia symbolu bonusowego.
static func bonus_triggered_by(wins: Array) -> bool:
	return bonus_spins_cfg() > 0 and _trigger_sym_of(wins) != ""


## Symbol, ktory wlaczyl bonus (sym_line, gdy jego linia trafiona), inaczej "".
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


## Pola wielkiego bebna (id nagrod w kolejnosci rysowania): reels.bonus.drum bez id spoza worka; gdy zadne nie pasuje
## (np. worek podmieniony w pamieci) – po jednym polu na nagrode.
static func bonus_drum_ids() -> Array[String]:
	var known := bonus_symbol_ids()
	var out: Array[String] = []
	for v: Variant in _arr("reels.bonus.drum"):
		if known.has(str(v)):
			out.append(str(v))
	return out if not out.is_empty() else known


## Pola bebna do narysowania i losowania: [{idx, sym, res (BONUS_RES), amount (piasek w s),
## weight, chance 0..1, fallback}]. fallback true = nagroda zastepcza (brak schematu albo perka) – res i amount juz
## zastepcze, wiec pole pokazuje dokladnie to, co wyplaci.
static func bonus_fields() -> Array:
	var ids := bonus_drum_ids()
	var out: Array = []
	var total := 0.0
	var none := {RES_SCHEMATIC: schematic_candidates().is_empty(), RES_PERK: not Run.JackpotPick.possible()}
	for i in ids.size():
		var d := bonus_symbol_def(ids[i])
		var w := maxf(0.0, float(d.get("weight", 0.0))) / ids.count(ids[i])
		total += w
		var fb := bool(none.get(str(d.get("res", "")), false))
		var src: Dictionary = d.get("fallback", {}) if fb else d
		var res := str(src.get("res", RES_BLOOD))
		var amount := float(_prize(src))
		out.append({"idx": i, "sym": ids[i], "res": res, "amount": amount if res == RES_SAND else roundi(amount),
			"weight": w, "chance": 0.0, "fallback": fb})
	for f: Dictionary in out:
		f["chance"] = snappedf(float(f["weight"]) / total, CHANCE_STEP) if total > 0.0 else 0.0
	return out


## Stan bebna dla UI: {active (tryb bonus – czeka na wajche), spins_left, fields: bonus_fields(), field (ostatnio
## wylosowane pole w tym zyciu, -1 = brak)}.
func bonus_drum_json() -> Dictionary:
	return {"active": mode == MODE_BONUS, "spins_left": bonus_spins_left, "fields": bonus_fields(),
		"field": int(last_bonus.get("field", -1))}


## Bledy worka zwyklego automatu: znane res, odwolania do symboli.
static func _validate_symbols() -> Array[String]:
	var out: Array[String] = []
	for s: Dictionary in _arr("reels.symbols"):
		if not bool(s.get("wild", false)) and not bool(s.get("visit", false)) \
				and not LINE_RES.has(str(s.get("res", ""))):
			out.append("balance.json reels.symbols: nieznane res symbolu '%s'" % s.get("id", ""))
	var refs := {"reels.wild.all_wild_sym": [DB.balance.get_value("reels.wild.all_wild_sym", "")],
		"reels.bonus.triggers.sym_line": [bonus_trigger_sym()], "reels.tier_big_syms": _arr("reels.tier_big_syms")}
	for path: String in refs:
		for id: Variant in refs[path]:
			if str(id) != "" and symbol_def(str(id)).is_empty():
				out.append("balance.json %s: nieznany symbol '%s'" % [path, id])
	return out


## Bledy paliwa (ReelFuel) i danych bonusu (DB.validate): pola bebna i nagrody wskazuja na siebie nawzajem, znane res.
static func validate_bonus() -> Array[String]:
	var out: Array[String] = ReelFuel.validate()
	out.append_array(_validate_survivor())
	out.append_array(_validate_symbols())
	var drum := _arr("reels.bonus.drum").map(func(v: Variant) -> String: return str(v))
	var ids := bonus_symbol_ids()
	for v: String in drum:
		if not ids.has(v):
			out.append("balance.json reels.bonus.drum: nieznana nagroda '%s'" % v)
	for id in ids:
		if not drum.has(id):
			out.append("balance.json reels.bonus.drum: nagroda '%s' nie ma pola na bebnie" % id)
		if not BONUS_RES.has(str(bonus_symbol_def(id).get("res", ""))):
			out.append("balance.json reels.bonus.symbols: nieznane res nagrody '%s'" % id)
		var fb: Dictionary = bonus_symbol_def(id).get("fallback", {})
		if FALLBACK_RES.has(str(bonus_symbol_def(id).get("res", ""))) \
				and (not _zero_total().has(str(fb.get("res", ""))) or float(fb.get("amount", 0)) <= 0.0):
			out.append("balance.json reels.bonus.symbols: '%s' bez fallback {res: waluta, amount > 0}" % id)
	out.append_array(Run.JackpotPick.validate())
	return out


func _announce_bonus(spun: Dictionary) -> void:
	if bool(spun["bonus_triggered"]):
		EventBus.emit(&"reels_bonus_started", {"spin_n": spun["spin_n"], "trigger_sym": spun["trigger_sym"],
			"spins": bonus_spins_left, "fields": bonus_fields()})


## Kandydaci na darmowy schemat: nie kupione, nie legendarne, z kupionym poprzednikiem, cel nie poza MVP,
## Maszyna odblokowana na kursie udzialow.
static func schematic_candidates() -> Array[StringName]:
	var out: Array[StringName] = []
	if Run.schematics == null:
		return out
	for d in SchematicSystem.all_defs():
		if d.legendary or Run.schematics.is_bought(d.id) or not Run.schematics.prereq_ok(d) \
				or d.goal_kind() == &"not_in_mvp" or Run.is_family_locked(d.family) \
				or not ShareTrackSystem.is_unlocked(ShareTrackSystem.KIND_MACHINE, d.machine_id):
			continue
		out.append(d.id)
	return out


## Spin bonusowy (tryb bonus, darmowy): jedno pole wielkiego bebna -> reels_bonus_spun, potem wyplata albo darmowy
## schemat (SchematicSystem.grant -> schematic_bought {source "reels"}). Ocalony: survivor_pending rosnie przed
## zdarzeniem (jak w spin_normal). Zwraca payload reels_bonus_spun.
func spin_bonus() -> Dictionary:
	var fields := bonus_fields()
	var weights := fields.map(func(f: Dictionary) -> float: return f["weight"])
	var picked: Variant = Rng.pick_weighted(STREAM_BONUS, range(fields.size()), weights)
	var idx := int(picked) if picked != null else 0  # same zerowe wagi (tylko --override)
	var f: Dictionary = fields[idx]
	var sym := str(f["sym"])
	var res := str(f["res"])
	var amount: Variant = f["amount"]
	var total := _zero_total()
	var ids: Array = []
	var routed: Array = []
	if res == RES_SCHEMATIC:
		var pool := schematic_candidates()
		for _i in mini(int(amount), pool.size()):
			ids.append(String(pool.pop_at(Rng.randi_range(STREAM_BONUS, 0, pool.size() - 1))))
		amount = ids.size()
	elif res == RES_SURVIVOR:
		_add_survivors(int(amount), routed)
	elif total.has(res):
		total[res] = amount
	total["schematics"] = ids
	bonus_spin_n += 1
	class_power.on_bonus_spin()
	bonus_spins_left = maxi(0, bonus_spins_left - 1)
	if bonus_spins_left == 0:
		mode = MODE_NORMAL
	var jackpot := sym == str(DB.balance.get_value("reels.bonus.jackpot_sym", ""))
	last_bonus = {
		"fields": fields, "field": idx, "sym": sym, "res": res, "amount": amount, "ids": ids.duplicate(),
		"total": total, "jackpot": jackpot, "big": jackpot,
		"spins_left": bonus_spins_left, "spin_n": bonus_spin_n, "mode": MODE_BONUS,
		"grid": [sym], "prizes": [{"sym": sym, "res": res, "amount": amount, "ids": ids.duplicate()}],
		"survivor_pending": survivor_pending, "survivor_routed": routed,
	}
	EventBus.emit(&"reels_bonus_spun", last_bonus.duplicate(true))
	_pay(total)
	for id: Variant in ids:
		Run.schematics.grant(StringName(str(id)), SOURCE_WIN)
	if res == RES_PERK:
		Run.jackpot.request(int(amount))
	return last_bonus.duplicate(true)


static func _zero_total() -> Dictionary:
	return {RES_BLOOD: 0, RES_SOULS: 0, RES_SCRAP: 0, RES_SAND: 0}


static func _arr(path: String) -> Array:
	var v: Variant = DB.balance.get_value(path, [])
	return v if v is Array else []
