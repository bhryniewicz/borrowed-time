# Postacie (M11 – H1–H4, D22, D22b): definicje z data/characters/, plus/minus przez EffectSystem (zrodlo
# character:<id>, nakladane PRZED perkami), Maszyna startowa, postep celow i odblokowania.
# Stan wylacznie w Meta (characters_unlocked, character_goals, last_character, lives_played, best_life_s) –
# system nie ma wlasnego stanu ani ticku (jak ShareTrackSystem). Odblokowanie TYLKO na rozliczeniu
# zycia (settle – GameAPI._settle przed life_settled; cel spelniony w trakcie zycia niczego nie odblokowuje).
# Zadnego `if character == ...` – postac rozni sie wylacznie danymi. Specyfikacja: mechaniki/12, API.md.
class_name CharacterSystem
extends RefCounted

const Digest := preload("res://scripts/systems/summary_digest.gd")
const SOURCE_PREFIX := "character:"
const WHY_LOCKED: StringName = &"locked"
const WHY_UNKNOWN: StringName = &"unknown_character"
const MODE_ANY := "any"
## Klucze Meta.character_goals: zrekrutowani Ocaleni lacznie (Pokutnik) i zycia per postac (plakietka NEW, metryki).
const KEY_RECRUITED := "recruited_total"
const KEY_LIVES_BY := "lives_by_character"
## Oznaki klasy: {id postaci: [znaki]}. clean – wygrane zlecenie bez zadnej umowy obcej firmy; id firmy (autor
## 29.12.2026) – pokonany boss tej firmy (deals.json firms[].boss_id; ROBOCZE: boss fabularny), gdy gracz mial juz
## wtedy jej umowe (uniewazniona tez sie liczy). Wynik zlecenia nie ma dla firm znaczenia, jak przy pieczatkach bossow.
## Poziom ukonczenia klasy to osobna sprawa: Depth.done_level. Oznaki ze starszych zapisow zostaja.
const KEY_MARKS_BY := "marks_by_character"
const MARK_CLEAN := "clean"
const GOAL_LIVES := "lives_played"
const GOAL_RECRUITED := "recruited_total"
const GOAL_BEST_LIFE := "best_life_s"
## Kurs udzialow: laczne Udzialy, prog z data/share_track.json (ShareTrackSystem).
const GOAL_SHARES := "shares"


static func def_of(id: StringName) -> CharacterDef:
	return DB.get_def(&"characters", id) as CharacterDef


## Definicje po `order` (potem id) – kolejnosc ekranu wyboru i miniatur.
static func all_defs() -> Array[CharacterDef]:
	var out: Array[CharacterDef] = []
	for r: Resource in DB.all(&"characters"):
		if r is CharacterDef:
			out.append(r as CharacterDef)
	out.sort_custom(func(a: CharacterDef, b: CharacterDef) -> bool:
		return a.order < b.order or (a.order == b.order and String(a.id) < String(b.id)))
	return out


## Odblokowana: w Meta.characters_unlocked albo startowa (unlock {}).
static func is_unlocked(id: StringName) -> bool:
	var def := def_of(id)
	if def == null:
		return false
	return def.is_starter() or Meta.characters_unlocked.has(id)


## {ok, why}: unknown_character / locked (allow_locked – symulacja --allow-locked).
static func can_play(id: StringName, allow_locked: bool = false) -> Dictionary:
	if def_of(id) == null:
		return {"ok": false, "why": WHY_UNKNOWN}
	if not allow_locked and not is_unlocked(id):
		return {"ok": false, "why": WHY_LOCKED}
	return {"ok": true, "why": &""}


## Odblokowane postacie z definicja (kolejnosc ekranu).
static func unlocked_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for d in all_defs():
		if is_unlocked(d.id):
			out.append(d.id)
	return out


## H1: ekran wyboru dopiero, gdy odblokowana jest wiecej niz jedna postac.
static func select_needed() -> bool:
	return unlocked_ids().size() > 1


## Postac dla begin_life bez parametru: ostatnio wybrana (gdy grywalna), inaczej Skazaniec.
static func default_character() -> StringName:
	return Meta.last_character if is_unlocked(Meta.last_character) else Meta.DEFAULT_CHARACTER


## Nakłada plus i minus postaci (efekty z katalogu, zrodlo character:<id>). Wolane w GameAPI.start_life po
## EffectSystem.reset (Run.start), PRZED apply_life_start (perki). Zwraca typy nalozonych efektow.
static func apply(effects: EffectSystem, id: StringName) -> Array[String]:
	var out: Array[String] = []
	var def := def_of(id)
	if def == null or effects == null:
		return out
	var source := StringName(SOURCE_PREFIX + String(id))
	for e in def.effects():
		if effects.apply_effect(e, source):
			out.append(str(e.get("type", "")))
	return out


## Maszyna startowa postaci; brak definicji/Maszyny -> balance machines.start_machine (Skazaniec, H2).
static func start_machine(id: StringName) -> StringName:
	var def := def_of(id)
	if def != null and def.start_machine != &"" and DB.machine(def.start_machine) != null:
		return def.start_machine
	return StringName(str(DB.balance.get_value("machines.start_machine", "")))


## Cel warunku postaci `id`: liczba albo sciezka balance.json; shares – prog postaci na kursie udzialow.
static func goal_target(g: Dictionary, id: StringName) -> float:
	if str(g.get("kind", "")) == GOAL_SHARES:
		var at := ShareTrackSystem.threshold(ShareTrackSystem.KIND_PERSON, id)
		return float(at) if at >= 0 else INF
	return DB.balance.resolve_num(g.get("target", 0), 0.0)


## Biezacy stan licznika (Meta – postep laczny, nie przepada).
static func goal_current(g: Dictionary) -> float:
	match str(g.get("kind", "")):
		GOAL_SHARES:
			return float(Meta.scars)
		GOAL_LIVES:
			return float(Meta.lives_played)
		GOAL_RECRUITED:
			return float(Meta.character_goals.get(KEY_RECRUITED, 0))
		GOAL_BEST_LIFE:
			return Meta.best_life_s
	return 0.0


## Postep warunkow: [{kind, current, target, met}] (UI: UnlockGoalRow, plansza GOALS MET; boty, Analityk).
static func progress(id: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var def := def_of(id)
	if def == null:
		return out
	for g in def.goals():
		var kind := str(g.get("kind", ""))
		var cur := goal_current(g)
		var target := goal_target(g, id)
		out.append({"kind": kind, "current": cur, "target": target, "met": cur + ResolveSystem.EPS >= target})
	return out


## Warunek zablokowanej postaci dla podpowiedzi UI: {key, args {n}, name_args {name: klucz tr()}} – pierwszy warunek
## z text_key; UI: tr(key).format(args + przetlumaczone name_args). {} = postac odblokowana albo bez tekstu.
static func unlock_hint(id: StringName) -> Dictionary:
	var def := def_of(id)
	if def == null or is_unlocked(id):
		return {}
	for g in def.goals():
		if str(g.get("text_key", "")) == "":
			continue
		return {"key": str(g["text_key"]), "args": {"n": roundi(goal_target(g, id))}, "name_args": {}}
	return {}


## Warunki spelnione wg mode (any – ktorykolwiek, all – wszystkie). Startowa – zawsze.
static func goals_met(id: StringName) -> bool:
	var def := def_of(id)
	if def == null:
		return false
	if def.is_starter():
		return true
	var rows := progress(id)
	if rows.is_empty():
		return false
	var any := def.mode() == MODE_ANY
	for r in rows:
		if any and bool(r["met"]):
			return true
		if not any and not bool(r["met"]):
			return false
	return not any


## Nowe odblokowania (kolejnosc ekranu): dopisuje do Meta.characters_unlocked, emituje character_unlocked.
## Wolane z settle (H3: na life_settled) i akcji debug_add_scars.
static func check_unlocks() -> Array[StringName]:
	var out: Array[StringName] = []
	for d in all_defs():
		if d.is_starter() or Meta.characters_unlocked.has(d.id) or not goals_met(d.id):
			continue
		Meta.characters_unlocked.append(d.id)
		out.append(d.id)
		var goals: Array = []
		for r in progress(d.id):
			goals.append(r.duplicate())
		EventBus.emit(&"character_unlocked", {
			"character": String(d.id), "life": Meta.lives_played, "mode": d.mode(), "goals": goals,
			"unlocked": Meta.characters_unlocked.size(),
		})
	return out


## Rozliczenie (GameAPI._settle po LifeSystem.settle – Meta.lives_played, best_life_s juz nowe):
## licznik rekrutacji (summary.recruits – HelperSystem; najem nie liczy sie), zycia postaci, potem odblokowania.
## Uzupelnia summary o unlocks, character_goals, side_deals_signed i new_marks (znaki klasy zdobyte teraz).
## Na koncu gotowe pola raportu (summary_digest.gd: cleared_total, machines_total, unlocked_items).
static func settle(summary: Dictionary) -> Array[StringName]:
	var goals := Meta.character_goals
	goals[KEY_RECRUITED] = int(goals.get(KEY_RECRUITED, 0)) + int(summary.get("recruits", 0))
	var by: Dictionary = goals.get(KEY_LIVES_BY, {}) if goals.get(KEY_LIVES_BY, {}) is Dictionary else {}
	var ch := str(summary.get("character", String(Meta.DEFAULT_CHARACTER)))
	by[ch] = int(by.get(ch, 0)) + 1
	goals[KEY_LIVES_BY] = by
	summary["side_deals_signed"] = side_deals_signed()
	summary["new_marks"] = _earn_marks(ch, bool(summary.get("won", false)))
	var unlocks := check_unlocks()
	summary["unlocks"] = unlocks.map(func(u: StringName) -> String: return String(u))
	summary["character_goals"] = goals.duplicate(true)
	Digest.fill(summary)
	return unlocks


## Kolejnosc znakow klasy: bez umow, potem firmy z danych.
static func mark_ids() -> Array[String]:
	var out: Array[String] = [MARK_CLEAN]
	for f: Dictionary in DB.side_deals.get("firms", []):
		out.append(str(f["id"]))
	return out


## Znaki zdobyte postacia.
static func marks_of(id: StringName) -> Array:
	var by: Variant = Meta.character_goals.get(KEY_MARKS_BY, {})
	var list: Variant = (by as Dictionary).get(String(id), []) if by is Dictionary else []
	return list if list is Array else []


## Czy w tym zyciu padl boss firmy `firm` podczas umowy z nia.
static func _firm_boss_beaten(firm: String) -> bool:
	if Run.phase == null or Run.side_deals == null:
		return false
	var boss := str(Run.side_deals.firm_def(firm).get("boss_id", ""))
	return Run.phase.beaten_bosses.any(func(b: Dictionary) -> bool:
		return str(b["id"]) == boss and (b["firms"] as Array).has(firm))


## Koniec zlecenia postaci `ch` (`won` – wygrane): dopisuje nalezne znaki, zwraca nowe.
static func _earn_marks(ch: String, won: bool) -> Array:
	var had := marks_of(StringName(ch))
	var fresh: Array = mark_ids().filter(func(m: String) -> bool:
		var due := won and side_deals_signed() == 0 if m == MARK_CLEAN else _firm_boss_beaten(m)
		return due and not had.has(m))
	if not fresh.is_empty():
		var by: Dictionary = Meta.character_goals.get(KEY_MARKS_BY, {})
		by[ch] = had + fresh
		Meta.character_goals[KEY_MARKS_BY] = by
	return fresh


## Tylko zdobyte oznaki w kolejnosci mark_ids; [] = zadnej. `got` zawsze true (zgodnosc z widokiem).
static func _marks_json(id: StringName) -> Array:
	var had := marks_of(id)
	return mark_ids().filter(func(m: String) -> bool: return had.has(m)).map(func(m: String) -> Dictionary:
		return {"id": m, "got": true})


## Umowy obcych firm podpisane w tym zyciu, takze uniewaznione przez kontrolera.
static func side_deals_signed() -> int:
	return Run.side_deals.signed.size() + Run.side_deals.voided.size() if Run.side_deals != null else 0


## Zycia rozegrane postacia (Meta.character_goals.lives_by_character).
static func lives_as(id: StringName) -> int:
	var by: Variant = Meta.character_goals.get(KEY_LIVES_BY, {})
	return int((by as Dictionary).get(String(id), 0)) if by is Dictionary else 0


static func _effects_json(list: Array[Dictionary]) -> Array:
	var out: Array = []
	for e in list:
		out.append(EffectSystem.resolve_numbers(e))
	return out


## Dane postaci dla UI i botow (typy JSON): teksty, Maszyna startowa, plus/minus (liczby rozwiazane), warunki
## z postepem, unlocked, new (odblokowana, jeszcze nie grana – plakietka NEW), art; stan klasy: deep_open (glebia),
## bosses, done_level / done_max (ukonczenie), marks (tylko zdobyte), difficulties (poziomy z powodem zamkniecia).
static func character_json(def: CharacterDef) -> Dictionary:
	var unlocked := is_unlocked(def.id)
	return {
		"id": String(def.id), "order": def.order, "unlocked": unlocked,
		"new": unlocked and not def.is_starter() and lives_as(def.id) == 0, "lives": lives_as(def.id),
		"starter": def.is_starter(), "name_key": def.name_key, "motto_key": def.motto_key, "style_key": def.style_key,
		"locked_hint_key": def.locked_hint_key, "boon_key": def.boon_key, "bane_key": def.bane_key,
		"boon_args": TextFmt.args(def.boon_args, def), "bane_args": TextFmt.args(def.bane_args, def),
		"start_machine": String(start_machine(def.id)), "boon": _effects_json(def.boon), "bane": _effects_json(def.bane),
		"mode": def.mode() if not def.is_starter() else "", "goals": progress(def.id),
		"unlock_hint": unlock_hint(def.id),
		"met": goals_met(def.id),
		"deep_open": PhaseSystem.Depth.is_open(def.id), "bosses": PhaseSystem.Depth.bosses_json(def.id),
		"done_level": PhaseSystem.Depth.done_level(def.id), "done_max": PhaseSystem.Depth.boss_floors().size(),
		"marks": _marks_json(def.id), "difficulties": StartFlow.difficulties(def.id),
		"class_power": ReelClassPower.info(String(def.id)),
		"trait_name_key": def.trait_name_key, "trait_key": def.trait_key,
		"trait_args": TextFmt.args(def.trait_args, def), "traits": _effects_json(def.traits),
	}


## Wszystkie postacie (snapshot.characters).
static func to_json() -> Array:
	var out: Array = []
	for d in all_defs():
		out.append(character_json(d))
	return out
