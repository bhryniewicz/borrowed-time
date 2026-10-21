# Stan biezacego zycia + warstwa modyfikatorow statow (M1: minimalna).
# Piasek NIE zyje tutaj – zrodlem prawdy jest Hourglass.sand.
extends Node

const BALANCE_PATH := "res://data/balance.tres"

var souls: int = 0
var blood: int = 0
var parts: Dictionary = {}
var nests: Array = []
var queue: Array = []
var helpers: Array = []
var hand: Array = []
var demon_mood: float = 0.0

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
func reset_life() -> void:
	souls = 0
	blood = 0
	parts = {}
	nests = []
	queue = []
	helpers = []
	hand = []
	demon_mood = 0.0
	clear_modifiers()
