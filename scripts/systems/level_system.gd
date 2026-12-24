# Poziomy trudnosci Kregow (decyzja autora 21.12.2026): 9 Kregow × 3 poziomy, dane data/levels.json (DB.levels).
# Wygrana poziomu = przejscie wszystkich fal (ChuteSystem.cleared → LifeSystem → end_life(REASON_CLOSED)).
# Poziom n otwiera n+1; nastepny Krag dopiero po zamknieciu WSZYSTKICH poziomow poprzedniego; zamkniete mozna
# powtarzac. Rozni je tylko tempo piasku (sand_mult – Hourglass.rate) i ewentualnie liczba fal.
# Stan trwaly: Meta.levels_closed ("krag:poziom"), Meta.level_best, Meta.last_circle / last_level. System bez wlasnego
# stanu i ticku (jak CharacterSystem). Nadpisania w pamieci: levels.waves.<k>.<p>, levels.sand_mult.<p>,
# levels.shackle_wave_pcts (balance.override).
class_name LevelSystem
extends RefCounted

const STATE_LOCKED := "locked"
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
const WHY_LOCKED_CIRCLE: StringName = &"circle_locked"
const WHY_LOCKED_LEVEL: StringName = &"level_locked"
const WHY_UNKNOWN: StringName = &"unknown_level"
const KEY_LEVEL_LOCK := "UI_LEVEL_UNLOCK_FMT"
const KEY_CIRCLE_LOCK := "UI_CIRCLE_UNLOCK_FMT"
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


# --- odblokowania -------------------------------------------------------------------------------------------------

static func key(circle: int, level: int) -> String:
	return "%d:%d" % [circle, level]


static func exists(circle: int, level: int) -> bool:
	return circle >= 1 and circle <= DB.circle_count() and level >= 1 and level <= level_count()


static func is_closed(circle: int, level: int) -> bool:
	return Meta.levels_closed.has(key(circle, level))


## Krag zrobiony w calosci (cala teczka): wszystkie poziomy zamkniete.
static func is_done(circle: int) -> bool:
	for lv in range(1, level_count() + 1):
		if not is_closed(circle, lv):
			return false
	return level_count() > 0


static func is_circle_unlocked(circle: int) -> bool:
	return circle == 1 or (circle > 1 and circle <= DB.circle_count() and is_done(circle - 1))


static func state(circle: int, level: int) -> String:
	if is_closed(circle, level):
		return STATE_CLOSED
	if is_circle_unlocked(circle) and (level == 1 or is_closed(circle, level - 1)):
		return STATE_OPEN
	return STATE_LOCKED


## {ok, why}: unknown_level / circle_locked / level_locked. free – bez blokady (symulacja).
static func can_play(circle: int, level: int, free: bool = false) -> Dictionary:
	if not exists(circle, level):
		return {"ok": false, "why": WHY_UNKNOWN}
	if free or state(circle, level) != STATE_LOCKED:
		return {"ok": true, "why": &""}
	return {"ok": false, "why": WHY_LOCKED_LEVEL if is_circle_unlocked(circle) else WHY_LOCKED_CIRCLE}


## Najwyzszy otwarty poziom Kregu (pierwszy niezamkniety; wszystko zamkniete – ostatni).
static func highest_in(circle: int) -> int:
	for lv in range(1, level_count() + 1):
		if not is_closed(circle, lv):
			return lv
	return maxi(1, level_count())


## Najwyzszy otwarty poziom gry: {circle, level}.
static func highest_open() -> Dictionary:
	var c := maxi(1, Meta.circle_unlocked)
	return {"circle": c, "level": highest_in(c)}


## Poziom nastepnego zycia bez parametrow: wymuszony (runner --circle/--level), ostatnio wybrany (gdy otwarty),
## inaczej najwyzszy otwarty.
static func target() -> Dictionary:
	if GameAPI.forced_circle > 0:
		return {"circle": GameAPI.forced_circle, "level": GameAPI.forced_level if GameAPI.forced_level > 0
			else highest_in(GameAPI.forced_circle)}
	if state(Meta.last_circle, Meta.last_level) != STATE_LOCKED and exists(Meta.last_circle, Meta.last_level):
		return {"circle": Meta.last_circle, "level": Meta.last_level}
	return highest_open()


## Uzupelnia brakujace pola {circle?, level?}: sam Krag -> ostatni poziom w tym Kregu albo najwyzszy otwarty.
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

## Rozliczenie zycia (GameAPI._settle): rekord poziomu, przy wygranej zamkniecie i odblokowania -> level_closed
## {circle, level, first}, level_unlocked {circle, level}, circle_done {circle}, circle_unlocked {circle}. Uzupelnia
## summary: level, waves, waves_total, won, first_close, level_unlocked, circle_done, circle_unlocked (0 = brak).
static func settle(summary: Dictionary) -> void:
	var c := Run.circle
	var lv := Run.level
	var reached := Run.chute.waves if Run.chute != null else 0
	var closed := Run.end_reason == REASON_CLOSED
	summary["level"] = lv
	summary["waves"] = reached
	summary["waves_total"] = waves(c, lv)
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
	var was_locked := lv < level_count() and state(c, lv + 1) == STATE_LOCKED
	if first:
		Meta.levels_closed.append(key(c, lv))
	summary["first_close"] = first
	EventBus.emit(&"level_closed", {"circle": c, "level": lv, "first": first, "waves": reached,
		"time_s": DB.balance.ticks_to_s(Run.life_time_ticks)})
	if not first:
		return
	if was_locked and state(c, lv + 1) != STATE_LOCKED:
		summary["level_unlocked"] = lv + 1
		EventBus.emit(&"level_unlocked", {"circle": c, "level": lv + 1})
	if is_done(c):
		summary["circle_done"] = true
		EventBus.emit(&"circle_done", {"circle": c})
		if c < DB.circle_count() and is_circle_unlocked(c + 1):
			summary["circle_unlocked"] = c + 1
			EventBus.emit(&"circle_unlocked", {"circle": c + 1})
	# Nastepne zycie domyslnie na nowo otwartym poziomie (powtorka zamknietego zostaje przy swoim).
	var nxt := highest_open()
	Meta.last_circle = int(nxt["circle"])
	Meta.last_level = int(nxt["level"])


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


## circle_seen: obrazek teczki otwartego Kregu zostal namalowany (raz na Krag, trwale) -> circle_seen {circle}.
static func mark_seen(circle: int) -> Dictionary:
	if is_circle_unlocked(circle) and not Meta.circles_seen.has(circle):
		Meta.circles_seen.append(circle)
		Save.save_meta()
		EventBus.emit(&"circle_seen", {"circle": circle})
	return {"circle": circle}


## level_seen: druk odblokowanego poziomu zostal namalowany (raz na poziom, trwale) -> level_seen {circle, level}.
static func mark_level_seen(circle: int, level: int) -> Dictionary:
	if can_mark_level(circle, level):
		Meta.levels_seen.append(key(circle, level))
		Save.save_meta()
		EventBus.emit(&"level_seen", {"circle": circle, "level": level})
	return {"circle": circle, "level": level}


## Poziom otwarty albo zamkniety, jeszcze nieobejrzany.
static func can_mark_level(circle: int, level: int) -> bool:
	return exists(circle, level) and state(circle, level) != STATE_LOCKED \
		and not Meta.levels_seen.has(key(circle, level))


# --- odczyt dla UI i botow ----------------------------------------------------------------------------------------

## Warunek odblokowania zablokowanego poziomu {key, args} – teksty w args to klucze tlumaczen; {} = nie zablokowany.
static func unlock_why(circle: int, level: int) -> Dictionary:
	if state(circle, level) != STATE_LOCKED:
		return {}
	if not is_circle_unlocked(circle):
		return {"key": KEY_CIRCLE_LOCK, "args": {"circle": "UI_CIRCLE_TITLE_%d" % (circle - 1), "n": circle - 1}}
	return {"key": KEY_LEVEL_LOCK, "args": {"level": NAME_KEY_FMT % [circle, level - 1]}}


## snapshot.levels: {circle, level (domyslny wybor), circles: […], resume: {circle, level} | null}.
static func to_json() -> Dictionary:
	var t := target()
	var circles: Array = []
	for c in range(1, DB.circle_count() + 1):
		var list: Array = []
		for lv in range(1, level_count() + 1):
			var best: Variant = Meta.level_best.get(key(c, lv), null)
			list.append({"level": lv, "name_key": NAME_KEY_FMT % [c, lv], "desc_key": DESC_KEY_FMT % [c, lv],
				"state": state(c, lv), "unlock_why": unlock_why(c, lv), "sand_mult": sand_mult(lv),
				"waves": waves(c, lv), "best": (best as Dictionary).duplicate() if best is Dictionary else null,
				"best_time_s": best_time(c, lv), "seen": Meta.levels_seen.has(key(c, lv))})
		circles.append({"circle": c, "name_key": "UI_CIRCLE_TITLE_%d" % c, "art_id": "circle_art_%d" % c,
			"unlocked": is_circle_unlocked(c), "done": is_done(c), "seen": Meta.circles_seen.has(c),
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
