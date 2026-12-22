# Stan trwaly (miedzy zyciami). to_dict()/load_from_dict() symetryczne (wym. 8): --meta=plik.json w symulacji.
# Zapis: Save (user://save.json). Specyfikacja: docs/mechaniki/API.md §Meta.
# Schemat 2 (M3): active_pact, best_life_s, totals.trials_won. Schemat 3 (M5): perk_choices, last_life_top_family.
# Schemat 4 (M6): carried_helper (One Stays – klasa pomocnika na nastepne zycie).
# Schemat 5 (M9): wins (wygrane poziomy);
# circle_unlocked – od schematu 7 liczone z levels_closed.
# Schemat 6 (M11): last_character (ostatnio wybrana postac), pact_circle (Krag, na ktorym wybrano Pakt na
# ScreenPactChoice; 0 = brak wyboru), character_goals {recruited_total, lives_by_character}; Skazaniec zawsze
# w characters_unlocked (stary zapis bez postaci = Skazaniec).
# Schemat 7 (21.12.2026, poziomy trudnosci – LevelSystem): levels_closed ["krag:poziom"], level_best {"krag:poziom":
# {wave, time_s}}, circles_seen [krag], last_circle, last_level.
# circle_unlocked = odczyt z levels_closed (najwyzszy otwarty Krag); setter
# (debug, testy, migracja): Kregi ponizej n zamkniete w calosci, reszta czysta.
# Schemat 8 (22.12.2026): level_times {"krag:poziom": s} – najkrotszy czas zamkniecia poziomu.
# Schemat 9 (23.12.2026): levels_seen ["krag:poziom"] – druki poziomow juz namalowane (akcja level_seen).
# Starszy slownik -> migrate() przy load_from_dict().
extends Node

const SCHEMA_VERSION := 9
## Usuniete 21.12.2026 razem z zakupem i celami schematow (zwrot Blizn przy wczytaniu – _refund_removed_perks).
const REMOVED_PERKS: Array[String] = ["torn_corner", "remembered_drawing", "cheaper_ink"]
## Stare id perkow -> obecne (stosowane przy kazdym wczytaniu, niezaleznie od schematu; idempotentne).
## quick_conversion -> quick_recruit: decyzja autora 2026-11-02 (D32 – bez "Conversion"), Q-074.
const PERK_ALIASES := {"quick_conversion": "quick_recruit"}
const DEFAULT_CHARACTER: StringName = &"condemned"
## head_only: licznik po Lombardzie Ciala (usuniety 22.12.2026) – zostaje tylko dla zgodnosci starych zapisow.
const TOTALS_KEYS: Array[String] = ["kills", "spared", "survivors", "lives", "time_s", "trials_won", "head_only"]

var scars: int = 0
var lives_played: int = 0
var perks_owned: Array[StringName] = []
## id perka -> Blizny zaplacone (cena w chwili zakupu).
var perks_paid: Dictionary = {}
var characters_unlocked: Array[StringName] = [DEFAULT_CHARACTER]
## M11: postep celow odblokowania (CharacterSystem): {recruited_total: int, lives_by_character: {id: n}}.
var character_goals: Dictionary = {}
## M11: ostatnio wybrana postac (begin_life / play_as) – zaznaczona na ekranie wyboru, domyslna dla begin_life {}.
var last_character: StringName = DEFAULT_CHARACTER
## M11 (D13, D13b): Krag, dla ktorego gracz wybral Pakt na ScreenPactChoice (pact_choose); 0 = brak wyboru.
## Wybor trwa cala gre na tym Kregu; nowy Krag albo reset drzewa (Pakt niewyryty) – ekran wraca.
var pact_circle: int = 0
var machines_known: Array[StringName] = []
var tutorial_flags: Dictionary = {}
## Zamkniete poziomy "krag:poziom" (LevelSystem.key) – kolejnosc zamykania.
var levels_closed: Array[String] = []
## Rekordy poziomow: "krag:poziom" -> {wave: int, time_s: float}.
var level_best: Dictionary = {}
## Najkrotszy czas ZAMKNIECIA poziomu [s]: "krag:poziom" -> float (brak = niezaliczony).
var level_times: Dictionary = {}
## Ostatnio wybrany Krag i poziom (begin_life; po pierwszym zamknieciu – nowo otwarty).
var last_circle: int = 1
## Kregi, ktorych obrazek teczki gracz juz widzial malowany (akcja circle_seen; snapshot levels.circles[].seen).
var circles_seen: Array[int] = []
## Poziomy "krag:poziom", ktorych odblokowany druk gracz juz widzial malowany (akcja level_seen;
## snapshot levels.circles[].levels[].seen).
var levels_seen: Array[String] = []
var last_level: int = 1
## Najwyzszy otwarty Krag – liczony z levels_closed.
var circle_unlocked: int:
	get:
		var n := 1
		while n < DB.circle_count() and LevelSystem.is_done(n):
			n += 1
		return n
	set(n):
		levels_closed = _closed_below(n)
		last_circle = maxi(1, n)
		last_level = 1
var totals: Dictionary = {}
## Aktywny Pakt od Kregu V (L5, D13b – wybor na ScreenPactChoice w M11); &"" = brak. Reset drzewa czysci.
var active_pact: StringName = &""
## Najdluzsze zycie (czas bez pauz, s) – podsumowanie (M3).
var best_life_s: float = 0.0
## M5: wybory w perkach (id perka -> opcja), np. pact_of_the_flock -> "confessor" (akcja choose_perk_option).
var perk_choices: Dictionary = {}
## M5: rodzina z najwieksza liczba ofiar w poprzednim zyciu (Torn Corner); "" = brak.
var last_life_top_family: StringName = &""
## M6: pomocnik zabrany przez One Stays (&"" / executioner / confessor) – HelperSystem.start_life go zuzywa.
var carried_helper: StringName = &""
## M9: wygrane poziomy.
var wins: int = 0


func _init() -> void:
	reset()


func reset() -> void:
	scars = 0
	lives_played = 0
	perks_owned = []
	perks_paid = {}
	characters_unlocked = [DEFAULT_CHARACTER]
	character_goals = {}
	last_character = DEFAULT_CHARACTER
	pact_circle = 0
	machines_known = []
	tutorial_flags = {}
	levels_closed = []
	level_best = {}
	level_times = {}
	circles_seen = []
	levels_seen = []
	last_circle = 1
	last_level = 1
	active_pact = &""
	best_life_s = 0.0
	perk_choices = {}
	last_life_top_family = &""
	carried_helper = &""
	wins = 0
	totals = {}
	for key in TOTALS_KEYS:
		totals[key] = 0


## Tylko typy JSON (StringName -> String), klucze w stalej kolejnosci.
func to_dict() -> Dictionary:
	return {
		"schema": SCHEMA_VERSION,
		"scars": scars,
		"lives_played": lives_played,
		"perks_owned": _names_to_strings(perks_owned),
		"perks_paid": perks_paid.duplicate(true),
		"characters_unlocked": _names_to_strings(characters_unlocked),
		"character_goals": character_goals.duplicate(true),
		"last_character": String(last_character),
		"pact_circle": pact_circle,
		"machines_known": _names_to_strings(machines_known),
		"tutorial_flags": tutorial_flags.duplicate(true),
		"circle_unlocked": circle_unlocked,
		"levels_closed": levels_closed.duplicate(),
		"level_best": level_best.duplicate(true),
		"level_times": level_times.duplicate(),
		"circles_seen": circles_seen.duplicate(),
		"levels_seen": levels_seen.duplicate(),
		"last_circle": last_circle,
		"last_level": last_level,
		"totals": totals.duplicate(true),
		"active_pact": String(active_pact),
		"best_life_s": best_life_s,
		"perk_choices": perk_choices.duplicate(true),
		"last_life_top_family": String(last_life_top_family),
		"carried_helper": String(carried_helper),
		"wins": wins,
	}


## Wczytuje stan z slownika (np. z JSON – liczby jako float sa rzutowane). Brakujace pola = wartosci swiezego konta.
## Starszy schemat jest najpierw migrowany (migrate). Nowszy niz SCHEMA_VERSION – Save go nie wczytuje (read_only).
func load_from_dict(src: Dictionary) -> void:
	var d := migrate(src)
	reset()
	scars = int(d.get("scars", scars))
	lives_played = int(d.get("lives_played", lives_played))
	perks_owned = _strings_to_names(d.get("perks_owned", []))
	perks_paid = {}
	var paid: Variant = d.get("perks_paid", {})
	if paid is Dictionary:
		for key: Variant in paid:
			perks_paid[str(key)] = int(paid[key])
	var chars := _strings_to_names(d.get("characters_unlocked", [String(DEFAULT_CHARACTER)]))
	characters_unlocked = []
	if not chars.has(DEFAULT_CHARACTER):
		characters_unlocked.append(DEFAULT_CHARACTER)
	for c in chars:
		if not characters_unlocked.has(c):
			characters_unlocked.append(c)
	var goals: Variant = d.get("character_goals", {})
	character_goals = _json_ints((goals as Dictionary).duplicate(true)) if goals is Dictionary else {}
	last_character = StringName(str(d.get("last_character", String(DEFAULT_CHARACTER))))
	if not characters_unlocked.has(last_character):
		last_character = DEFAULT_CHARACTER
	pact_circle = maxi(0, int(d.get("pact_circle", 0)))
	machines_known = _strings_to_names(d.get("machines_known", []))
	tutorial_flags = {}
	var flags: Variant = d.get("tutorial_flags", {})
	if flags is Dictionary:
		for key: Variant in flags:
			tutorial_flags[str(key)] = bool(flags[key])
	_load_levels(d)
	var t: Variant = d.get("totals", {})
	if t is Dictionary:
		for key: Variant in t:
			totals[str(key)] = int(t[key])
	active_pact = StringName(str(d.get("active_pact", "")))
	best_life_s = float(d.get("best_life_s", 0.0))
	perk_choices = {}
	var pc: Variant = d.get("perk_choices", {})
	if pc is Dictionary:
		for key: Variant in pc:
			perk_choices[str(key)] = str(pc[key])
	last_life_top_family = StringName(str(d.get("last_life_top_family", "")))
	carried_helper = StringName(str(d.get("carried_helper", "")))
	wins = maxi(0, int(d.get("wins", 0)))


func _load_levels(d: Dictionary) -> void:
	levels_closed = []
	var closed: Variant = d.get("levels_closed", [])
	if closed is Array:
		for k: Variant in closed:
			if not levels_closed.has(str(k)):
				levels_closed.append(str(k))
	circles_seen = []
	var seen: Variant = d.get("circles_seen", [])
	if seen is Array:
		for n: Variant in seen:
			if not circles_seen.has(int(n)):
				circles_seen.append(int(n))
	levels_seen = []
	var lv_seen: Variant = d.get("levels_seen", [])
	if lv_seen is Array:
		for k: Variant in lv_seen:
			if not levels_seen.has(str(k)):
				levels_seen.append(str(k))
	level_best = {}
	var best: Variant = d.get("level_best", {})
	if best is Dictionary:
		for k: Variant in best:
			var b: Variant = (best as Dictionary)[k]
			if b is Dictionary:
				level_best[str(k)] = {"wave": int((b as Dictionary).get("wave", 0)),
					"time_s": float((b as Dictionary).get("time_s", 0.0))}
	level_times = {}
	var times: Variant = d.get("level_times", {})
	if times is Dictionary:
		for k: Variant in times:
			var t := float((times as Dictionary)[k])
			if t > 0.0:
				level_times[str(k)] = t
	last_circle = maxi(1, int(d.get("last_circle", 1)))
	last_level = maxi(1, int(d.get("last_level", 1)))


## Poziomy wszystkich Kregow ponizej n (kazdy zrobiony w calosci).
static func _closed_below(n: int) -> Array[String]:
	var out: Array[String] = []
	for c in range(1, n):
		for lv in range(1, LevelSystem.level_count() + 1):
			out.append(LevelSystem.key(c, lv))
	return out


## Migracja slownika Meta do SCHEMA_VERSION (brak pola schema = 1).
## 8 -> 9 (23.12.2026): levels_seen = zamkniete poziomy (reszta do namalowania).
## 7 -> 8 (22.12.2026): level_times z level_best zamknietych poziomow (rekord na ostatniej fali).
## 6 -> 7 (21.12.2026): Kregi ponizej dawnego circle_unlocked = 3/3, ostatni wybor = dawny najwyzszy Krag, poziom 1.
## 5 -> 6 (M11): characters_unlocked [condemned] (gdy brak), character_goals {}, last_character condemned,
## pact_circle 0 (wybor Paktu na Kregu V+ jeszcze raz – ScreenPactChoice).
## 4 -> 5 (M9): wins 0 (dawne best_years ignorowane od 22.12.2026).
## 3 -> 4 (M6): carried_helper "".
## 2 -> 3 (M5): perk_choices {}, last_life_top_family "".
## 1 -> 2 (M3): active_pact "", best_life_s 0,
## totals.trials_won 0, perks_paid dla wyrytych bez ceny = 0 (zwrot przy resecie 0).
static func migrate(src: Dictionary) -> Dictionary:
	var d := src.duplicate(true)
	var from := int(d.get("schema", 1))
	if from < 2:
		d["active_pact"] = str(d.get("active_pact", ""))
		d["best_life_s"] = float(d.get("best_life_s", 0.0))
		var t: Dictionary = d.get("totals", {}) if d.get("totals", {}) is Dictionary else {}
		t["trials_won"] = int(t.get("trials_won", 0))
		d["totals"] = t
		var paid: Dictionary = d.get("perks_paid", {}) if d.get("perks_paid", {}) is Dictionary else {}
		var owned: Variant = d.get("perks_owned", [])
		if owned is Array:
			for p: Variant in owned:
				if not paid.has(str(p)):
					paid[str(p)] = 0
		d["perks_paid"] = paid
		d["schema"] = 2
	if int(d.get("schema", 1)) < 3:
		d["perk_choices"] = d.get("perk_choices", {}) if d.get("perk_choices", {}) is Dictionary else {}
		d["last_life_top_family"] = str(d.get("last_life_top_family", ""))
		d["schema"] = 3
	if int(d.get("schema", 1)) < 4:
		d["carried_helper"] = str(d.get("carried_helper", ""))
		d["schema"] = 4
	if int(d.get("schema", 1)) < 5:
		d["wins"] = int(d.get("wins", 0))
		d["schema"] = 5
	if int(d.get("schema", 1)) < 6:
		var ch: Variant = d.get("characters_unlocked", [])
		d["characters_unlocked"] = ch if ch is Array and not (ch as Array).is_empty() else [String(DEFAULT_CHARACTER)]
		d["character_goals"] = d.get("character_goals", {}) if d.get("character_goals", {}) is Dictionary else {}
		d["last_character"] = str(d.get("last_character", String(DEFAULT_CHARACTER)))
		d["pact_circle"] = int(d.get("pact_circle", 0))
		d["schema"] = 6
	if int(d.get("schema", 1)) < 7:
		var top := clampi(int(d.get("circle_unlocked", 1)), 1, DB.circle_count())
		d["levels_closed"] = _closed_below(top)
		d["level_best"] = {}
		d["circles_seen"] = range(1, top)
		d["last_circle"] = top
		d["last_level"] = 1
		d["schema"] = 7
	if int(d.get("schema", 1)) < 8:
		d["level_times"] = _times_from_best(d)
		d["schema"] = 8
	if int(d.get("schema", 1)) < 9:
		var done: Variant = d.get("levels_closed", [])
		d["levels_seen"] = (done as Array).duplicate() if done is Array else []
		d["schema"] = 9
	_apply_perk_aliases(d)
	_refund_removed_perks(d)
	return d


## Mapuje stare id perkow (PERK_ALIASES) w perks_owned (bez duplikatow, kolejnosc zachowana) i perks_paid
## (gdy oba klucze istnieja – zostaje wieksza cena, zeby zwrot przy resecie niczego nie zgubil).
static func _apply_perk_aliases(d: Dictionary) -> void:
	var owned: Variant = d.get("perks_owned", [])
	if owned is Array:
		var out: Array = []
		for p: Variant in owned:
			var id := str(PERK_ALIASES.get(str(p), str(p)))
			if not out.has(id):
				out.append(id)
		d["perks_owned"] = out
	var paid: Variant = d.get("perks_paid", {})
	if paid is Dictionary:
		var out_paid: Dictionary = {}
		for key: Variant in paid:
			var id := str(PERK_ALIASES.get(str(key), str(key)))
			var price := int(paid[key])
			out_paid[id] = maxi(price, int(out_paid.get(id, 0))) if out_paid.has(id) else price
		d["perks_paid"] = out_paid


## Perki usuniete z gry (REMOVED_PERKS): znikaja z perks_owned / perks_paid / perk_choices, zaplacone Blizny wracaja
## do puli. Dziala przy kazdym wczytaniu (idempotentne – po zwrocie wpisow juz nie ma).
static func _refund_removed_perks(d: Dictionary) -> void:
	var owned: Variant = d.get("perks_owned", [])
	var paid: Variant = d.get("perks_paid", {})
	var picks: Variant = d.get("perk_choices", {})
	for id in REMOVED_PERKS:
		if owned is Array:
			(owned as Array).erase(id)
		if picks is Dictionary:
			(picks as Dictionary).erase(id)
		if paid is Dictionary and (paid as Dictionary).has(id):
			d["scars"] = int(d.get("scars", 0)) + int(paid[id])
			(paid as Dictionary).erase(id)


## Wczytuje Meta z pliku JSON (--meta=plik.json). Akceptuje sam slownik Meta albo zapis {"meta": {...}}.
func load_from_file(file_path: String) -> bool:
	if not FileAccess.file_exists(file_path):
		push_error("Meta: brak pliku %s" % file_path)
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(file_path))
	if not parsed is Dictionary:
		push_error("Meta: %s nie jest obiektem JSON" % file_path)
		return false
	var d: Dictionary = parsed
	if d.has("meta") and d["meta"] is Dictionary:
		d = d["meta"]
	load_from_dict(d)
	return true


## Liczby z JSON (float) -> int w character_goals (rekurencyjnie; slowniki zostaja).
static func _json_ints(d: Dictionary) -> Dictionary:
	for k: Variant in d.keys():
		var v: Variant = d[k]
		if v is float:
			d[k] = int(v)
		elif v is Dictionary:
			d[k] = _json_ints(v)
	return d


static func _names_to_strings(arr: Array[StringName]) -> Array:
	var out: Array = []
	for n in arr:
		out.append(String(n))
	return out


static func _strings_to_names(v: Variant) -> Array[StringName]:
	var out: Array[StringName] = []
	if v is Array:
		for s: Variant in v:
			out.append(StringName(str(s)))
	return out


## Czasy zamkniecia ze starego zapisu: zamkniety poziom z rekordem na ostatniej fali.
static func _times_from_best(d: Dictionary) -> Dictionary:
	var out := {}
	var best: Variant = d.get("level_best", {})
	var closed: Variant = d.get("levels_closed", [])
	if not best is Dictionary or not closed is Array:
		return out
	for k: Variant in closed:
		var b: Variant = (best as Dictionary).get(str(k), null)
		var parts := str(k).split(":")
		if not b is Dictionary or parts.size() < 2:
			continue
		var total := LevelSystem.waves(int(parts[0]), int(parts[1]))
		var t := float((b as Dictionary).get("time_s", 0.0))
		if total > 0 and int((b as Dictionary).get("wave", 0)) >= total and t > 0.0:
			out[str(k)] = t
	return out
