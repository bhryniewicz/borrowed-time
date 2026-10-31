# Jedyne zrodlo losowosci w grze. Seed trafia do zapisu.
extends Node

var seed_value: int = 0
var _rng := RandomNumberGenerator.new()
## Strumien kosmetyczny (P-044): plamy krwi, rozrzut efektow UI. Seed pochodny od seed_value,
## stan NIE trafia do Save – kosmetyka nie zmienia przebiegu gry.
var _fx := RandomNumberGenerator.new()

# Stala techniczna mieszajaca seed kosmetyczny (nie balans).
const FX_SEED_SALT: int = 0x5EED_F00D


func _ready() -> void:
	set_seed(int(Time.get_unix_time_from_system()))


func set_seed(value: int) -> void:
	seed_value = value
	_rng.seed = value
	_fx.seed = hash([value, FX_SEED_SALT])


## Stan generatora (do zapisu: Save trzyma go jako tekst – 64 bity nie mieszcza sie w liczbie JSON).
func get_state() -> int:
	return _rng.state


func set_state(value: int) -> void:
	_rng.state = value


## Zwraca true z prawdopodobienstwem p (0..1).
func roll(p: float) -> bool:
	return _rng.randf() < p


func randf() -> float:
	return _rng.randf()


func randi_range(from: int, to: int) -> int:
	return _rng.randi_range(from, to)


## Zwraca indeks wylosowany wg wag (-1 gdy suma wag <= 0).
func pick_weighted(weights: Array) -> int:
	var total: float = 0.0
	for w in weights:
		total += float(w)
	if total <= 0.0:
		return -1
	var r: float = _rng.randf() * total
	for i in weights.size():
		r -= float(weights[i])
		if r < 0.0:
			return i
	return weights.size() - 1


# --- Strumien kosmetyczny (P-044) – tylko dla UI/efektow, nigdy dla logiki gry. ---

func fx_randf() -> float:
	return _fx.randf()


func fx_randi_range(from: int, to: int) -> int:
	return _fx.randi_range(from, to)


func fx_roll(p: float) -> bool:
	return _fx.randf() < p
