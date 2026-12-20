# Bazowy bot symulacji (D50: runner i bot_base – Mechanik; boty strategii scripts/sim/bots/bot_*.gd – Analityk).
# Bot widzi gre tylko przez GameAPI.available_actions(), snapshot() i dziennik zdarzen; decyduje przez GameAPI.decide().
# Wlasny RandomNumberGenerator z seedem z argumentow – NIE rusza strumieni Rng gry.
# Sam BotBase nic nie robi (profil "idle").
class_name BotBase
extends RefCounted

var bot_name: StringName = &"idle"
## M11: pact_policy() – NO PACT / pierwszy wyryty.
const PACT_NONE := "none"
const PACT_FIRST := "first"
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## true = legal() zwraca tez akcje kind "debug" (runner: --allow-debug). Domyslnie bot ich nie widzi (Q-019b),
## wiec zycie konczy piasek, a nie bot.
var allow_debug: bool = false
## true = legal() zwraca tez akcje kind "screen" (open_build / close_screen). Domyslnie bot ich nie widzi
## (M2 §7: w headless build_machine jest dostepne bez ekranu Budowy).
var allow_screens: bool = false
## M12: true = legal() zwraca tez akcje kind "menu" (open_menu, resume, main_menu, quit, continue_run, select_circle,
## skip/reset_tutorial). Domyslnie bot ich nie widzi – symulacja nie wchodzi do menu (test zapisu wola je wprost).
var allow_menu: bool = false
## D249: true = legal() zwraca tez sacrifice Glowy (preview.head, Rzeznia). Domyslnie bot NIGDY nie oddaje Glowy
## (zamyka reszte czesci albo – jako ostatnia – konczy zycie body_gone); strategia, ktora tego chce, ustawia true.
var allow_head: bool = false
## Automat 3×3: true = legal() zwraca tez akcje kind "reels" (pull_lever). Domyslnie bot jej nie widzi – automat nie
## zmienia gry, a losowanie bota po liscie akcji zmienialoby przebiegi regresji.
var allow_reels: bool = false
## M3: kolejnosc zakupu perkow w on_life_settled (id perkow). Pusta = pole `perk_priority` z `params` profilu
## (boty strategii: sim/boty/<profil>.json), a gdy i tego brak – bot nic nie kupuje.
var perk_priority: Array = []
## true = available_actions() i Run.snapshot() liczone raz na stan (klucz: tick, zycie, is_alive, EventBus.emitted)
## – te same wyniki co bez pamieci (test JSONL), ok. 10x szybsze kroki bota (runner, tests/sim). Ustaw false, gdy
## kod zmienia Run/Meta wprost (bez zdarzenia) miedzy krokami bota w tym samym ticku.
var cache_reads: bool = true
var _cache_key: Array = []
var _cache_actions: Array[Dictionary] = []
var _cache_state: Dictionary = {}
## M4: polityka Lady/Zaplecza/krysztalow (economy_step) – `params.economy` profilu bota strategii (Analityk),
## a gdy go brak – DEFAULT_ECONOMY[bot_name]. Pusta = bot nie uzywa Lady (bot random wybiera akcje sam).
## Klucze: discount_below_sand_s + discount_blood_mult (Upust, gdy piasek < prog i Krew >= cena × mult – M4 §7 p. 12),
## ransom (Okup jak najwczesniej), scrapyard (BUILD gdy stac), frenzy_min_blood (Szal na pracujaca Maszyne, gdy
## Krew >= prog), grace_min_souls (Laska, gdy jest Proba i Dusze >= prog), crystals: [id] (kupuj z oferty, gdy stac;
## z crystals_for_slots: true tylko gdy zapas < wolne sloty krysztalu na posadzce – Q-090b),
## insert: [id] (kolejnosc wkladania do wolnych slotow), keys: [cel] (kolejnosc uzycia Klucza).
## M5: oba domyslne profile stawiaja Zlomowisko (tier II/III kosztuja Zlom – D14).
const DEFAULT_ECONOMY := {
	"bloody": {
		"scrapyard": true, "discount_below_sand_s": 60, "discount_blood_mult": 2, "frenzy_min_blood": 150,
		"crystals": ["quartz"], "crystals_for_slots": true, "insert": ["quartz", "garnet", "onyx", "opal"],
		"keys": ["workshop", "slot"],
	},
	"soulful": {
		"scrapyard": true, "ransom": true, "grace_min_souls": 120, "crystals": ["garnet"], "crystals_for_slots": true,
		"insert": ["garnet", "quartz", "opal", "onyx"], "keys": ["workshop", "slot"],
	},
}


## M5: polityka Stolu kreslarskiego (schematic_step) – `params.schematics` profilu bota strategii (Analityk), a gdy go
## brak – DEFAULT_SCHEMATICS[bot_name], a gdy i tego brak – kup schematy Maszyn z `params.build_list`.
## Klucze: buy: [id] (kolejnosc zakupu schematow, gdy enabled – krysztaly wybiera gra: crystals_auto),
## build: [id] (po jednej sztuce kazdej, gdy schemat kupiony i stac), offer: [rodzina] (kolejnosc wyboru karty
## z oferty demona; brak/pusta = odmowa), make_room: true (gdy budowa z `build` nie ma miejsca – rozbierz najnizszy
## tier stojacy bezczynnie, najpierw darmowa startowa), build_reserve_sand_s (piasek zostawiany po budowie),
## crystals: [id] (gdy schemat z `buy` czeka tylko na krysztal – kup z Lady w tej kolejnosci; mierzone
## crystal_to_schematic – M5 §7 p. 11), buy_reserve_sand_s (schemat tylko, gdy po zaplacie zostaje tyle piasku;
## liczone od biezacego piasku przed kazdym zakupem) – najwyzej jeden schemat tier II+ na krok (Q-114 b).
const DEFAULT_SCHEMATICS := {
	"bloody": {
		"buy": ["sand_cage", "iron_maiden", "acid_vat", "great_wheel"],
		"build": ["iron_maiden", "great_wheel", "acid_vat"], "offer": ["verdict", "trial", "penance"],
		"make_room": true, "build_reserve_sand_s": 30, "buy_reserve_sand_s": 30, "crystals": ["quartz", "garnet"],
	},
	"soulful": {
		"buy": ["glass_walk", "needle_chair", "cage_of_shame", "breath_chamber"],
		"build": ["needle_chair", "breath_chamber", "cage_of_shame"], "offer": ["penance", "trial", "verdict"],
		"make_room": true, "build_reserve_sand_s": 30, "buy_reserve_sand_s": 30, "crystals": ["garnet", "quartz"],
	},
}


## M6: polityka Ocalonych i pomocnikow (helper_step) – `params.helpers` profilu bota strategii (Analityk), a gdy go
## brak – DEFAULT_HELPERS[bot_name]. Pusta = bot nie decyduje (Ocaleni ida sami: Chor → Alembik → Prog po 15 s).
## Klucze: survivor: [opcja] – kolejnosc dla Ocalonego na karcie/Progu: "choir", "alembic", "recruit:<klasa>"
## (rekrutacja tylko, gdy wolnych Maszyn tej klasy >= recruit_min_machines, domyslnie 1); hire: [klasa] – najem
## na Ladzie, gdy waluta >= cena × hire_mult (domyslnie 2) i jest wolna Maszyna tej klasy; seats_mult / cauldrons_mult
## – kup miejsce Choru / kociol, gdy Dusze >= cena × mult; zawsze: odbior Alembiku, przypisanie wolnych pomocnikow
## (pierwsza dozwolona Maszyna), Pact of the Flock bez wyboru klasy (gra wybiera wg Maszyny startowej).
const DEFAULT_HELPERS := {
	"bloody": {
		"survivor": ["recruit:executioner", "choir", "alembic"], "hire": ["executioner"], "hire_mult": 2,
	},
	"soulful": {
		"survivor": ["choir", "alembic", "recruit:confessor"], "recruit_min_machines": 1, "seats_mult": 2,
		"cauldrons_mult": 3,
	},
}


## M7: polityka Trofeow, Hakow i Zsypu (trophy_step) – `params.trophies` profilu bota strategii (Analityk), a gdy go
## brak – DEFAULT_TROPHIES[bot_name]. Pusta = bot nic nie robi (Trofea spalaja sie same przy pelnej tacy).
## Klucze: hang (true = wieszaj, gdy jest wolny Hak, reszte pal; false = pal wszystko od razu), hook_mult (kup Hak,
## gdy Krew >= cena × mult; brak = nie kupuj), crowd_mult / sieve_mult (kup poziom Tlumu / Sita, gdy waluta >= cena ×
## mult), crowd_min_helpers (Tlum tylko z tyloma pomocnikami – kamien M7 §7 p. 7), rosary_class (klasa z Rozanca;
## domyslnie pierwsza dozwolona). Zawsze (przy niepustej polityce): rosary_pick, gdy czeka wybor.
const DEFAULT_TROPHIES := {
	"bloody": {"hang": true, "hook_mult": 2, "crowd_mult": 2, "crowd_min_helpers": 1, "rosary_class": "executioner"},
	"soulful": {"hang": false, "sieve_mult": 2, "rosary_class": "confessor"},
}


## M8: polityka Kopert (envelope_step) – `params.envelopes` profilu bota strategii (Analityk), a gdy go brak –
## DEFAULT_ENVELOPES[bot_name]. Pusta = bot nie kupuje Kopert i nie podpisuje Drobnego Druku (oferta wygasa), ale
## ZAWSZE domyka otwarta sesje (stol blokuje inne akcje): odslania wszystko, w Popielatej bierze najwyzsza rzadkosc
## (remis – pierwsza), przy pelnej Rece pali nowa karte, TAKE. Klucze: buy: [[id, mult], …] – kup Koperte, gdy
## waluta >= cena × mult (najwyzej jedna na krok; Czarna – piasek >= cena + black_reserve_s), free: id (darmowa
## z Talii), fine_print_max_seals (SIGN, gdy pieczeci <= prog; inaczej REFUSE), play_hand (true = zagraj karty z Reki
## od razu – kamien §7 p. 11 ROBOCZE), reroll: "after_bad" (przelosuj, gdy odslonieta zla karta) | "" (nigdy).
const DEFAULT_ENVELOPES := {
	"bloody": {"buy": [["red", 2.0], ["grey", 2.0]], "free": "red", "fine_print_max_seals": 1, "play_hand": true,
		"reroll": "after_bad"},
	"soulful": {"buy": [["ash", 1.5], ["grey", 3.0]], "free": "grey", "fine_print_max_seals": 1, "play_hand": true,
		"reroll": "after_bad"},
}


## M9: polityka Lat (years_step) – `params.years` profilu bota strategii (Analityk), a gdy go brak –
## DEFAULT_YEARS[bot_name]. ZAWSZE (takze przy pustej polityce) bot domyka nakladke Lat, bo pauzuje gre: wybor Kajdan
## (pick_shackle – karta z tagiem najwczesniej na liscie prefer_tags, remis – pierwsza; domyslnie DEFAULT_PREFER_TAGS),
## seal_pick (gdy wymagany albo seal_first: true), continue_scene, continue_end. Klucze: last_chance (true = przycisk
## przy alarmie, gdy stac), seal_from_stage (Pieczec, gdy najblizszy
## niezaliczony etap >= n, 1–4), break_tags: [tag] (Zerwanie noszonych Kajdan tych tagow, gdy stac),
## years_reserve (tyle lat zostaje po wydatku na Pieczec/Zerwanie/reroll).
## Q-179 (M9): break_ids: [shackle] (Zerwanie po id, przed break_tags), reroll_offer_max: n (reroll oferty demona
## na Stole za Lata – reroll_offer – najwyzej n razy na zycie, gdy oferta nie ma karty z pierwszej rodziny
## schematics.offer, a po rerollu zostaja lata na rezerwe; w schematic_step przed wyborem karty), key_year: true
## (use_key {target: year} – Klucz na +1 rok, gdy zaden cel z economy.keys nie jest dostepny).
## greedy (chciwy – kamien M9 §7 p. 10): wydaje lata na Pieczecie i reroll ofert, nic nie odklada (ROBOCZE).
const DEFAULT_YEARS := {
	"bloody": {"last_chance": true, "seal_from_stage": 3, "years_reserve": 12},
	"soulful": {"last_chance": true, "seal_from_stage": 3, "years_reserve": 12},
	"greedy": {"last_chance": true, "seal_from_stage": 1, "years_reserve": 0,
		"reroll_offer_max": 3, "key_year": true},
}
## Kolejnosc tagow przy wyborze Kajdan, gdy polityka nie podaje prefer_tags (ROBOCZE – ogolne bola najmniej).
const DEFAULT_PREFER_TAGS := ["economy", "time", "automation", "spare", "gamble", "kill"]


## M10: polityka drzewka Maszyny (upgrade_step) – `params.upgrades` profilu bota strategii (Analityk), a gdy go brak –
## DEFAULT_UPGRADES[bot_name]. Pusta = bot nie kupuje zebatek. Kupuje bez ekranu (buy_upgrade przez decide), najwyzej
## max_per_step wezlow na krok (domyslnie 1). Budzet kroku (D255 – ceny w walutach) = {sand_s: (piasek − reserve_s) ×
## spend_pct, blood: (Krew − reserve_blood) × spend_pct, souls: (Dusze − reserve_souls) × spend_pct}; wezel miesci sie,
## gdy kazdy skladnik ceny (action.cost) <= budzet tej waluty (rezerwa Krwi/Dusz na Maszyny – reserve_blood /
## reserve_souls, domyslnie 0; dawny budzet „piasek nad 120 s” dotyczy juz tylko doplaty NOTABLE/KEYSTONE);
## wybor: najpierw `nodes` (lista id po kolei – pierwszy dostepny w budzecie), potem `branches` (kolejnosc galezi;
## w galezi najtanszy dostepny, remis – mniejsze id); brak `branches` = wszystkie galezie. Klucze: reserve_s,
## spend_pct (0–1), branches [drive|spring|hook|floor], nodes [id], max_per_step, reserve_blood, reserve_souls.
## Liczby ROBOCZE (kamien M10 §7 p. 6: krwawy SPRING/DRIVE, duszny HOOK/FLOOR, automation DRIVE).
## Bramki (Q-199, P-070 A, D83 – opcjonalne; bez nich zachowanie jak wyzej):
## rings_gate: {chute_full_n, crowd_level} – wezly statu rings_start (tor RINGS) dopiero, gdy w tym zyciu bylo
##   >= chute_full_n zdarzen wave_lost (D204 – dawniej chute_full; klucz polityki bez zmian) ALBO
##   snapshot().chute.crowd_level >= crowd_level (brak klucza = ten warunek
##   nie otwiera); wezly z `nodes` zwolnione z bramki.
## path_whole: true – wezly z `nodes` dopiero, gdy budzet kroku >= suma cen niezainstalowanych wezlow listy; wtedy
##   sciezka "otwarta" do konca zycia (bez ponownej bramki) i w tym kroku kupowana naraz (limit kroku >= dlugosc
##   listy). Do otwarcia wezly listy nie sa kupowane takze z `branches`.
## Stat toru RINGS (rings_gate, Q-199).
const STAT_RINGS := &"rings_start"
const DEFAULT_UPGRADES := {
	"bloody": {"branches": ["spring", "drive"], "reserve_s": 120, "spend_pct": 0.5},
	"soulful": {"branches": ["hook", "floor"], "reserve_s": 120, "spend_pct": 0.5},
	"automation": {"branches": ["drive"], "reserve_s": 120, "spend_pct": 0.5},
}


## M5: Maszyny rozebrane w tym zyciu, zeby zrobic miejsce (nie odbudowywane z `build`); klucz zycia = seed.
var _room_made: Dictionary = {}
var _room_life: int = -1
## Q-199: licznik chute_full w biezacym zyciu (klucz [seed, life]) i otwarta sciezka path_whole (klucz zycia).
var _chute_full_n: int = 0
var _chute_full_key: Array = []
var _path_open_key: Array = []


func _init(bot_seed: int = 0) -> void:
	rng.seed = bot_seed
	_listen_chute_full()


## Bot widzi zdarzenia (jak dziennik) – pelne pierscienie liczone per zycie dla rings_gate (Q-199). D204: rynny i
## chute_full nie ma – liczy sie wave_lost (nadwyzka fali przepadla).
func _listen_chute_full() -> void:
	if not EventBus.wave_lost.is_connected(_on_chute_full):
		EventBus.wave_lost.connect(_on_chute_full)


func _on_chute_full(_payload: Dictionary) -> void:
	var key := [Run.run_seed, Run.life_index]
	if key != _chute_full_key:
		_chute_full_key = key
		_chute_full_n = 0
	_chute_full_n += 1


## Liczba wave_lost (dawniej chute_full) w biezacym zyciu (0, gdy ostatnie bylo w innym zyciu).
func chute_full_count() -> int:
	return _chute_full_n if _chute_full_key == [Run.run_seed, Run.life_index] else 0


## Jeden krok decyzji (runner wola go co sekunde gry). Nadpisz w podklasie.
func step() -> void:
	pass


## Legalne akcje (enabled) z GameAPI; bez kind "debug" (chyba ze allow_debug) i "screen" (chyba ze allow_screens).
func legal() -> Array[Dictionary]:
	return all_actions().filter(func(a: Dictionary) -> bool:
		return bool(a["enabled"]) and (allow_debug or a["kind"] != GameAPI.KIND_DEBUG) \
			and (allow_screens or a["kind"] != GameAPI.KIND_SCREEN) and (allow_menu or a["kind"] != GameAPI.KIND_MENU) \
			and (allow_reels or a["kind"] != ReelSystem.KIND) \
			and (allow_head or a["id"] != &"sacrifice" or not bool((a.get("preview", {}) as Dictionary).get("head", false))))


## Legalne akcje o danym id (np. &"place_victim"); kazda ma "preview" z lupem/szansa (API.md §2).
func legal_of(id: StringName) -> Array[Dictionary]:
	return legal().filter(func(a: Dictionary) -> bool: return a["id"] == id)


## Stan zycia w typach JSON (Run.snapshot(): Maszyny, pierscienie, Passa, waluty…) – bez listy akcji.
func state() -> Dictionary:
	if not cache_reads:
		return Run.snapshot()
	_check_cache()
	if _cache_state.is_empty():
		_cache_state = Run.snapshot()
	return _cache_state


## GameAPI.available_actions() (z pamiecia podreczna przy cache_reads). Wynik tylko do odczytu.
func all_actions() -> Array[Dictionary]:
	if not cache_reads:
		return GameAPI.available_actions()
	_check_cache()
	if _cache_actions.is_empty():
		_cache_actions = GameAPI.available_actions()
	return _cache_actions


func _check_cache() -> void:
	var key := [Run.tick_count, Run.life_index, Run.is_alive, EventBus.emitted]
	if key != _cache_key:
		_cache_key = key
		_cache_actions = []
		_cache_state = {}


## D250: zamyka okno samouczka (tutorial_next, dopoki jest na liscie – kolejne kroki i okna). Runner wola po kazdym
## advance i w between_step; boty strategii nie musza o tym pamietac. Zwraca liczbe klikniec.
func tutorial_step() -> int:
	var n := 0
	var guard := 0
	while guard < DB.tutorial.size() * DB.tutorial.size() + 1:
		guard += 1
		var nx := legal_of(&"tutorial_next")
		if nx.is_empty():
			break
		decide(nx[0])
		n += 1
	return n


## M3: runner wola po life_settled, przed begin_life. Domyslnie: kupuje perki wg perk_priority_list().
## Zwraca id kupionych perkow (runner dopisuje je do summary zycia jako perks_bought).
func on_life_settled(_summary: Dictionary) -> Array:
	return buy_perks(perk_priority_list())


## M11: krok miedzy zyciami (runner wola po life_settled i przed begin_life): plansze odblokowania postaci
## (continue_unlock – bot ich nie oglada) i wybor Paktu na Kregu V+ (pact_choose wg pact_policy()).
func between_step() -> void:
	tutorial_step()
	var guard := 0
	while not legal_of(&"continue_unlock").is_empty() and guard < DB.all(&"characters").size():
		decide(legal_of(&"continue_unlock")[0])
		guard += 1
	var picks := legal_of(&"pact_choose")
	if picks.is_empty():
		return
	var pol := pact_policy()
	var want := ""
	if pol == PACT_FIRST:
		want = String(picks[0]["params"]["pact"])
	elif pol != PACT_NONE:
		want = pol
	for a in picks:
		if String(a["params"]["pact"]) == want:
			decide(a)
			return
	for a2 in picks:
		if String(a2["params"]["pact"]) == "":
			decide(a2)
			return


## M11: polityka Paktu na Kregu V+ – `params.pact` profilu: "none" (NO PACT, domyslnie – jak przed M11),
## "first" (pierwszy wyryty w kolejnosci kart) albo id Paktu (niewyryty – NO PACT).
func pact_policy() -> String:
	var p: Variant = get(&"params")
	if p is Dictionary and (p as Dictionary).get("pact", null) is String:
		return str((p as Dictionary)["pact"])
	return PACT_NONE


## M4: jeden krok ekonomii (runner wola po step()): Lada, Zaplecze, krysztaly, Klucze – tylko przez akcje.
func economy_step() -> void:
	var eco := economy()
	if eco.is_empty():
		return
	var st := state()
	if eco.has("discount_below_sand_s") and float(st.get("sand_s", 0.0)) < float(eco["discount_below_sand_s"]):
		var a := _counter_action("discount")
		if not a.is_empty() and float(st.get("blood", 0)) >= float(a["cost"].get("blood", 0)) \
				* float(eco.get("discount_blood_mult", 1.0)):
			decide(a)
	if bool(eco.get("ransom", false)):
		_try(_counter_action("ransom"))
	if bool(eco.get("scrapyard", false)):
		for a in legal_of(&"build_room"):
			decide(a)
	for c: Variant in eco.get("crystals", []):
		if bool(eco.get("crystals_for_slots", false)) and _crystal_stock(state()) >= _free_crystal_slots(state()):
			break
		_try(_counter_action(String(c)))
	if eco.has("grace_min_souls") and float(state().get("souls", 0)) >= float(eco["grace_min_souls"]) \
			and _has_family(st, "trial") and not _chip_active(st, "grace"):
		_try(_counter_action("grace"))
	if eco.has("frenzy_min_blood") and float(state().get("blood", 0)) >= float(eco["frenzy_min_blood"]):
		for m: Variant in st.get("machines", []):
			if m is Dictionary and str(m.get("state", "")) == "active" and float(m.get("speed", 1.0)) <= 1.0:
				_try(_counter_action("frenzy", int(m["id"])))
				break
	var inserts := legal_of(&"insert_crystal")
	for c: Variant in eco.get("insert", []):
		for a in inserts:
			if String(a["params"]["crystal"]) == String(c):
				decide(a)
				inserts = legal_of(&"insert_crystal")
				break
	for t: Variant in eco.get("keys", []):
		for a in legal_of(&"use_key"):
			if String(a["params"]["target"]) == String(t):
				decide(a)
				break
	counter_extra_step(eco)


## Q-294 (feedback 14.11): nowe pozycje Lady i zajmowanie miejsc – wszystkie klucze `economy` domyslnie WYLACZONE
## (brak klucza = zachowanie sprzed Q-294, regresje bez zmian). Tylko akcje buy_counter / build_machine z listy.
## floor_slot: true|n – +1 SLOT, gdy Krew >= cena × floor_slot_mult (domyslnie 2); n = najwyzej tyle zakupow
##   w zyciu (snapshot backroom.bought_slots), true = do limitu posadzki (why floor_full).
## bloodletting: true|n – Upust Krwi, gdy Krew >= cena × bloodletting_mult (domyslnie 2); n = najwyzej tyle
##   poziomow (snapshot counter.items[].uses), true = do limitu pozycji.
## press_when_blood_over: n – Prasa Krwi (Krew -> Dusze), gdy Krew >= n (i >= cena); jedna na krok.
## temper: true|n – Hartowanie: Maszyna o najnizszym poziomie (remis: wyzszy tier, mniejsze id), gdy Krew >= cena ×
##   temper_mult (domyslnie 2); n = najwyzszy poziom (machines[].temper), true = do konca listy cen; jedno na krok.
## fill_slots: [machine] – gdy jest wolne miejsce, zbuduj pierwsza dostepna Maszyne z listy (kolejnosc), gdy
##   piasek >= koszt + fill_reserve_sand_s (domyslnie 0); jedna budowa na krok (tak bot zajmuje miejsca z +1 SLOT).
const UNLIMITED := 1 << 30
const COUNTER_EXTRA_MULT := 2.0


func counter_extra_step(eco: Dictionary) -> void:
	if eco.has("floor_slot") and Run.is_alive:
		var cap := _cap_of(eco["floor_slot"])
		var bought := int((state().get("backroom", {}) as Dictionary).get("bought_slots", 0))
		var fs := _counter_action("floor_slot")
		if bought < cap and _blood_covers(fs, float(eco.get("floor_slot_mult", COUNTER_EXTRA_MULT))):
			decide(fs)
	if eco.has("bloodletting") and Run.is_alive:
		var bl := _counter_action("bloodletting")
		if _counter_uses("bloodletting") < _cap_of(eco["bloodletting"]) \
				and _blood_covers(bl, float(eco.get("bloodletting_mult", COUNTER_EXTRA_MULT))):
			decide(bl)
	if eco.has("press_when_blood_over") and Run.is_alive:
		var pr := _counter_action("press")
		if _blood_covers(pr, 1.0) and float(state().get("blood", 0)) >= float(eco["press_when_blood_over"]):
			decide(pr)
	if eco.has("temper") and Run.is_alive:
		_temper_one(_cap_of(eco["temper"]), float(eco.get("temper_mult", COUNTER_EXTRA_MULT)))
	if eco.get("fill_slots", null) is Array and Run.is_alive:
		_fill_slots(eco["fill_slots"], float(eco.get("fill_reserve_sand_s", 0.0)))
	# D256 (15.11.2026): czas za waluty – domyslnie WYLACZONE (brak klucza).
	for pair: Array in [["hour_vial", "blood"], ["soul_wick", "souls"], ["credit_hour", ""]]:
		_time_item(eco, String(pair[0]), String(pair[1]))


## D256: klucze economy `hour_vial` / `soul_wick` / `credit_hour`: true|n – kup pozycje Lady (Fiolka Godziny za Krew,
## Knot Duszy za Dusze, Godzina na Kredyt za 0), gdy legalna, zakupow w zyciu < n, piasek < <item>_below_sand_s
## (domyslnie bez progu) i waluta >= cena × <item>_mult (domyslnie 2; Kredyt – bez waluty). Jedna sztuka na krok.
func _time_item(eco: Dictionary, item: String, currency: String) -> void:
	if not eco.has(item) or not Run.is_alive:
		return
	var a := _counter_action(item)
	if a.is_empty() or _counter_uses(item) >= _cap_of(eco[item]):
		return
	var below := "%s_below_sand_s" % item
	if eco.has(below) and float(state().get("sand_s", 0.0)) >= float(eco[below]):
		return
	if currency != "" and float(state().get(currency, 0)) \
			< float((a["cost"] as Dictionary).get(currency, 0)) * float(eco.get("%s_mult" % item, COUNTER_EXTRA_MULT)):
		return
	decide(a)


## true -> UNLIMITED, false/brak -> 0, liczba -> int.
static func _cap_of(v: Variant) -> int:
	if v is bool:
		return UNLIMITED if v else 0
	if v is int or v is float:
		return int(v)
	return 0


## Akcja istnieje (legalna) i Krew >= koszt Krwi × mult.
func _blood_covers(a: Dictionary, mult: float) -> bool:
	return not a.is_empty() and float(state().get("blood", 0)) \
		>= float((a["cost"] as Dictionary).get("blood", 0)) * mult


## Liczba zakupow pozycji Lady w tym zyciu (snapshot counter.items[].uses).
func _counter_uses(item: String) -> int:
	for row: Variant in (state().get("counter", {}) as Dictionary).get("items", []):
		if row is Dictionary and str((row as Dictionary).get("id", "")) == item:
			return int((row as Dictionary).get("uses", 0))
	return 0


func _temper_one(max_level: int, mult: float) -> void:
	var by_id := {}
	for m: Variant in state().get("machines", []):
		if m is Dictionary:
			by_id[int((m as Dictionary)["id"])] = m
	var best: Dictionary = {}
	var best_m: Dictionary = {}
	for a in legal_of(&"buy_counter"):
		if String(a["params"].get("item", "")) != "temper":
			continue
		var m: Dictionary = by_id.get(int(a["params"].get("machine", -1)), {})
		if m.is_empty() or int(m.get("temper", 0)) >= max_level or not _blood_covers(a, mult):
			continue
		if best.is_empty() or int(m.get("temper", 0)) < int(best_m.get("temper", 0)) \
				or (int(m.get("temper", 0)) == int(best_m.get("temper", 0))
					and (int(m.get("tier", 1)) > int(best_m.get("tier", 1))
						or (int(m.get("tier", 1)) == int(best_m.get("tier", 1)) and int(m["id"]) < int(best_m["id"])))):
			best = a
			best_m = m
	_try(best)


func _fill_slots(ids: Array, reserve_s: float) -> void:
	var builds := legal_of(&"build_machine")
	for id: Variant in ids:
		for a in builds:
			if String(a["params"].get("machine", "")) != String(id):
				continue
			if float(state().get("sand_s", 0.0)) >= float(a["cost"].get("sand_s", 0.0)) + reserve_s:
				decide(a)
				return


## Q-295 (b): rezerwa na Danine – klucz economy `tribute_reserve_s: n` (domyslnie brak = wylaczone). Gdy Danina
## wlaczona i do zadania zostalo <= n s (snapshot run.tribute.next_in_s) albo trwa zapowiedz/zadanie (announced,
## demanded), bot nie wydaje Krwi ani Dusz ponizej kwoty Daniny × tribute_reserve_mult (domyslnie 1): akcja z kosztem
## Krwi/Dusz jest odrzucona (reason bot_reserve), gdy po zaplacie ani Krew nie pokrywa kwoty Krwi, ani Dusze kwoty
## Dusz. Kwota: run.tribute.blood/souls w trakcie zadania, inaczej run.tribute.quote (biezaca wycena). pay_tribute
## nigdy nie jest blokowane.
const WHY_BOT_RESERVE := "bot_reserve"


func tribute_reserve_blocks(a: Dictionary) -> bool:
	if not Run.is_alive or a.get("id", &"") == &"pay_tribute":
		return false
	var cost: Dictionary = a.get("cost", {})
	var cb := float(cost.get("blood", 0))
	var cs := float(cost.get("souls", 0))
	if cb <= 0.0 and cs <= 0.0:
		return false
	var eco := economy()
	if not eco.has("tribute_reserve_s"):
		return false
	var st := state()
	var tr: Dictionary = st.get("tribute", {})
	if not bool(tr.get("enabled", false)):
		return false
	var demanded := bool(tr.get("demanded", false))
	if not demanded and not bool(tr.get("announced", false)) \
			and float(tr.get("next_in_s", 0.0)) > float(eco["tribute_reserve_s"]):
		return false
	var q: Dictionary = tr if demanded else tr.get("quote", {})
	var mult := float(eco.get("tribute_reserve_mult", 1.0))
	var after_b := float(st.get("blood", 0)) - cb
	var after_s := float(st.get("souls", 0)) - cs
	return after_b < float(q.get("blood", 0)) * mult and after_s < float(q.get("souls", 0)) * mult


## M5: jeden krok Stolu kreslarskiego (runner wola po economy_step): oferta demona, zakup schematow, budowa
## tier II/III (z ewentualna rozbiorka). Tylko przez akcje (wym. 4).
func schematic_step() -> void:
	var pol := schematic_policy()
	if pol.is_empty():
		return
	_reroll_offer(pol.get("offer", []))
	var picks := legal_of(&"pick_offer")
	if not picks.is_empty():
		var chosen: Dictionary = {}
		for fam: Variant in pol.get("offer", []):
			for a in picks:
				if String(a["preview"].get("family", "")) == String(fam):
					chosen = a
					break
			if not chosen.is_empty():
				break
		if chosen.is_empty():
			_try(_first(legal_of(&"decline_offer")))
		else:
			decide(chosen)
	var reserve := float(pol.get("buy_reserve_sand_s", 0.0))
	var bought_high := false
	for id: Variant in pol.get("buy", []):
		# Q-164 (jak Q-140): akcja schematu od nowa przed kazda decyzja – po zakupie (takze przez krysztal)
		# enabled/why_disabled pozostalych schematow moga sie zmienic (waluty, krysztal).
		var a := _first(all_actions().filter(func(x: Dictionary) -> bool:
			return x["id"] == &"buy_schematic" and String(x["params"]["schematic"]) == String(id)))
		if a.is_empty():
			continue
		var high := int(a.get("preview", {}).get("tier", 1)) > 1
		# Q-114 b: rezerwa piasku liczona od biezacego piasku; najwyzej jeden tier II+ na krok.
		if (high and bought_high) or float(state().get("sand_s", 0.0)) < float(a["cost"].get("sand_s", 0.0)) + reserve:
			pass
		elif bool(a["enabled"]):
			if bool(decide(a).get("ok", false)) and high:
				bought_high = true
		elif a["why_disabled"] == SchematicSystem.WHY_NO_CRYSTAL:
			# Krysztal kupiony i od razu wydany na schemat (inaczej economy_step wlozy go do slotu).
			for c: Variant in pol.get("crystals", []):
				if not _counter_action(String(c)).is_empty():
					decide(_counter_action(String(c)))
					break
			var b := _first(legal_of(&"buy_schematic").filter(func(x: Dictionary) -> bool:
				return String(x["params"]["schematic"]) == String(id)))
			if not b.is_empty() and bool(decide(b).get("ok", false)) and high:
				bought_high = true
	_build_from(pol)


func schematic_policy() -> Dictionary:
	var p: Variant = get(&"params")
	if p is Dictionary and (p as Dictionary).get("schematics", null) is Dictionary:
		return (p as Dictionary)["schematics"]
	if DEFAULT_SCHEMATICS.has(String(bot_name)):
		return DEFAULT_SCHEMATICS[String(bot_name)]
	if p is Dictionary and (p as Dictionary).get("build_list", null) is Array:
		return {"buy": (p as Dictionary)["build_list"]}
	return {}


func _build_from(pol: Dictionary) -> void:
	var st := state()
	if int(st.get("seed", -1)) != _room_life:
		_room_life = int(st.get("seed", -1))
		_room_made.clear()
	var have := _room_made.duplicate()
	for m: Variant in st.get("machines", []):
		have[String(m.get("def", ""))] = true
	for id: Variant in pol.get("build", []):
		if have.has(String(id)):
			continue
		var a := _first(all_actions().filter(func(x: Dictionary) -> bool:
			return x["id"] == &"build_machine" and String(x["params"]["machine"]) == String(id)))
		if a.is_empty():
			continue
		var reserve := float(pol.get("build_reserve_sand_s", 0.0))
		if bool(a["enabled"]) and float(st.get("sand_s", 0.0)) >= float(a["cost"].get("sand_s", 0.0)) + reserve:
			decide(a)
			return
		if bool(pol.get("make_room", false)) and a["why_disabled"] in [&"no_slots", &"no_place"]:
			_make_room(st, int(a["preview"].get("tier", 1)))
			return


## Rozbiera najnizszy tier (< tier docelowej) stojacy bezczynnie; najpierw darmowa Maszyna startowa.
func _make_room(st: Dictionary, below_tier: int) -> void:
	var best: Dictionary = {}
	for m: Variant in st.get("machines", []):
		var md: Dictionary = m
		if int(md.get("tier", 1)) >= below_tier or not str(md.get("state", "")) in ["idle", "cooldown"]:
			continue
		if best.is_empty() or int(md["tier"]) < int(best["tier"]) or (int(md["tier"]) == int(best["tier"])
				and bool(md.get("free", false)) and not bool(best.get("free", false))):
			best = md
	if best.is_empty():
		return
	for a in legal_of(&"dismantle"):
		if int(a["params"]["machine"]) == int(best["id"]):
			_room_made[String(best.get("def", ""))] = true
			decide(a)
			return


## M6: jeden krok Ocalonych i pomocnikow (runner wola po schematic_step). Tylko przez akcje (wym. 4) i odczyty
## snapshotu (run.helpers, run.machines[].family/helper, waluty) – bot widzi to, co gracz (Q-129).
func helper_step() -> void:
	var pol := helper_policy()
	for a in legal_of(&"alembic_collect"):
		decide(a)
	# Q-140: lista akcji od nowa po kazdym przypisaniu (dwoch wolnych pomocnikow – jedna wolna Maszyna).
	var assigned := {}
	var progress := true
	while progress:
		progress = false
		for a2 in legal_of(&"helper_assign"):
			var hid := int(a2["params"]["helper"])
			if assigned.has(hid):
				continue
			var h := _helper_of(state(), hid)
			if not h.is_empty() and int(h.get("machine", -1)) < 0:
				assigned[hid] = true
				decide(a2)
				progress = true
				break
	if pol.is_empty():
		return
	var seen := {}
	for a3 in legal().filter(func(x: Dictionary) -> bool: return String(x["id"]).begins_with("survivor_")):
		var sid := int(a3["params"]["survivor"])
		if seen.has(sid):
			continue
		seen[sid] = true
		_decide_survivor(sid, pol)
	for cls: Variant in pol.get("hire", []):
		var st := state()
		var info := _helper_class(st, str(cls))
		if info.is_empty() or _free_machines_for(st, str(cls)) == 0:
			continue
		var a4 := _counter_action(str(info.get("hire_item", "")))
		if a4.is_empty():
			continue
		var cur := str((a4["cost"] as Dictionary).keys()[0]) if not (a4["cost"] as Dictionary).is_empty() else "blood"
		if float(st.get(cur, 0)) >= float((a4["cost"] as Dictionary).get(cur, 0)) * float(pol.get("hire_mult", 2)):
			decide(a4)
	for pair: Array in [["seats_mult", &"choir_buy_seat"], ["cauldrons_mult", &"alembic_buy_cauldron"]]:
		if not pol.has(pair[0]):
			continue
		var a5 := _first(legal_of(pair[1]))
		if not a5.is_empty() and float(state().get("souls", 0)) >= float((a5["cost"] as Dictionary).get("souls", 0)) \
				* float(pol[pair[0]]):
			decide(a5)


func _decide_survivor(sid: int, pol: Dictionary) -> void:
	for opt: Variant in pol.get("survivor", []):
		var o := String(opt)
		var id := &"survivor_" + StringName(o.get_slice(":", 0))
		var cls := o.get_slice(":", 1) if o.contains(":") else ""
		if cls != "" and _free_machines_for(state(), cls) < int(pol.get("recruit_min_machines", 1)):
			continue
		for a in legal_of(id):
			if int(a["params"]["survivor"]) == sid and (cls == "" or String(a["params"].get("class", "")) == cls):
				decide(a)
				return


## Pomocnik o id ze snapshotu (run.helpers.list[]); {} = brak.
static func _helper_of(st: Dictionary, id: int) -> Dictionary:
	for h: Variant in (st.get("helpers", {}) as Dictionary).get("list", []):
		if h is Dictionary and int((h as Dictionary).get("id", -1)) == id:
			return h
	return {}


## Opis klasy pomocnika ze snapshotu (run.helpers.classes[cls]: families, hire_item); {} = nieznana klasa.
static func _helper_class(st: Dictionary, cls: String) -> Dictionary:
	var c: Variant = ((st.get("helpers", {}) as Dictionary).get("classes", {}) as Dictionary).get(cls, {})
	return c if c is Dictionary else {}


## Liczba Maszyn bez pomocnika, ktorych rodzina pasuje do klasy (jak HelperSystem.free_machines_for).
static func _free_machines_for(st: Dictionary, cls: String) -> int:
	var fams: Array = _helper_class(st, cls).get("families", [])
	var n := 0
	for m: Variant in st.get("machines", []):
		if m is Dictionary and fams.has(str((m as Dictionary).get("family", ""))) \
				and int((m as Dictionary).get("helper", -1)) < 0:
			n += 1
	return n


## M7: jeden krok Trofeow, Hakow, Rozanca i Zsypu (runner wola po helper_step). Tylko akcje i snapshot (wym. 4).
func trophy_step() -> void:
	var pol := trophy_policy()
	if pol.is_empty():
		return
	var picks := legal_of(&"rosary_pick")
	if not picks.is_empty():
		var want := str(pol.get("rosary_class", ""))
		var chosen := _first(picks.filter(func(a: Dictionary) -> bool: return String(a["params"]["class"]) == want))
		decide(chosen if not chosen.is_empty() else picks[0])
	var hook := _first(legal_of(&"buy_hook"))
	if pol.has("hook_mult") and not hook.is_empty() and float(state().get("blood", 0)) \
			>= float((hook["cost"] as Dictionary).get("blood", 0)) * float(pol["hook_mult"]):
		decide(hook)
	var tray: Array = (state().get("trophies", {}) as Dictionary).get("tray", [])
	for t: Variant in tray:
		var tid := int((t as Dictionary).get("id", -1))
		var hang := _first(legal_of(&"trophy_hang").filter(func(a: Dictionary) -> bool:
			return int(a["params"]["trophy"]) == tid))
		if bool(pol.get("hang", false)) and not hang.is_empty():
			decide(hang)
			continue
		_try(_first(legal_of(&"trophy_burn").filter(func(a: Dictionary) -> bool:
			return int(a["params"]["trophy"]) == tid)))
	var helpers := int((state().get("helpers", {}) as Dictionary).get("count", 0))
	# Z08 (D220): Tlum i Sito tylko w Ladzie – buy_counter {item: crowd|sieve} (klucze polityki bez zmian).
	for pair: Array in [["crowd_mult", "crowd", "blood"], ["sieve_mult", "sieve", "souls"]]:
		if not pol.has(pair[0]):
			continue
		if pair[1] == "crowd" and helpers < int(pol.get("crowd_min_helpers", 0)):
			continue
		var a := _counter_action(pair[1])
		if not a.is_empty() and float(state().get(pair[2], 0)) \
				>= float((a["cost"] as Dictionary).get(pair[2], 0)) * float(pol[pair[0]]):
			decide(a)


## P-100 A: polityka Koryta (trough_step) – `params.trough` profilu bota (Analityk); brak klucza = TROUGH_DEFAULT.
## Klucze: pick: "auto" | "time" | "frenzy" | "trophy" ("auto" = time, gdy piasek < auto_time_below_s, inaczej
## frenzy), deepen: bool (trough_deepen, gdy Krew >= cena + deepen_blood_margin). Progi to parametry bota (nie balans
## gry) – domyslne w TROUGH_DEFAULT, nadpisywalne w profilu. Przy wylaczonym Korycie akcji nie ma – krok nic nie robi.
const TROUGH_AUTO := "auto"
const TROUGH_DEFAULT := {"pick": "auto", "deepen": true, "auto_time_below_s": 120.0, "deepen_blood_margin": 50.0}


func trough_policy() -> Dictionary:
	var pol: Dictionary = TROUGH_DEFAULT.duplicate()
	var p: Variant = get(&"params")
	if p is Dictionary and (p as Dictionary).get("trough", null) is Dictionary:
		pol.merge((p as Dictionary)["trough"], true)
	return pol


## P-100 A: jeden krok Koryta (runner wola po upgrade_step) – tylko akcje trough_pick / trough_deepen (wym. 4).
func trough_step() -> void:
	var picks := legal_of(&"trough_pick")
	var deepen := _first(legal_of(&"trough_deepen"))
	if picks.is_empty() and deepen.is_empty():
		return
	var pol := trough_policy()
	if not picks.is_empty():
		var want := str(pol.get("pick", TROUGH_AUTO))
		if want == TROUGH_AUTO:
			var sand := float(state().get("sand_s", 0.0))
			want = String(TroughSystem.OPT_TIME) if sand < float(pol.get("auto_time_below_s", 0.0)) \
				else String(TroughSystem.OPT_FRENZY)
		var chosen := _first(picks.filter(func(a: Dictionary) -> bool: return String(a["params"]["option"]) == want))
		decide(chosen if not chosen.is_empty() else picks[0])
		deepen = _first(legal_of(&"trough_deepen"))
	if bool(pol.get("deepen", false)) and not deepen.is_empty() and float(state().get("blood", 0)) \
			>= float((deepen["cost"] as Dictionary).get("blood", 0)) + float(pol.get("deepen_blood_margin", 0.0)):
		decide(deepen)


## M8: jeden krok Kopert (runner wola zaraz po step()): domkniecie sesji, Drobny Druk, zagranie Reki, zakup.
## Tylko akcje i snapshot (wym. 4).
func envelope_step() -> void:
	var pol := envelope_policy()
	for guard in 16:
		if not _session_step(pol):
			break
	if not Run.is_alive:
		return
	var st := state()
	var env: Dictionary = st.get("envelopes", {})
	if pol.is_empty():
		return
	var fp: Dictionary = env.get("fine_print", {})
	if not fp.is_empty():
		var ok := int(fp.get("seals", 0)) <= int(pol.get("fine_print_max_seals", 0))
		_try(_first(legal_of(&"sign_fine_print" if ok else &"refuse_fine_print")))
		for guard2 in 16:
			if not _session_step(pol):
				break
	if bool(pol.get("play_hand", false)):
		while Run.is_alive and not legal_of(&"play_card").is_empty():
			if not bool(decide(legal_of(&"play_card")[0])["ok"]):
				break
	var free_id := str(pol.get("free", ""))
	if free_id != "":
		for a in legal_of(&"buy_envelope"):
			if bool(a["params"].get("free", false)) and str(a["params"]["envelope"]) == free_id:
				decide(a)
				_finish_session(pol)
				return
	for entry: Variant in pol.get("buy", []):
		if not entry is Array or (entry as Array).size() < 2:
			continue
		for a2 in legal_of(&"buy_envelope"):
			if str(a2["params"]["envelope"]) != str(entry[0]) or bool(a2["params"].get("free", false)):
				continue
			if _affordable(state(), a2["cost"], float(entry[1]), float(pol.get("black_reserve_s", 0.0))):
				decide(a2)
				_finish_session(pol)
				return


## Z24 (D225, D227): Danina – placi, gdy stac, waluta, ktorej ma wiecej (remis: Krew). Polityka Lat
## {tribute: false} wylacza (bot nie placi, kara piaskiem). Tylko akcje pay_tribute z listy (wym. 4).
func tribute_step() -> bool:
	var best := {}
	var best_have := -1
	for a in legal_of(&"pay_tribute"):
		if bool((a["params"] as Dictionary).get("overpay", false)):
			continue
		var cur := String(a["params"]["currency"])
		var have := int(state().get(cur, 0))
		if have > best_have:
			best = a
			best_have = have
	if best.is_empty():
		return false
	var over := _overpay_of(best)
	if not over.is_empty():
		best = over
	return bool(decide(best).get("ok", false))


## D256 T3: klucz economy `overpay: true|n` (domyslnie brak = wylaczone) – zamiast zwyklej splaty Nadplata tej samej
## waluty, gdy legalna, zakupow w zyciu < n (snapshot run.tribute.overpaid) i waluta >= koszt × overpay_cover
## (domyslnie 1). {} = zwykla splata.
func _overpay_of(normal: Dictionary) -> Dictionary:
	var eco := economy()
	if not eco.has("overpay"):
		return {}
	var trib: Dictionary = state().get("tribute", {})
	if int(trib.get("overpaid", 0)) >= _cap_of(eco["overpay"]):
		return {}
	var cur := String(normal["params"]["currency"])
	for a in legal_of(&"pay_tribute"):
		if bool((a["params"] as Dictionary).get("overpay", false)) and String(a["params"]["currency"]) == cur \
				and float(state().get(cur, 0)) >= float((a["cost"] as Dictionary).get(cur, 0)) \
					* float(eco.get("overpay_cover", 1.0)):
			return a
	return {}


## M9: jeden krok Lat (runner wola go PIERWSZY po advance – nakladka Lat pauzuje gre i blokuje inne akcje):
## domkniecie nakladek (Kajdany, Scena, koniec gry), potem Ostatnia Szansa, Danina, Pieczec, Zerwanie wg polityki.
func years_step() -> void:
	var pol := years_policy()
	for guard in 16:
		if not Run.is_alive or not _overlay_step(pol):
			break
	if Run.is_alive and bool(pol.get("tribute", true)):
		tribute_step()
	if not Run.is_alive or pol.is_empty():
		return
	var ys: Dictionary = state().get("years_state", {})
	if bool(pol.get("last_chance", false)):
		_try(_first(legal_of(&"use_last_chance")))
	# D223: pozycja Lady Danina (tribute) usunieta – klucz tribute_mult ignorowany (Danina cykliczna – Z24).
	var reserve := float(pol.get("years_reserve", 0.0))
	if pol.has("seal_from_stage") and not bool(ys.get("seal_armed", false)):
		var next := int(ys.get("stage", 0)) + 1
		var sa := _counter_action("seal")
		if next >= int(pol["seal_from_stage"]) and not sa.is_empty() \
				and float(state().get("years", 0.0)) >= float(sa["cost"].get("years", 0)) + reserve:
			decide(sa)
	# Q-179: Zerwanie po id (break_ids), potem po tagu (break_tags).
	for sid: Variant in pol.get("break_ids", []):
		_try_break(str(sid), reserve)
	for t: Variant in pol.get("break_tags", []):
		for w: Variant in (state().get("years_state", {}) as Dictionary).get("shackles", []):
			if w is Dictionary and str(w.get("tag", "")) == str(t) and bool(w.get("breakable", false)):
				_try_break(str(w.get("shackle", "")), reserve)
	# Q-179: Klucz na rok – tylko gdy zaden cel z economy.keys nie jest dostepny (Zaplecze ma pierwszenstwo).
	if bool(pol.get("key_year", false)):
		for guard in 8:
			var keys := legal_of(&"use_key")
			var pref: Array = economy().get("keys", [])
			if keys.any(func(k: Dictionary) -> bool: return pref.has(String(k["params"]["target"]))):
				break
			var ky := _first(keys.filter(func(k: Dictionary) -> bool: return String(k["params"]["target"]) == "year"))
			if ky.is_empty() or not bool(decide(ky).get("ok", false)):
				break


## Zerwanie noszonych Kajdan `shackle` na Ladzie, gdy akcja legalna i zostaje `reserve` lat.
func _try_break(shackle_id: String, reserve: float) -> void:
	for b in legal_of(&"buy_counter"):
		if str(b["params"].get("item", "")) == "break_shackle" and str(b["params"].get("shackle", "")) == shackle_id \
				and float(state().get("years", 0.0)) >= float(b["cost"].get("years", 0)) + reserve:
			decide(b)
			return


## Q-179: reroll oferty demona za Lata (reroll_offer_max z polityki Lat), gdy oferta nie ma karty z pierwszej
## rodziny `offer` polityki Stolu. Liczba rerolli w zyciu z preview akcji (gra liczy sama).
func _reroll_offer(offer_pref: Array) -> void:
	var pol := years_policy()
	var max_n := int(pol.get("reroll_offer_max", 0))
	if max_n <= 0 or offer_pref.is_empty():
		return
	var reserve := float(pol.get("years_reserve", 0.0))
	for guard in max_n:
		var picks := legal_of(&"pick_offer")
		if picks.is_empty() or picks.any(func(a: Dictionary) -> bool:
				return String(a["preview"].get("family", "")) == String(offer_pref[0])):
			return
		var rr := _first(legal_of(&"reroll_offer"))
		if rr.is_empty() or int(rr.get("preview", {}).get("rerolls", 0)) >= max_n \
				or float(state().get("years", 0.0)) < float(rr["cost"].get("years", 0)) + reserve:
			return
		if not bool(decide(rr).get("ok", false)):
			return


## M10: jeden krok drzewka Maszyny (runner wola po trophy_step) – tylko akcje buy_upgrade (wym. 4).
## Zwraca liczbe kupionych wezlow.
func upgrade_step() -> int:
	var pol := upgrade_policy()
	if pol.is_empty():
		return 0
	_listen_chute_full()
	var st := state()
	var life_key := [int(st.get("seed", -1)), int(st.get("life", -1))]
	var ctx := {"rings_open": rings_gate_open(pol, chute_full_count(),
		int(st.get("chute", {}).get("crowd_level", 0)))}
	var steps := maxi(1, int(pol.get("max_per_step", 1)))
	if bool(pol.get("path_whole", false)):
		if _path_open_key != life_key and path_whole_open(pol, st.get("upgrades", {}), _budget(pol, st)):
			_path_open_key = life_key
			steps = maxi(steps, (pol.get("nodes", []) as Array).size())
		ctx["path_open"] = _path_open_key == life_key
	var n := 0
	for i in steps:
		var a := pick_upgrade(legal_of(&"buy_upgrade"), pol, _budget(pol, state()), ctx)
		if a.is_empty() or not bool(decide(a).get("ok", false)):
			break
		n += 1
	return n


## Budzet kroku per waluta {sand_s, blood, souls} (D255).
static func _budget(pol: Dictionary, st: Dictionary) -> Dictionary:
	var pct := clampf(float(pol.get("spend_pct", 1.0)), 0.0, 1.0)
	return {
		"sand_s": (float(st.get("sand_s", 0.0)) - float(pol.get("reserve_s", 0.0))) * pct,
		"blood": (float(st.get("blood", 0)) - float(pol.get("reserve_blood", 0.0))) * pct,
		"souls": (float(st.get("souls", 0)) - float(pol.get("reserve_souls", 0.0))) * pct,
	}


## Budzet jako slownik walut: liczba (dawne testy, budzet piasku) = ten sam budzet kazdej waluty.
static func _budget_dict(budget: Variant) -> Dictionary:
	if budget is Dictionary:
		return budget
	var b := float(budget)
	return {"sand_s": b, "blood": b, "souls": b}


## Cena akcji/wezla miesci sie w budzecie: kazdy niezerowy skladnik <= budzet tej waluty.
static func _fits(c: Dictionary, budget: Dictionary) -> bool:
	for k: Variant in c:
		var v := float(c[k])
		if v > 0.0 and v > float(budget.get(k, 0.0)):
			return false
	return true


## Suma skladnikow ceny (porzadek „najtanszy” w galezi – w galezi jedna waluta, D255).
static func _cost_sum(c: Dictionary) -> float:
	var t := 0.0
	for k: Variant in c:
		t += float(c[k])
	return t


## Q-199 (1): bramka toru RINGS – true, gdy polityka jej nie ma albo spelniony jeden z warunkow (OR).
static func rings_gate_open(pol: Dictionary, chute_full_n: int, crowd_level: int) -> bool:
	var g: Variant = pol.get("rings_gate", null)
	if not g is Dictionary:
		return true
	var gate := g as Dictionary
	if gate.has("chute_full_n") and chute_full_n >= int(gate["chute_full_n"]):
		return true
	return gate.has("crowd_level") and crowd_level >= int(gate["crowd_level"])


## Q-199 (2): suma cen niezainstalowanych wezlow listy `nodes` (upgrades = snapshot().upgrades: nodes [{id, state,
## price, cost}]) per waluta {sand_s, blood, souls} (D255; wezel bez `cost` – price jako piasek); spoza drzewka – 0.
static func path_costs(pol: Dictionary, upgrades: Dictionary) -> Dictionary:
	var by_id := {}
	for nd: Variant in upgrades.get("nodes", []):
		by_id[String((nd as Dictionary).get("id", ""))] = nd
	var sum := {"sand_s": 0.0, "blood": 0.0, "souls": 0.0}
	for id: Variant in pol.get("nodes", []):
		var nd: Dictionary = by_id.get(String(id), {})
		if nd.is_empty() or String(nd.get("state", "")) == String(UpgradeTreeSystem.STATE_INSTALLED):
			continue
		var c: Variant = nd.get("cost", null)
		if c is Dictionary:
			for k: String in sum:
				sum[k] = float(sum[k]) + float((c as Dictionary).get(k, 0))
		else:
			sum["sand_s"] = float(sum["sand_s"]) + float(nd.get("price", 0))
	return sum


## Suma wszystkich walut brakujacej sciezki (dawny wynik – piasek w trybie formula).
static func path_cost(pol: Dictionary, upgrades: Dictionary) -> float:
	return _cost_sum(path_costs(pol, upgrades))


## Q-199 (2): bramka path_whole – true, gdy budzet kroku pokrywa cala brakujaca sciezke (kazda waluta osobno).
static func path_whole_open(pol: Dictionary, upgrades: Dictionary, budget: Variant) -> bool:
	if not budget is Dictionary:
		return float(budget) >= path_cost(pol, upgrades)
	return _fits(path_costs(pol, upgrades), budget)


## Wybor zebatki wg polityki (statyczny – testy): nodes, potem branches (najtanszy, remis – mniejsze id).
## ctx (Q-199): rings_open (false = bez wezlow rings_start spoza `nodes`), path_open (false = bez wezlow `nodes`);
## brak klucza = otwarte (zachowanie sprzed bramek).
static func pick_upgrade(buys: Array[Dictionary], pol: Dictionary, budget_in: Variant,
		ctx: Dictionary = {}) -> Dictionary:
	var budget := _budget_dict(budget_in)
	if buys.is_empty() or (not budget_in is Dictionary and float(budget_in) <= 0.0):
		return {}
	var listed: Array = (pol.get("nodes", []) as Array).map(func(x: Variant) -> String: return String(x))
	var rings_open := bool(ctx.get("rings_open", true))
	var path_open := bool(ctx.get("path_open", true))
	var fits := buys.filter(func(a: Dictionary) -> bool:
		if not _fits(a["cost"], budget):
			return false
		var id := String(a["params"]["node"])
		if listed.has(id):
			return path_open
		return rings_open or str(a.get("preview", {}).get("stat", "")) != String(STAT_RINGS))
	for id: String in listed:
		for a: Dictionary in fits:
			if String(a["params"]["node"]) == id:
				return a
	var branches: Array = pol.get("branches", [])
	if branches.is_empty():
		branches = [""]
	for br: Variant in branches:
		var best: Dictionary = {}
		for a: Dictionary in fits:
			if String(br) != "" and str(a.get("preview", {}).get("branch", "")) != String(br):
				continue
			var ca := _cost_sum(a["cost"])
			var cb := _cost_sum(best["cost"]) if not best.is_empty() else 0.0
			if best.is_empty() or ca < cb \
					or (is_equal_approx(ca, cb) and String(a["params"]["node"]) < String(best["params"]["node"])):
				best = a
		if not best.is_empty():
			return best
	return {}


func upgrade_policy() -> Dictionary:
	var p: Variant = get(&"params")
	if p is Dictionary and (p as Dictionary).get("upgrades", null) is Dictionary:
		return (p as Dictionary)["upgrades"]
	return DEFAULT_UPGRADES.get(String(bot_name), {})


func years_policy() -> Dictionary:
	var p: Variant = get(&"params")
	if p is Dictionary and (p as Dictionary).get("years", null) is Dictionary:
		return (p as Dictionary)["years"]
	return DEFAULT_YEARS.get(String(bot_name), {})


## Jeden ruch w nakladce Lat (false = brak nakladki).
func _overlay_step(pol: Dictionary) -> bool:
	var ov := String(GameAPI.overlay())
	match ov:
		"shackles":
			var seals := legal_of(&"seal_pick")
			if not seals.is_empty() and (legal_of(&"pick_shackle").is_empty() or bool(pol.get("seal_first", false))):
				decide(seals[0])
				return true
			var picks := legal_of(&"pick_shackle")
			if picks.is_empty():
				return false
			var order: Array = pol.get("prefer_tags", DEFAULT_PREFER_TAGS)
			var best: Dictionary = picks[0]
			var best_i := order.size()
			for a in picks:
				var i := order.find(str((a.get("preview", {}) as Dictionary).get("tag", "")))
				if i >= 0 and i < best_i:
					best_i = i
					best = a
			decide(best)
		"demon_scene":
			_try(_first(legal_of(&"continue_scene")))
		"game_end":
			_try(_first(legal_of(&"continue_end")))
		_:
			return false
	return true


func envelope_policy() -> Dictionary:
	var p: Variant = get(&"params")
	if p is Dictionary and (p as Dictionary).get("envelopes", null) is Dictionary:
		return (p as Dictionary)["envelopes"]
	return DEFAULT_ENVELOPES.get(String(bot_name), {})


func _finish_session(pol: Dictionary) -> void:
	for guard in 16:
		if not _session_step(pol):
			return


## Jeden ruch na stole Koperty (false = brak sesji albo nic do zrobienia).
func _session_step(pol: Dictionary) -> bool:
	var sess: Dictionary = (state().get("envelopes", {}) as Dictionary).get("session", {})
	if sess.is_empty():
		return false
	var stt := str(sess.get("state", ""))
	match stt:
		"sign":
			var seals := 0
			for c: Variant in sess.get("cards", []):
				seals = maxi(seals, int((c as Dictionary).get("seals", 0)))
			var ok := not pol.is_empty() and seals <= int(pol.get("fine_print_max_seals", 0))
			_try(_first(legal_of(&"sign_fine_print" if ok else &"refuse_fine_print")))
		"closed":
			# v3: Koperta zamknieta – bot rozrywa od razu (karty wylosowane przy zakupie – wynik symulacji bez zmian).
			_try(_first(legal_of(&"tear_envelope")))
		"hand_full":
			var opts := legal_of(&"discard_for_hand")
			_try(opts[opts.size() - 1] if not opts.is_empty() else {})
		"reveal":
			_try(_first(legal_of(&"reveal_all")))
		"pick":
			var best := -1
			var best_r := -1
			var cards: Array = sess.get("cards", [])
			for i in cards.size():
				var r := int((cards[i] as Dictionary).get("rarity", 0))
				if r > best_r:
					best_r = r
					best = i
			for a in legal_of(&"pick_card"):
				if int(a["params"]["index"]) == best:
					decide(a)
					break
		"ready":
			var bad := false
			for c2: Variant in sess.get("cards", []):
				bad = bad or bool((c2 as Dictionary).get("is_bad", false))
			if bad and str(pol.get("reroll", "")) == "after_bad" and not legal_of(&"reroll_envelope").is_empty():
				decide(legal_of(&"reroll_envelope")[0])
			else:
				_try(_first(legal_of(&"take_envelope")))
		_:
			return false
	return Run.is_alive


## Stac: waluta >= koszt × mult; piasek: > koszt + black_reserve_s (Czarna) – akcja i tak pilnuje marginesu.
static func _affordable(st: Dictionary, cost: Dictionary, mult: float, reserve_s: float) -> bool:
	for c: String in ["blood", "souls"]:
		if cost.has(c) and float(st.get(c, 0)) < float(cost[c]) * mult:
			return false
	var sand_only := not cost.has("blood") and not cost.has("souls")
	if sand_only and float(st.get("sand_s", 0.0)) < float(cost.get("sand_s", 0.0)) + reserve_s:
		return false
	return true


func trophy_policy() -> Dictionary:
	var p: Variant = get(&"params")
	if p is Dictionary and (p as Dictionary).get("trophies", null) is Dictionary:
		return (p as Dictionary)["trophies"]
	return DEFAULT_TROPHIES.get(String(bot_name), {})


func helper_policy() -> Dictionary:
	var p: Variant = get(&"params")
	if p is Dictionary and (p as Dictionary).get("helpers", null) is Dictionary:
		return (p as Dictionary)["helpers"]
	return DEFAULT_HELPERS.get(String(bot_name), {})


static func _first(arr: Array) -> Dictionary:
	return arr[0] if not arr.is_empty() else {}


## Polityka economy: profil (params.economy) albo DEFAULT_ECONOMY; Q-294: na wierzch klucze z nadpisania w pamieci
## `sim_bot.economy.<klucz>` (--override=sim_bot.economy.floor_slot=true, --overrides=plik.json) – dziala dla kazdego
## bota (takze bez profilu). Brak nadpisania = bez zmian.
const ECONOMY_OVERRIDE_PATH := "sim_bot.economy"


func economy() -> Dictionary:
	var p: Variant = get(&"params")
	var eco: Dictionary = DEFAULT_ECONOMY.get(String(bot_name), {})
	if p is Dictionary and (p as Dictionary).get("economy", null) is Dictionary:
		eco = (p as Dictionary)["economy"]
	var extra: Variant = DB.balance.get_value(ECONOMY_OVERRIDE_PATH, null)
	if extra is Dictionary and not (extra as Dictionary).is_empty():
		eco = eco.duplicate()
		eco.merge(extra, true)
	return eco


func _counter_action(item: String, machine: int = -1) -> Dictionary:
	for a in legal_of(&"buy_counter"):
		if String(a["params"]["item"]) == item and (machine < 0 or int(a["params"].get("machine", -1)) == machine):
			return a
	return {}


func _try(a: Dictionary) -> void:
	if not a.is_empty():
		decide(a)


## Wolne sloty krysztalu na posadzce (Maszyny ze slotem bez krysztalu) – snapshot machines[].crystal_slots/crystal.
func _free_crystal_slots(st: Dictionary) -> int:
	var n := 0
	for m: Variant in st.get("machines", []):
		if m is Dictionary and int(m.get("crystal_slots", 0)) > 0 and str(m.get("crystal", "")) == "":
			n += int(m["crystal_slots"])
	return n


## Zapas krysztalow (oba: crystals + crystals_machines_only).
func _crystal_stock(st: Dictionary) -> int:
	var n := 0
	for key: String in ["crystals", "crystals_machines_only"]:
		var d: Variant = st.get(key, {})
		if d is Dictionary:
			for id: Variant in d:
				n += int(d[id])
	return n


func _has_family(st: Dictionary, family: String) -> bool:
	for m: Variant in st.get("machines", []):
		if m is Dictionary and str(m.get("family", "")) == family:
			return true
	return false


func _chip_active(st: Dictionary, id: String) -> bool:
	for c: Variant in st.get("chips", []):
		if c is Dictionary and str(c.get("id", "")) == id:
			return true
	return false


## Lista priorytetow: perk_priority albo `params.perk_priority` profilu bota strategii (Analityk).
func perk_priority_list() -> Array:
	if not perk_priority.is_empty():
		return perk_priority
	var p: Variant = get(&"params")
	if p is Dictionary:
		var lst: Variant = (p as Dictionary).get("perk_priority", [])
		if lst is Array:
			return lst
	return []


## Kupuje perki po kolei z listy: wyryty / zablokowany / NOT YET – pomija; za malo Blizn – przerywa (oszczedza na
## nastepny z listy). Tylko przez available_actions() + decide (wym. 4). Zwraca id kupionych.
func buy_perks(priority: Array) -> Array:
	var bought: Array = []
	for id: Variant in priority:
		var a := _buy_action(String(id))
		if a.is_empty():
			continue
		if not bool(a["enabled"]):
			if a["why_disabled"] == ScarTreeSystem.WHY_NO_SCARS:
				break
			continue
		if bool(decide(a).get("ok", false)):
			bought.append(String(id))
	return bought


func _buy_action(perk: String) -> Dictionary:
	for a in all_actions():
		if a["id"] == &"buy_perk" and String(a["params"].get("perk", "")) == perk:
			return a
	return {}


## Wykonuje akcje przez GameAPI (tylko id + params).
## Q-295 (b): przy wlaczonej rezerwie na Danine (economy.tribute_reserve_s) akcja z kosztem Krwi/Dusz ponizej
## rezerwy nie trafia do gry – {ok: false, reason: bot_reserve}.
func decide(a: Dictionary) -> Dictionary:
	if tribute_reserve_blocks(a):
		return {"ok": false, "reason": WHY_BOT_RESERVE}
	var r := GameAPI.decide({"id": a["id"], "params": a.get("params", {})})
	# D250: akcja odrzucona przez okno samouczka (np. drugi zakup perka po FIRST_PERK) – zamknij okno i powtorz raz.
	if not bool(r.get("ok", false)) and str((r.get("result", {}) as Dictionary).get("why_disabled", "")) \
			== String(TutorialSystem.WHY_MODAL) and tutorial_step() > 0:
		r = GameAPI.decide({"id": a["id"], "params": a.get("params", {})})
	return r
