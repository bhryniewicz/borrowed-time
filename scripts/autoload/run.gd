# Stan biezacego zycia + warstwa modyfikatorow statow (M1: minimalna).
# Piasek NIE zyje tutaj – zrodlem prawdy jest Hourglass.sand.
# M2: Dusze/Krew przez settery z sygnalami, czesci, gniazda (NestState), kolejka ofiar.
# Run nie zalezy od DB (DB laduje sie pozniej) – tylko od Balance.
extends Node

const BALANCE_PATH := "res://data/balance.tres"
## Zrodla modyfikatorow z tym prefiksem (perki, M5) przezywaja reset_life(); naklada je LifeSystem.start_new_life().
const PERK_SOURCE_PREFIX := "perk:"

var souls: int = 0:
	set(value):
		souls = maxi(value, 0)
		Events.souls_changed.emit(souls)
var blood: int = 0:
	set(value):
		blood = maxi(value, 0)
		Events.blood_changed.emit(blood)
## Czesci gracza: id czesci -> ilosc. Zmieniaj przez add_parts/take_parts (emituja parts_changed).
var parts: Dictionary = {}
## Gniazda: Balance.nest_slots sztuk, pierwsze start_nests odblokowane. Zmienia TrapSystem.
var nests: Array[NestState] = []
## Ofiary przy drzwiach: {"id": StringName, "look": int, "def": StringName, "sin": StringName}. Zmienia VictimSystem.
var queue: Array[Dictionary] = []
## Licznik do id ofiar victim_<n> w tym zyciu.
var victim_counter: int = 0
## Ocaleni (M3): ofiara + {"progress": int, "required": int}. Zmienia ConversionSystem.
var survivors: Array[Dictionary] = []
## Pomocnicy (M3: tylko lista): {"id": StringName, "helper": StringName, "sin": StringName, "look": int}. Zmienia ConversionSystem.
var helpers: Array[Dictionary] = []
## Reka Kart Losu (M4): id kart (FateCardDef.id), max Run.stat(&"hand_size"). Zmienia EnvelopeSystem.
var hand: Array[StringName] = []
## Pakt (M4): ile nastepnych Prob konczy sie smiercia (NextTrialForceKill). Zuzywa ResolveSystem.
var forced_trial_kills: int = 0
## Nastroj demona -1 (HUNGRY) .. +1 (INTRIGUED). Zmienia DemonShop (demon_mood_changed).
var demon_mood: float = 0.0
## M7 Ostatnia Szansa w tym zyciu: {} = nieuzyta; {"used": true, "won": bool, "reward": &"scars"/&"sand",
## "scar_mult": float} – mnoznik Blizn tego zycia przy LifeSystem.settle_life. Zmienia GambleSystem.
var last_chance: Dictionary = {}
## M7: zuzyte przelosowania Czarnej Koperty w tym zyciu (limit Run.stat(&"black_redraws")). Zmienia EnvelopeSystem.
var black_redraws_used: int = 0
## M8 Pokoj Ofiary: czesci oddane w tym zyciu (SacrificeDef.id, kolejnosc oddania). Zmienia SacrificeSystem;
## kary to modyfikatory ze zrodlem sacrifice:<id> (reset_life je zdejmuje – nie maja prefiksu perk:).
var sacrificed: Array[StringName] = []

var balance: Balance:
	get:
		if _balance == null:
			_load_balance()
		return _balance

var _balance: Balance
var _ranges: Dictionary = {}
# Wpisy: {source: StringName, stat: StringName, add: float, mult: float, remaining: float (<= 0 = bez limitu)}
var _modifiers: Array[Dictionary] = []


func _ready() -> void:
	_load_balance()
	reset_life()


func _load_balance() -> void:
	_balance = load(BALANCE_PATH) as Balance
	if _balance == null:
		push_error("Run: nie mozna wczytac %s – uzywam wartosci domyslnych klasy" % BALANCE_PATH)
		_balance = Balance.new()
	_ranges = _balance.stat_ranges()


## Numer biezacego zycia (1 = pierwsze). Meta.lives = zycia zakonczone.
func current_life() -> int:
	return Meta.current_life()


## Wartosc efektywna statu: (baza + suma add) * iloczyn mult, przycieta do @export_range.
func stat(stat_name: StringName) -> float:
	var b := balance
	if not _ranges.has(stat_name):
		push_error("Run.stat: nieznany stat '%s'" % stat_name)
		return 0.0
	var add := 0.0
	var mult := 1.0
	for m in _modifiers:
		if m.stat == stat_name:
			add += m.add
			mult *= m.mult
	var r: Vector2 = _ranges[stat_name]
	return clampf((float(b.get(stat_name)) + add) * mult, r.x, r.y)


func has_stat(stat_name: StringName) -> bool:
	if _balance == null:
		_load_balance()
	return _ranges.has(stat_name)


## Dodaje modyfikator statu od zrodla (perk, karta...). duration > 0 = wygasa po tylu s czasu gry (bez pauz).
func add_modifier(source: StringName, stat_name: StringName, add := 0.0, mult := 1.0, duration := 0.0) -> void:
	if not has_stat(stat_name):
		push_error("Run.add_modifier: nieznany stat '%s' (zrodlo '%s')" % [stat_name, source])
		return
	_modifiers.append({"source": source, "stat": stat_name, "add": add, "mult": mult, "remaining": duration})


## Usuwa wszystkie modyfikatory danego zrodla.
func remove_source(source: StringName) -> void:
	_modifiers.assign(_modifiers.filter(func(m: Dictionary) -> bool: return m.source != source))


## Usuwa modyfikatory wszystkich zrodel zaczynajacych sie od prefix (np. "perk:").
func remove_sources_with_prefix(prefix: String) -> void:
	_modifiers.assign(_modifiers.filter(func(m: Dictionary) -> bool: return not String(m.source).begins_with(prefix)))


## Zrodla aktywnych modyfikatorow (bez powtorzen, w kolejnosci dodania) – diagnostyka / testy.
func modifier_sources() -> Array[StringName]:
	var out: Array[StringName] = []
	for m in _modifiers:
		if not out.has(m.source):
			out.append(m.source)
	return out


## Usuwa wszystkie modyfikatory (takze perkow).
func clear_modifiers() -> void:
	_modifiers.clear()


## Odlicza czas modyfikatorow z duration > 0. Wola Hourglass, gdy piasek plynie.
func tick_modifiers(delta: float) -> void:
	if _modifiers.is_empty():
		return
	var kept: Array[Dictionary] = []
	for m in _modifiers:
		if m.remaining > 0.0:
			m.remaining -= delta
			if m.remaining <= 0.0:
				continue
		kept.append(m)
	_modifiers = kept


## Czysci stan biezacego zycia (bez piasku – ten ustawia Hourglass.start_life()).
## Modyfikatory zrodel "perk:*" zostaja (M5); reszta (karty, klatwy) znika.
## Nowe zycie tylko przez LifeSystem.start_new_life() (pelna sekwencja + life_started).
func reset_life() -> void:
	_modifiers.assign(_modifiers.filter(func(m: Dictionary) -> bool: return String(m.source).begins_with(PERK_SOURCE_PREFIX)))
	souls = 0
	blood = 0
	parts = {}
	var start: Dictionary = balance.start_parts
	for part_id: StringName in start:
		if int(start[part_id]) > 0:
			parts[part_id] = int(start[part_id])
	Events.parts_changed.emit()
	_reset_nests()
	queue = []
	victim_counter = 0
	Events.queue_changed.emit()
	survivors = []
	helpers = []
	hand = []
	Events.hand_changed.emit()
	forced_trial_kills = 0
	Events.pact_changed.emit(forced_trial_kills)
	demon_mood = 0.0
	Events.demon_mood_changed.emit(demon_mood)
	last_chance = {}
	black_redraws_used = 0
	sacrificed = []
	Events.sacrifice_changed.emit()


func _reset_nests() -> void:
	nests = []
	var slots := int(stat(&"nest_slots"))
	var unlocked := int(stat(&"start_nests"))
	for i in slots:
		nests.append(NestState.new(i, i < unlocked))
		Events.nest_changed.emit(i)


# --- Krew (Q-044) ---

## Jedyny punkt wydawania Krwi: odmawia (false, bez zmian), gdy n < 0 albo Krwi za malo.
## Emituje blood_changed (setter) i blood_spent(n, reason).
func spend_blood(n: int, reason: StringName) -> bool:
	if n < 0 or n > blood:
		return false
	if n == 0:
		return true
	blood -= n
	Events.blood_spent.emit(n, reason)
	return true


# --- Czesci ---

func part_count(part_id: StringName) -> int:
	return int(parts.get(part_id, 0))


## Dodaje (count > 0) lub zabiera (count < 0, do 0) czesci; emituje parts_changed.
func add_parts(part_id: StringName, count: int) -> void:
	if count == 0:
		return
	var n := maxi(part_count(part_id) + count, 0)
	if n == 0:
		parts.erase(part_id)
	else:
		parts[part_id] = n
	Events.parts_changed.emit()


## Ile sztuk brakuje do wymagania {part_id: ilosc} (suma niedoborow; 0 = wystarczy).
func missing_parts(required: Dictionary) -> int:
	var missing := 0
	for part_id: StringName in required:
		missing += maxi(int(required[part_id]) - part_count(part_id), 0)
	return missing


## Zabiera czesci wg wymagania; false (bez zmian), gdy czegos brakuje.
func take_parts(required: Dictionary) -> bool:
	if missing_parts(required) > 0:
		return false
	for part_id: StringName in required:
		var n := part_count(part_id) - int(required[part_id])
		if n <= 0:
			parts.erase(part_id)
		else:
			parts[part_id] = n
	Events.parts_changed.emit()
	return true


# --- Gniazda ---

## Gniazdo o danym id albo null (poza zakresem).
func nest(nest_id: int) -> NestState:
	if nest_id < 0 or nest_id >= nests.size():
		return null
	return nests[nest_id]


# --- Ocaleni (M3) ---

## Dodaje Ocalalego (kopia slownika ofiary + "progress": 0) i emituje survivor_added. Wola ResolveSystem.
func add_survivor(victim: Dictionary) -> StringName:
	var s := victim.duplicate()
	s["progress"] = 0
	survivors.append(s)
	var survivor_id: StringName = s.get("id", &"")
	Events.survivor_added.emit(survivor_id)
	return survivor_id


## Indeks Ocalalego w Run.survivors albo -1.
func survivor_index(survivor_id: StringName) -> int:
	for i in survivors.size():
		if survivors[i].get("id", &"") == survivor_id:
			return i
	return -1
