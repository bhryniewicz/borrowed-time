# Stan trwaly (miedzy zyciami). to_dict()/load_from_dict() symetryczne (wym. 8): --meta=plik.json w symulacji.
# Zapis: Save (user://save.json). Specyfikacja: docs/mechaniki/API.md §Meta.
# Pola active_pact, pact_circle, tutorial_flags usuniete 22.12.2026 (w starych zapisach ignorowane).
# Schemat 2 (M3): best_life_s, totals.trials_won. Schemat 3 (M5): last_life_top_family.
# Schemat 4 (M6): carried_helper (One Stays – klasa pomocnika na nastepne zycie).
# Schemat 5 (M9): wins (wygrane biegi).
# Schemat 6 (M11): last_character (ostatnio wybrana postac), character_goals
# {recruited_total, lives_by_character}; Skazaniec zawsze w characters_unlocked (stary zapis bez postaci = Skazaniec).
# Schematy 7–9 (21–23.12.2026): stan wyboru Kregu i poziomu (levels_closed, level_best, level_times, levels_seen,
# circles_seen, last_circle, last_level, circle_unlocked) – usuniety 25.12.2026, w starych zapisach ignorowany.
# Schemat 10 (24.12.2026, Kurs udzialow zamiast Akt): scars = LACZNE zarobione Udzialy (nic ich nie wydaje; stary
# zapis: stan konta + perks_paid), shares_seen; pola perks_owned, perks_paid, perk_choices znikaja.
# Schemat 11 (26.12.2026): character_goals.done_by_character {id: 1 | 2} – poziom 2 = wygrana bez umow obcych firm.
# Schemat 12 (27.12.2026): deep_unlocked, boss_stamps; stary zapis zaczyna bez odblokowanej glebi, takze z wygranymi.
# Schemat 13 (27.12.2026): boss_stamps osobno dla kazdej postaci (z nich glebia, trudnosc i ukonczenie klasy; pole
# deep_unlocked znika), character_goals.marks_by_character zamiast done_by_character.
# shares_pending (24.12.2026, bez zmiany schematu – brak = 0): premia czekajaca na decyzje ShareGambleSystem.
# bestiary, bestiary_new (28.12.2026, bez zmiany schematu – brak = nikt jeszcze nie spotkany): Dziennik.
# Starszy slownik -> migrate() przy load_from_dict().
extends Node

const SCHEMA_VERSION := 13
const DEFAULT_CHARACTER: StringName = &"condemned"
## head_only: licznik po Lombardzie Ciala (usuniety 22.12.2026) – zostaje tylko dla zgodnosci starych zapisow.
const TOTALS_KEYS: Array[String] = ["kills", "spared", "survivors", "lives", "time_s", "trials_won", "head_only"]

## Udzialy: laczny kurs – tylko rosnie (ShareTrackSystem.earn).
var scars: int = 0
## Kurs, do ktorego ekran Kurs udzialow juz dorysowal linie (akcja share_track_seen).
var shares_seen: int = 0
## Premia ostatniego zlecenia, o ktora trwa oferta „postaw premie” (jeszcze poza kursem); 0 = brak oferty.
var shares_pending: int = 0
var lives_played: int = 0
var characters_unlocked: Array[StringName] = [DEFAULT_CHARACTER]
## M11: postep celow odblokowania (CharacterSystem): {recruited_total: int, lives_by_character: {id: n},
## marks_by_character: {id: [clean, <firma>…]}}.
var character_goals: Dictionary = {}
## M11: ostatnio wybrana postac (begin_life / play_as) – zaznaczona na ekranie wyboru, domyslna dla begin_life {}.
var last_character: StringName = DEFAULT_CHARACTER
## Ostatnio wybrany poziom trudnosci (26.12.2026, bez zmiany schematu – brak = "" = pierwszy poziom z danych).
var last_difficulty: StringName = &""
var machines_known: Array[StringName] = []
var totals: Dictionary = {}
## Najdluzsze zycie (czas bez pauz, s) – podsumowanie (M3).
var best_life_s: float = 0.0
## M5: wybory w perkach (id perka -> opcja, np. klasa pomocnika) (akcja choose_perk_option).
var perk_choices: Dictionary = {}
## M5: rodzina z najwieksza liczba ofiar w poprzednim zyciu (Torn Corner); "" = brak.
var last_life_top_family: StringName = &""
## M6: pomocnik zabrany przez One Stays (&"" / executioner / confessor) – HelperSystem.start_life go zuzywa.
var carried_helper: StringName = &""
## M9: wygrane biegi.
var wins: int = 0
## Pieczatki bossow glownych: {id postaci: {pietro (tekst): ile razy pokonany}} (odczyt: run_depth.gd).
var boss_stamps: Dictionary = {}
## Osiagniecia: {id bossa glownego (BossPool.is_main): ile razy pokonany}, wszystkie postacie razem (Depth.settle).
## Bez zmiany schematu: brak w zapisie = boss pietra base z pieczatek.
var main_bosses_beaten: Dictionary = {}
## Dziennik (journal_system.gd): spotkane stwory {id stwora albo "boss:<id>": ile zabitych} i te, ktorych gracz jeszcze
## nie obejrzal.
var bestiary: Dictionary = {}
var bestiary_new: Array[String] = []
## Odblokowanie glebi ogloszone raz w calej grze (raport: punkt i telefon z Kadr – Depth.settle). Bez zmiany schematu:
## brak w zapisie = true, gdy ktoras postac ma juz pieczatke bossa.
var floors_announced: bool = false
## Samouczek: pytanie przy pierwszej nowej grze juz padlo / szkolenie przerobione (brak w zapisie = false).
var tutorial_asked: bool = false
var tutorial_seen: bool = false
## Samouczek: gracz poprosil w Ustawieniach o powtorke – nastepna nowa gra znowu pyta (brak w zapisie = false).
var tutorial_replay: bool = false
## Przystanki na pelnym ekranie, z ktorych gracz wyszedl klikiem w pasek trasy (Sklep, spotkanie opuszczone bez
## wyboru: PlayWait.needs_click), we wszystkich zyciach – PhaseSystem przy wyjsciu; po
## ui.route_hint_times napis pod paskiem trasy znika. Bez zmiany schematu: brak w zapisie = 0.
var full_stops: int = 0
## Intro obejrzane albo pominiete (main.gd) – gra tylko przy pierwszej nowej grze. Brak w zapisie = false.
var intro_seen: bool = false


func _init() -> void:
	reset()


func reset() -> void:
	scars = 0
	shares_seen = 0
	shares_pending = 0
	lives_played = 0
	characters_unlocked = [DEFAULT_CHARACTER]
	character_goals = {}
	last_character = DEFAULT_CHARACTER
	last_difficulty = &""
	machines_known = []
	best_life_s = 0.0
	last_life_top_family = &""
	carried_helper = &""
	wins = 0
	boss_stamps = {}
	main_bosses_beaten = {}
	bestiary = {}
	bestiary_new = []
	floors_announced = false
	tutorial_asked = false
	tutorial_seen = false
	tutorial_replay = false
	full_stops = 0
	intro_seen = false
	totals = {}
	for key in TOTALS_KEYS:
		totals[key] = 0


## Tylko typy JSON (StringName -> String), klucze w stalej kolejnosci.
func to_dict() -> Dictionary:
	return {
		"schema": SCHEMA_VERSION,
		"scars": scars,
		"shares_seen": shares_seen,
		"shares_pending": shares_pending,
		"lives_played": lives_played,
		"characters_unlocked": _names_to_strings(characters_unlocked),
		"character_goals": character_goals.duplicate(true),
		"last_character": String(last_character),
		"last_difficulty": String(last_difficulty),
		"machines_known": _names_to_strings(machines_known),
		"totals": totals.duplicate(true),
		"best_life_s": best_life_s,
		"last_life_top_family": String(last_life_top_family),
		"carried_helper": String(carried_helper),
		"wins": wins,
		"boss_stamps": boss_stamps.duplicate(true),
		"main_bosses_beaten": main_bosses_beaten.duplicate(),
		"bestiary": bestiary.duplicate(),
		"bestiary_new": bestiary_new.duplicate(),
		"floors_announced": floors_announced,
		"tutorial_asked": tutorial_asked,
		"tutorial_seen": tutorial_seen,
		"tutorial_replay": tutorial_replay,
		"full_stops": full_stops,
		"intro_seen": intro_seen,
	}


## Wczytuje stan z slownika (np. z JSON – liczby jako float sa rzutowane). Brakujace pola = wartosci swiezego konta.
## Starszy schemat jest najpierw migrowany (migrate). Nowszy niz SCHEMA_VERSION – Save go nie wczytuje (read_only).
func load_from_dict(src: Dictionary) -> void:
	var d := migrate(src)
	reset()
	scars = maxi(0, int(d.get("scars", scars)))
	shares_seen = clampi(int(d.get("shares_seen", 0)), 0, scars)
	shares_pending = maxi(0, int(d.get("shares_pending", 0)))
	lives_played = int(d.get("lives_played", lives_played))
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
	last_difficulty = StringName(str(d.get("last_difficulty", "")))
	machines_known = _strings_to_names(d.get("machines_known", []))
	var t: Variant = d.get("totals", {})
	if t is Dictionary:
		for key: Variant in t:
			totals[str(key)] = int(t[key])
	best_life_s = float(d.get("best_life_s", 0.0))
	last_life_top_family = StringName(str(d.get("last_life_top_family", "")))
	carried_helper = StringName(str(d.get("carried_helper", "")))
	wins = maxi(0, int(d.get("wins", 0)))
	var stamps: Variant = d.get("boss_stamps", {})
	boss_stamps = _json_ints((stamps as Dictionary).duplicate(true)) if stamps is Dictionary else {}
	_load_main_bosses(d)
	_load_bestiary(d)
	floors_announced = bool(d.get("floors_announced", not boss_stamps.is_empty()))
	tutorial_asked = bool(d.get("tutorial_asked", false))
	tutorial_seen = bool(d.get("tutorial_seen", false))
	tutorial_replay = bool(d.get("tutorial_replay", false))
	full_stops = maxi(0, int(d.get("full_stops", 0)))
	intro_seen = bool(d.get("intro_seen", false))


func _load_main_bosses(d: Dictionary) -> void:
	var beaten: Variant = d.get("main_bosses_beaten")
	if beaten is Dictionary:
		main_bosses_beaten = _json_ints((beaten as Dictionary).duplicate())
		return
	var n := 0
	for who: String in boss_stamps:
		n += PhaseSystem.Depth.beaten(StringName(who), PhaseSystem.Depth.base())
	if n > 0:
		main_bosses_beaten[PhaseSystem.BossPool.ids(PhaseSystem.BossPool.POOL_MAIN)[0]] = n


## „Nowe” moze byc tylko to, co juz spotkane.
func _load_bestiary(d: Dictionary) -> void:
	var met: Variant = d.get("bestiary", {})
	if met is Dictionary:
		for key: Variant in met:
			bestiary[str(key)] = maxi(0, int(met[key]))
	var fresh: Variant = d.get("bestiary_new", [])
	if fresh is Array:
		for key: Variant in fresh:
			if bestiary.has(str(key)) and not bestiary_new.has(str(key)):
				bestiary_new.append(str(key))


## Migracja slownika Meta do SCHEMA_VERSION (brak pola schema = 1).
## 12 -> 13 (27.12.2026): _to_character_stamps.
## 11 -> 12 (27.12.2026): deep_unlocked false, boss_stamps {} – dawna wygrana to boss 3. pietra, nie 5.
## 10 -> 11 (26.12.2026): poziomy ukonczenia postaci najwyzej 1 (wczesniej nic nie przyznawalo 2, a zapis nie pamieta,
## czy byly umowy obcych firm); zepsute pole znika.
## 9 -> 10 (24.12.2026): scars += Σ perks_paid (takze perkow usunietych z gry), shares_seen 0, postacie z minietych
## progow kursu od razu odblokowane (juz odblokowane zostaja), pola perkow usuniete.
## 6 -> 9: tylko dawny wybor Kregu i poziomu (usuniety 25.12.2026) – nic do przeliczenia.
## 5 -> 6 (M11): characters_unlocked [condemned] (gdy brak), character_goals {}, last_character condemned.
## 4 -> 5 (M9): wins 0 (dawne best_years ignorowane od 22.12.2026).
## 3 -> 4 (M6): carried_helper "".
## 2 -> 3 (M5): last_life_top_family "".
## 1 -> 2 (M3): best_life_s 0,
## totals.trials_won 0.
static func migrate(src: Dictionary) -> Dictionary:
	var d := src.duplicate(true)
	var from := int(d.get("schema", 1))
	if from < 2:
		d["best_life_s"] = float(d.get("best_life_s", 0.0))
		var t: Dictionary = d.get("totals", {}) if d.get("totals", {}) is Dictionary else {}
		t["trials_won"] = int(t.get("trials_won", 0))
		d["totals"] = t
		d["schema"] = 2
	if int(d.get("schema", 1)) < 3:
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
		d["schema"] = 6
	if int(d.get("schema", 1)) < 10:
		_to_share_track(d)
		d["schema"] = 10
	if int(d.get("schema", 1)) < 11:
		_to_done_levels(d)
		d["schema"] = 11
	if int(d.get("schema", 1)) < 12:
		d["deep_unlocked"] = false
		d["boss_stamps"] = {}
		d["schema"] = 12
	if int(d.get("schema", 1)) < 13:
		_to_character_stamps(d)
		d["schema"] = 13
	return d


## 12 -> 13: wspolna glebia przechodzi na kazda postac z wygrana (pieczatka bossa pietra base); dokladne pieczatki
## przejmuje tylko jedyna taka postac – przy kilku nie wiadomo, czyje byly. Poziom ukonczenia 2 = znak „bez umow”.
static func _to_character_stamps(d: Dictionary) -> void:
	var goals: Dictionary = d["character_goals"] if d.get("character_goals") is Dictionary else {}
	var done: Variant = goals.get("done_by_character")
	goals.erase("done_by_character")
	var old: Dictionary = d["boss_stamps"] if d.get("boss_stamps") is Dictionary else {}
	var winners: Array = (done as Dictionary).keys().filter(func(id: Variant) -> bool:
		return int(done[id]) >= 1) if done is Dictionary else []
	var stamps := {}
	if bool(d.get("deep_unlocked", false)):
		var first := str(PhaseSystem.Depth.base())
		for id: Variant in winners:
			stamps[str(id)] = {first: 1}.merged(old, true) if winners.size() == 1 else {first: 1}
	d["boss_stamps"] = stamps
	d.erase("deep_unlocked")
	var marks := {}
	for id: Variant in winners:
		if int(done[id]) >= 2:
			marks[str(id)] = [CharacterSystem.MARK_CLEAN]
	if not marks.is_empty():
		goals[CharacterSystem.KEY_MARKS_BY] = marks
	d["character_goals"] = goals


## 10 -> 11: poziom ukonczenia ze starego zapisu to najwyzej wygrany bieg.
static func _to_done_levels(d: Dictionary) -> void:
	if not d.get("character_goals") is Dictionary:
		return
	var goals: Dictionary = d["character_goals"]
	var done: Variant = goals.get("done_by_character")
	if not done is Dictionary:
		goals.erase("done_by_character")
		return
	for id: Variant in done:
		done[id] = clampi(int(done[id]), 0, 1)


## 9 -> 10: wydane Udzialy wracaja do kursu lacznego, postacie z minietych progow sa odblokowane.
static func _to_share_track(d: Dictionary) -> void:
	var total := maxi(0, int(d.get("scars", 0)))
	var paid: Variant = d.get("perks_paid", {})
	if paid is Dictionary:
		for id: Variant in paid:
			total += maxi(0, int((paid as Dictionary)[id]))
	d["scars"] = total
	d["shares_seen"] = 0
	for field: String in ["perks_owned", "perks_paid", "perk_choices"]:
		d.erase(field)
	var chars: Array = d["characters_unlocked"] if d.get("characters_unlocked") is Array else []
	for u: Dictionary in ShareTrackSystem.unlocks_between(0, total):
		if str(u["kind"]) == ShareTrackSystem.KIND_PERSON and not chars.has(str(u["id"])):
			chars.append(str(u["id"]))
	d["characters_unlocked"] = chars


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
