# ctx.rng umiejetnosci bossa: losowanie strumieniem boss_ability przez Rng (nie trzyma generatora, wiec dziala tez po
# wczytaniu zapisu).
extends RefCounted

const STREAM: StringName = &"boss_ability"


## 0–1.
func randf() -> float:
	return Rng.randf(STREAM)


func randf_range(from: float, to: float) -> float:
	return lerpf(from, to, Rng.randf(STREAM))


func randi_range(from: int, to: int) -> int:
	return Rng.randi_range(STREAM, from, to)


func roll(p: float) -> bool:
	return Rng.roll(STREAM, p)


## Losowy element (pusta lista = null).
func pick(list: Array) -> Variant:
	return null if list.is_empty() else list[Rng.randi_range(STREAM, 0, list.size() - 1)]


func pick_weighted(list: Array, weights: Array) -> Variant:
	return Rng.pick_weighted(STREAM, list, weights)


## Tasuje w miejscu.
func shuffle(list: Array) -> void:
	Rng.shuffle(STREAM, list)
