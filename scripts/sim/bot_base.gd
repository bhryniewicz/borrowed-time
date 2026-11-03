# Bazowy bot symulacji (D50: runner i bot_base – Mechanik; boty strategii scripts/sim/bots/bot_*.gd – Analityk).
# Bot widzi gre tylko przez GameAPI.available_actions(), snapshot() i dziennik zdarzen; decyduje przez GameAPI.decide().
# Wlasny RandomNumberGenerator z seedem z argumentow – NIE rusza strumieni Rng gry.
# Sam BotBase nic nie robi (profil "idle").
class_name BotBase
extends RefCounted

var bot_name: StringName = &"idle"
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## true = legal() zwraca tez akcje kind "debug" (runner: --allow-debug). Domyslnie bot ich nie widzi (Q-019b),
## wiec zycie konczy piasek, a nie bot.
var allow_debug: bool = false
## true = legal() zwraca tez akcje kind "screen" (open_build / close_screen – pauza). Domyslnie bot ich nie widzi
## (M2 §7: w headless build_machine jest dostepne bez ekranu Budowy).
var allow_screens: bool = false
## M3: kolejnosc zakupu perkow w on_life_settled (id perkow). Pusta = pole `perk_priority` z `params` profilu
## (boty strategii: sim/boty/<profil>.json), a gdy i tego brak – bot nic nie kupuje.
var perk_priority: Array = []
## M4: polityka Lady/Zaplecza/krysztalow (economy_step) – `params.economy` profilu bota strategii (Analityk),
## a gdy go brak – DEFAULT_ECONOMY[bot_name]. Pusta = bot nie uzywa Lady (bot random wybiera akcje sam).
## Klucze: discount_below_sand_s + discount_blood_mult (Upust, gdy piasek < prog i Krew >= cena × mult – M4 §7 p. 12),
## ransom (Okup jak najwczesniej), scrapyard (BUILD gdy stac), frenzy_min_blood (Szal na pracujaca Maszyne, gdy
## Krew >= prog), grace_min_souls (Laska, gdy jest Proba i Dusze >= prog), crystals: [id] (kupuj z oferty, gdy stac;
## z crystals_for_slots: true tylko gdy zapas < wolne sloty krysztalu na posadzce – Q-090b),
## insert: [id] (kolejnosc wkladania do wolnych slotow), keys: [cel] (kolejnosc uzycia Klucza).
## Domyslne profile nie stawiaja Zlomowiska (Q-090b: w M4 Zlom nie ma ujscia – wlaczyc od M5, tier II).
const DEFAULT_ECONOMY := {
	"bloody": {
		"discount_below_sand_s": 60, "discount_blood_mult": 2, "frenzy_min_blood": 150,
		"crystals": ["quartz"], "crystals_for_slots": true, "insert": ["quartz", "garnet", "onyx", "opal"],
		"keys": ["workshop", "slot", "chapel"],
	},
	"soulful": {
		"ransom": true, "grace_min_souls": 120, "crystals": ["garnet"], "crystals_for_slots": true,
		"insert": ["garnet", "quartz", "opal", "onyx"], "keys": ["workshop", "slot", "chapel"],
	},
}


func _init(bot_seed: int = 0) -> void:
	rng.seed = bot_seed


## Jeden krok decyzji (runner wola go co sekunde gry). Nadpisz w podklasie.
func step() -> void:
	pass


## Legalne akcje (enabled) z GameAPI; bez kind "debug" (chyba ze allow_debug) i "screen" (chyba ze allow_screens).
func legal() -> Array[Dictionary]:
	return GameAPI.available_actions().filter(func(a: Dictionary) -> bool:
		return bool(a["enabled"]) and (allow_debug or a["kind"] != GameAPI.KIND_DEBUG) \
			and (allow_screens or a["kind"] != GameAPI.KIND_SCREEN))


## Legalne akcje o danym id (np. &"place_victim"); kazda ma "preview" z lupem/szansa (API.md §2).
func legal_of(id: StringName) -> Array[Dictionary]:
	return legal().filter(func(a: Dictionary) -> bool: return a["id"] == id)


## Stan zycia w typach JSON (Run.snapshot(): Maszyny, pierscienie, Passa, waluty…) – bez listy akcji.
func state() -> Dictionary:
	return Run.snapshot()


## M3: runner wola po life_settled, przed begin_life. Domyslnie: kupuje perki wg perk_priority_list().
## Zwraca id kupionych perkow (runner dopisuje je do summary zycia jako perks_bought).
func on_life_settled(_summary: Dictionary) -> Array:
	return buy_perks(perk_priority_list())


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
	if eco.has("grace_min_souls") and float(Run.souls) >= float(eco["grace_min_souls"]) and _has_family(st, "trial") \
			and not _chip_active(st, "grace"):
		_try(_counter_action("grace"))
	if eco.has("frenzy_min_blood") and float(Run.blood) >= float(eco["frenzy_min_blood"]):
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


func economy() -> Dictionary:
	var p: Variant = get(&"params")
	if p is Dictionary and (p as Dictionary).get("economy", null) is Dictionary:
		return (p as Dictionary)["economy"]
	return DEFAULT_ECONOMY.get(String(bot_name), {})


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
	for a in GameAPI.available_actions():
		if a["id"] == &"buy_perk" and String(a["params"].get("perk", "")) == perk:
			return a
	return {}


## Wykonuje akcje przez GameAPI (tylko id + params).
func decide(a: Dictionary) -> Dictionary:
	return GameAPI.decide({"id": a["id"], "params": a.get("params", {})})
