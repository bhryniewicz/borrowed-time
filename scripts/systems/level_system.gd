# Poziomy trudnosci Kregow (decyzja autora 21.12.2026): 9 Kregow × 3 poziomy, dane data/levels.json (DB.levels).
# Wygrana poziomu = przejscie wszystkich fal (ChuteSystem.cleared → LifeSystem → end_life(REASON_CLOSED)).
# 26.12.2026 (decyzja autora): wszystkie Kregi i poziomy otwarte od startu, zamkniete mozna powtarzac; droga do gry
# prowadzi na pierwszy niezamkniety (target), teczki to podglad zrobionych. Poziomy rozni tylko tempo piasku
# (sand_mult – Hourglass.rate) i ewentualnie liczba fal.
# Stan trwaly: Meta.levels_closed ("krag:poziom"), Meta.level_best, Meta.last_circle / last_level. System bez wlasnego
# stanu i ticku (jak CharacterSystem). Nadpisania w pamieci: levels.waves.<k>.<p>, levels.sand_mult.<p>,
# levels.shackle_wave_pcts (balance.override).
class_name LevelSystem
extends RefCounted

const STATE_OPEN := "open"
const STATE_CLOSED := "closed"
## Powod konca zycia: wszystkie fale poziomu przeszly.
const REASON_CLOSED: StringName = &"level_closed"
## Porzucenie zlecenia (akcja abandon_run).
const REASON_ABANDONED: StringName = &"abandoned"
## summary.outcome – wynik zlecenia dla raportu: ukonczone, przegrane do konca, zerwane.
const OUTCOME_COMPLETED := "completed"
const OUTCOME_FAILED := "failed"
const OUTCOME_ABANDONED := "abandoned"
const WHY_UNKNOWN: StringName = &"unknown_level"
## Tytul i opis zlecenia – osobne dla kazdego Kregu i poziomu.
const NAME_KEY_FMT := "UI_LEVEL_%d_%d_NAME"
const DESC_KEY_FMT := "UI_LEVEL_%d_%d_DESC"
const EPS := 0.000001


# --- dane ---------------------------------------------------------------------------------------------------------

static func levels_def() -> Array:
	return DB.levels.get("levels", [])


static func level_count() -> int:
	return levels_def().size()


static func level_def(level: int) -> Dictionary:
	for d: Variant in levels_def():
		if d is Dictionary and int((d as Dictionary).get("level", 0)) == level:
			return d
	return {}


## Mnoznik tempa piasku poziomu (1.0 = bez zmian).
static func sand_mult(level: int) -> float:
	return float(DB.balance.get_value("levels.sand_mult.%d" % level, level_def(level).get("sand_mult", 1.0)))


## Fale do przejscia; 0 = bez konca.
static func waves(circle: int, level: int) -> int:
	var n := 0
	for c: Variant in DB.levels.get("circles", []):
		if c is Dictionary and int((c as Dictionary).get("circle", 0)) == circle:
			var list: Array = (c as Dictionary).get("waves", [])
			if level >= 1 and level <= list.size():
				n = int(list[level - 1])
	return maxi(0, int(DB.balance.get_value("levels.waves.%d.%d" % [circle, level], n)))


## Numery fal, po ktorych demon zaklada Kajdany (etapy Niepokoju 1..n); [] przy poziomie bez konca.
static func shackle_waves(circle: int, level: int) -> Array[int]:
	var out: Array[int] = []
	var total := waves(circle, level)
	if total <= 0:
		return out
	for p: Variant in DB.balance.get_value("levels.shackle_wave_pcts", DB.levels.get("shackle_wave_pcts", [])):
		out.append(clampi(ceili(float(p) * total - EPS), 1, total))
	return out


# --- stan poziomow -------------------------------------------------------------------------------------------------

static func key(circle: int, level: int) -> String:
	return "%d:%d" % [circle, level]


static func is_circle(circle: int) -> bool:
	return circle >= 1 and circle <= DB.circle_count()


static func exists(circle: int, level: int) -> bool:
	return is_circle(circle) and level >= 1 and level <= level_count()


static func is_closed(circle: int, level: int) -> bool:
	return Meta.levels_closed.has(key(circle, level))


## Krag zrobiony w calosci (cala teczka): wszystkie poziomy zamkniete.
static func is_done(circle: int) -> bool:
	for lv in range(1, level_count() + 1):
		if not is_closed(circle, lv):
			return false
	return level_count() > 0


static func state(circle: int, level: int) -> String:
	return STATE_CLOSED if is_closed(circle, level) else STATE_OPEN


## {ok, why}: kazdy istniejacy poziom mozna grac; inaczej unknown_level.
static func can_play(circle: int, level: int) -> Dictionary:
	var ok := exists(circle, level)
	return {"ok": ok, "why": &"" if ok else WHY_UNKNOWN}


## Pierwszy niezamkniety poziom Kregu (wszystko zamkniete – ostatni).
static func highest_in(circle: int) -> int:
	for lv in range(1, level_count() + 1):
		if not is_closed(circle, lv):
			return lv
	return maxi(1, level_count())


## Pierwszy niezamkniety poziom gry w kolejnosci Kregow (wszystko zamkniete – ostatni): {circle, level}.
static func highest_open() -> Dictionary:
	var c := maxi(1, Meta.circle_unlocked)
	return {"circle": c, "level": highest_in(c)}


## Poziom nastepnego zycia bez parametrow: wymuszony (runner --circle/--level), wybrany w teczkach (choose_level),
## inaczej pierwszy niezamkniety.
static func target() -> Dictionary:
	if GameAPI.forced_circle > 0:
		return {"circle": GameAPI.forced_circle, "level": GameAPI.forced_level if GameAPI.forced_level > 0
			else highest_in(GameAPI.forced_circle)}
	if not GameAPI.chosen_level.is_empty():
		return GameAPI.chosen_level.duplicate()
	return highest_open()


## Uzupelnia brakujace pola {circle?, level?}: sam Krag -> cel w tym Kregu albo pierwszy niezamkniety.
static func resolve(params: Dictionary) -> Dictionary:
	var t := target()
	if not params.has("circle"):
		return {"circle": int(t["circle"]), "level": int(params.get("level", t["level"]))}
	var c := int(params["circle"])
	if params.has("level"):
		return {"circle": c, "level": int(params["level"])}
	return {"circle": c, "level": int(t["level"]) if int(t["circle"]) == c else highest_in(c)}


## Wynik zlecenia z powodu konca zycia; tylko zerwane nie daje Udzialow (LifeSystem.settle).
static func outcome(reason: StringName) -> String:
	if reason == REASON_CLOSED:
		return OUTCOME_COMPLETED
	return OUTCOME_ABANDONED if reason == REASON_ABANDONED else OUTCOME_FAILED


# --- rozliczenie --------------------------------------------------------------------------------------------------

## Rozliczenie zycia (GameAPI._settle): rekord poziomu, przy wygranej zamkniecie -> level_closed
## {circle, level, first}, circle_done {circle}. Uzupelnia summary: level, waves, waves_total, won, first_close,
## circle_done; level_unlocked i circle_unlocked zawsze 0 (nic nie jest blokowane – pola dla zgodnosci).
static func settle(summary: Dictionary) -> void:
	var c := Run.circle
	var lv := Run.level
	var reached := Run.chute.waves if Run.chute != null else 0
	var closed := Run.end_reason == REASON_CLOSED
	summary["level"] = lv
	summary["waves"] = reached
	summary["waves_total"] = Run.chute.waves_total() if Run.chute != null else waves(c, lv)
	summary["won"] = closed or bool(summary.get("won", false))
	summary["first_close"] = false
	summary["level_unlocked"] = 0
	summary["circle_done"] = is_done(c)
	summary["circle_unlocked"] = 0
	summary["new_best_wave"] = _record_best(c, lv, reached, DB.balance.ticks_to_s(Run.life_time_ticks))
	summary["new_best_time"] = false
	if not closed or not exists(c, lv):
		return
	summary["new_best_time"] = _record_time(c, lv, DB.balance.ticks_to_s(Run.life_time_ticks))
	Meta.wins += 1
	var first := not is_closed(c, lv)
	if first:
		Meta.levels_closed.append(key(c, lv))
	summary["first_close"] = first
	EventBus.emit(&"level_closed", {"circle": c, "level": lv, "first": first, "waves": reached,
		"time_s": DB.balance.ticks_to_s(Run.life_time_ticks)})
	if not first:
		return
	if is_done(c):
		summary["circle_done"] = true
		EventBus.emit(&"circle_done", {"circle": c})


## Rekord poziomu: wyzsza fala, przy remisie krotszy czas. true = nowy rekord.
static func _record_best(circle: int, level: int, wave: int, time_s: float) -> bool:
	if wave <= 0 or not exists(circle, level):
		return false
	var old: Dictionary = Meta.level_best.get(key(circle, level), {})
	var old_wave := int(old.get("wave", 0))
	if wave < old_wave or (wave == old_wave and time_s >= float(old.get("time_s", 0.0))):
		return false
	Meta.level_best[key(circle, level)] = {"wave": wave, "time_s": time_s}
	return true


## Najkrotszy czas zamkniecia poziomu (Meta.level_times). true = nowy rekord (takze pierwsze zamkniecie).
static func _record_time(circle: int, level: int, time_s: float) -> bool:
	var old := best_time(circle, level)
	if time_s <= 0.0 or (old > 0.0 and time_s >= old):
		return false
	Meta.level_times[key(circle, level)] = time_s
	return true


## Najlepszy czas zamkniecia [s]; 0 = poziom niezaliczony.
static func best_time(circle: int, level: int) -> float:
	return float(Meta.level_times.get(key(circle, level), 0.0))


## circle_seen: obrazek teczki Kregu zostal namalowany (raz na Krag, trwale) -> circle_seen {circle}.
static func mark_seen(circle: int) -> Dictionary:
	if is_circle(circle) and not Meta.circles_seen.has(circle):
		Meta.circles_seen.append(circle)
		Save.save_meta()
		EventBus.emit(&"circle_seen", {"circle": circle})
	return {"circle": circle}


## level_seen: druk poziomu zostal namalowany (raz na poziom, trwale) -> level_seen {circle, level}.
static func mark_level_seen(circle: int, level: int) -> Dictionary:
	if can_mark_level(circle, level):
		Meta.levels_seen.append(key(circle, level))
		Save.save_meta()
		EventBus.emit(&"level_seen", {"circle": circle, "level": level})
	return {"circle": circle, "level": level}


## Istniejacy poziom, jeszcze nieobejrzany.
static func can_mark_level(circle: int, level: int) -> bool:
	return exists(circle, level) and not Meta.levels_seen.has(key(circle, level))


# --- odczyt dla UI i botow ----------------------------------------------------------------------------------------

## snapshot.levels: {circle, level (domyslny wybor), circles: […], resume: {circle, level} | null}.
## circles[].unlocked zawsze true, levels[].unlock_why zawsze {} (nic nie jest blokowane – ksztalt dla UI teczek).
static func to_json() -> Dictionary:
	var t := target()
	var circles: Array = []
	for c in range(1, DB.circle_count() + 1):
		var list: Array = []
		for lv in range(1, level_count() + 1):
			var best: Variant = Meta.level_best.get(key(c, lv), null)
			list.append({"level": lv, "name_key": NAME_KEY_FMT % [c, lv], "desc_key": DESC_KEY_FMT % [c, lv],
				"state": state(c, lv), "unlock_why": {}, "sand_mult": sand_mult(lv),
				"waves": waves(c, lv), "best": (best as Dictionary).duplicate() if best is Dictionary else null,
				"best_time_s": best_time(c, lv), "seen": Meta.levels_seen.has(key(c, lv))})
		circles.append({"circle": c, "name_key": "UI_CIRCLE_TITLE_%d" % c, "art_id": "circle_art_%d" % c,
			"unlocked": true, "done": is_done(c), "seen": Meta.circles_seen.has(c),
			"levels": list})
	var info := Save.run_info()
	var resume: Variant = null
	if not info.is_empty():
		resume = {"circle": int(info["circle"]), "level": int(info["level"])}
	return {"circle": int(t["circle"]), "level": int(t["level"]), "circles": circles, "resume": resume}


## Bledy data/levels.json (DB.validate): poziomy 1..n, klucze tekstow zlecen (Krag × poziom),
## tempo > 0, fale kazdego Kregu, rosnace progi.
static func validate(keys: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for i in level_count():
		var d := level_def(i + 1)
		if d.is_empty():
			out.append("levels.json: brak poziomu %d" % (i + 1))
			continue
		for n in range(1, DB.circle_count() + 1):
			for k: String in [NAME_KEY_FMT % [n, i + 1], DESC_KEY_FMT % [n, i + 1]]:
				if not keys.has(k):
					out.append("LevelSystem: klucz '%s' nie istnieje w strings.csv" % k)
		if sand_mult(i + 1) <= 0.0:
			out.append("levels.json poziom %d: sand_mult musi byc > 0" % (i + 1))
	if level_count() == 0:
		out.append("levels.json: brak poziomow")
	var seen: Array[int] = []
	for c: Variant in DB.levels.get("circles", []):
		if not c is Dictionary:
			out.append("levels.json: wpis circles nie jest obiektem")
			continue
		seen.append(int((c as Dictionary).get("circle", 0)))
		if ((c as Dictionary).get("waves", []) as Array).size() != level_count():
			out.append("levels.json Krag %d: waves musi miec %d liczb" % [seen.back(), level_count()])
	for n in range(1, DB.circle_count() + 1):
		if seen.count(n) != 1:
			out.append("levels.json: Krag %d – oczekiwany jeden wpis (jest %d)" % [n, seen.count(n)])
	var prev := 0.0
	for p: Variant in DB.levels.get("shackle_wave_pcts", []):
		if float(p) <= prev or float(p) >= 1.0:
			out.append("levels.json: shackle_wave_pcts musza rosnac w (0, 1)")
			break
		prev = float(p)
	return out
