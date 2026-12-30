# Jedyne zrodlo losowosci w grze (wymaganie symulacji 3, F11/F12).
# Master seed + osobny strumien na system: losowanie w jednym strumieniu nie przesuwa innego.
# Specyfikacja: docs/mechaniki/ARCHITEKTURA.md §Rng, docs/mechaniki/API.md §Autoloady.
# Zakaz globalnych randi()/randf()/shuffle() poza tym plikiem (harness gd).
extends Node

## Dozwolone strumienie. Nowy strumien = wpis tutaj + API.md.
const STREAM_NAMES: Array[StringName] = [
	&"victims", &"trials", &"loot", &"alembic", &"stall", &"offers", &"shackles", &"upgrade",
	&"scars", &"flavor", &"crystals", &"chute", &"reels", &"reels_bonus", &"shop", &"gamble",
	&"distill", &"credit", &"phase", &"battle_reels", &"traps", &"trap_abilities", &"decrees", &"side_deal",
	&"route", &"paths", &"layout", &"bosses", &"boss_ability", &"choice", &"mystery", &"floor_path",
	&"encounter", &"wager",
]

var _master_seed: int = 0
var _streams: Dictionary = {}  # StringName -> RandomNumberGenerator


func _ready() -> void:
	set_seed(0)


## Ustawia master seed i odtwarza wszystkie strumienie (seed strumienia = hash(str(seed) + nazwa)).
func set_seed(value: int) -> void:
	_master_seed = value
	_streams.clear()
	for name: StringName in STREAM_NAMES:
		_streams[name] = _make_stream(name)


func master_seed() -> int:
	return _master_seed


## Seed z zegara – tylko gdy start zycia nie podal seeda (gra z ekranem). Symulacja zawsze podaje seed.
func random_seed() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0) & 0x7FFFFFFF


func stream(name: StringName) -> RandomNumberGenerator:
	if not _streams.has(name):
		if not STREAM_NAMES.has(name):
			push_error("Rng: nieznany strumien '%s' (dopisz do STREAM_NAMES i API.md)" % name)
		_streams[name] = _make_stream(name)
	return _streams[name]


## true z prawdopodobienstwem p (0..1).
func roll(name: StringName, p: float) -> bool:
	return stream(name).randf() < p


func randf(name: StringName) -> float:
	return stream(name).randf()


func randi_range(name: StringName, from: int, to: int) -> int:
	return stream(name).randi_range(from, to)


## Element wylosowany wg wag (null, gdy brak elementow albo suma wag <= 0).
func pick_weighted(name: StringName, items: Array, weights: Array) -> Variant:
	if items.is_empty() or items.size() != weights.size():
		if items.size() != weights.size():
			push_error("Rng.pick_weighted: items (%d) != weights (%d)" % [items.size(), weights.size()])
		return null
	var total: float = 0.0
	for w: Variant in weights:
		total += maxf(float(w), 0.0)
	if total <= 0.0:
		return null
	var r: float = stream(name).randf() * total
	for i in items.size():
		r -= maxf(float(weights[i]), 0.0)
		if r < 0.0:
			return items[i]
	return items[items.size() - 1]


## Tasowanie Fisher-Yates w miejscu, strumieniem `name`.
func shuffle(name: StringName, arr: Array) -> void:
	var rng := stream(name)
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


## Stan do zapisu (stany 64-bit jako tekst – JSON nie zmiesci ich w liczbie).
func state() -> Dictionary:
	var streams := {}
	for name: StringName in _streams:
		var rng: RandomNumberGenerator = _streams[name]
		streams[String(name)] = {"seed": str(rng.seed), "state": str(rng.state)}
	return {"seed": _master_seed, "streams": streams}


func restore(d: Dictionary) -> void:
	set_seed(int(d.get("seed", 0)))
	var streams: Dictionary = d.get("streams", {})
	for key: Variant in streams:
		if not STREAM_NAMES.has(StringName(str(key))):
			continue  # stary zapis: strumien systemu usunietego z gry (np. envelopes)
		var entry: Dictionary = streams[key]
		var rng := stream(StringName(str(key)))
		rng.seed = String(entry.get("seed", "0")).to_int()
		rng.state = String(entry.get("state", "0")).to_int()


func _make_stream(name: StringName) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(_master_seed) + String(name))
	return rng
