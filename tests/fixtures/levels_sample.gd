# Przykładowe `snapshot().levels` dla sond i testów ekranu wyboru poziomu (kształt jak w GameAPI).
extends RefCounted


## `done` – Kręgi 1…n zrobione w całości; `closed` – zamknięte poziomy następnego Kręgu; `resume` – {circle, level}
## albo null. Nic nie jest zablokowane (jak w grze).
static func make(done := 0, closed: Array = [], resume: Variant = null) -> Dictionary:
	var circles: Array = []
	for n in range(1, 10):
		var levels: Array = []
		for lv: int in [1, 2, 3]:
			var is_closed := n <= done or (n == done + 1 and closed.has(lv))
			levels.append({"level": lv, "name_key": _name(n, lv), "desc_key": "UI_LEVEL_%d_%d_DESC" % [n, lv],
				"state": "closed" if is_closed else "open", "unlock_why": {},
				"sand_mult": [1.0, 1.2, 1.4][lv - 1], "waves": [20, 25, 30][lv - 1],
				"best": {"wave": 20, "time_s": 872.0} if is_closed else null,
				"seen": is_closed,
				"best_time_s": [872.0, 1105.0, 1390.0][lv - 1] if is_closed else 0.0})
		circles.append({"circle": n, "name_key": "UI_CIRCLE_TITLE_%d" % n, "art_id": "circle_art_%d" % n,
			"desc_key": "UI_CIRCLE_DESC_%d" % n, "unlocked": true, "done": n <= done,
			"seen": n <= done, "levels": levels})
	return {"circle": mini(done + 1, 9), "level": _first_open(closed), "circles": circles, "resume": resume}


static func _name(circle: int, level: int) -> String:
	return "UI_LEVEL_%d_%d_NAME" % [circle, level]


static func _first_open(closed: Array) -> int:
	for lv: int in [1, 2, 3]:
		if not closed.has(lv):
			return lv
	return 3
