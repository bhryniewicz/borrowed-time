# Przykładowe `snapshot().levels` dla sond i testów ekranu wyboru poziomu (kształt jak w GameAPI).
extends RefCounted


## `done` – Kręgi 1…n zrobione w całości; `unseen` – następny Krąg jeszcze nieobejrzany (druki się malują);
## `closed` – zamknięte poziomy następnego (otwartego) Kręgu; `resume` – {circle, level} albo null.
static func make(done := 0, closed: Array = [], resume: Variant = null, unseen := false) -> Dictionary:
	var circles: Array = []
	for n in range(1, 10):
		var levels: Array = []
		for lv: int in [1, 2, 3]:
			var is_closed := n <= done or (n == done + 1 and closed.has(lv))
			var is_open := n == done + 1 and (lv == 1 or closed.has(lv - 1))
			levels.append({"level": lv, "name_key": "UI_LEVEL_%d_NAME" % lv, "desc_key": "UI_LEVEL_%d_DESC" % lv,
				"state": "closed" if is_closed else ("open" if is_open else "locked"),
				"unlock_why": {} if is_closed or is_open else _why(n, lv, done),
				"sand_mult": [1.0, 1.2, 1.4][lv - 1], "waves": [20, 25, 30][lv - 1],
				"best": {"wave": 20, "time_s": 872.0} if is_closed else null,
				"best_time_s": [872.0, 1105.0, 1390.0][lv - 1] if is_closed else 0.0})
		circles.append({"circle": n, "name_key": "UI_CIRCLE_TITLE_%d" % n, "art_id": "circle_art_%d" % n,
			"desc_key": "UI_CIRCLE_DESC_%d" % n, "unlocked": n <= done + 1, "done": n <= done,
			"seen": n <= done or not unseen, "levels": levels})
	return {"circle": mini(done + 1, 9), "level": _first_open(closed), "circles": circles, "resume": resume}


static func _why(circle: int, level: int, done: int) -> Dictionary:
	if circle > done + 1:
		return {"key": "UI_CIRCLE_UNLOCK_FMT", "args": {"circle": "UI_CIRCLE_TITLE_%d" % (circle - 1), "n": circle - 1}}
	return {"key": "UI_LEVEL_UNLOCK_FMT", "args": {"level": "UI_LEVEL_%d_NAME" % (level - 1)}}


static func _first_open(closed: Array) -> int:
	for lv: int in [1, 2, 3]:
		if not closed.has(lv):
			return lv
	return 3
