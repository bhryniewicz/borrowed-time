# Goraca seria automatu (decyzja autora 23.12.2026: wydarzenie tylko dla Hazardzisty). Wlacza ja flaga
# reels_hot_streak (stats.json), ktora naklada cecha postaci (CharacterDef.traits, efekt flag_set) – system nie zna id
# postaci. Zasady (zwykle spiny; spin bonusowy, respin i Va banque serii nie ruszaja):
#  - wins_to_start wygranych spinow pod rzad (ReelSystem.streak) -> seria na stopniu 1; ten spin placi zwyczajnie;
#  - kazdy nastepny wygrany spin placi × mult() biezacego stopnia, potem stopien +1 (mnoznik rosnie do mult_max);
#  - pierwszy pusty spin konczy serie.
# Mnoznik obejmuje tylko waluty z listy res i liczy sie od bazy linii (premie sie dodaja, nie mnoza).
# Bez losowania. Stan = pole ReelSystem.hot (zapis zycia: SaveCodec; stary zapis bez pola = brak serii).
# Zdarzenia: reels_hot_started / _stepped / _ended (po reels_spun i wyplacie). Liczby: reels.hot_streak.* (ROBOCZE).
class_name ReelHotStreak
extends RefCounted

const FLAG: StringName = &"reels_hot_streak"
const REASON_EMPTY := "empty_spin"
## Zmiana stanu na spinie (reels_spun.hot_streak.change; "" = bez zmian).
const CHANGE_STARTED := "started"
const CHANGE_STEPPED := "stepped"
const CHANGE_ENDED := "ended"

## Stopien serii (0 = brak serii).
var level: int = 0
## Wygrane spiny z premia i doliczone kwoty w biezacej serii.
var series_wins: int = 0
var series_extra: Dictionary = {}


static func _num(key: String) -> float:
	return float(DB.balance.get_value("reels.hot_streak." + key, 0.0))


## Ile wygranych pod rzad wlacza serie (0 = seria wylaczona).
static func wins_needed() -> int:
	return maxi(0, int(_num("wins_to_start")))


## Czy biezace zycie ma gorace serie (flaga z cechy postaci i liczby w danych).
static func available() -> bool:
	return Run.is_alive and Run.effects != null and wins_needed() > 0 and Run.effects.has_flag(FLAG)


## Mnoznik wyplaty stopnia `lvl` (1.0 bez serii).
static func mult_at(lvl: int) -> float:
	if lvl <= 0:
		return 1.0
	return maxf(1.0, minf(_num("mult_start") + _num("mult_step") * float(lvl - 1), _num("mult_max")))


## Najwyzszy stopien: pierwszy, na ktorym mnoznik osiaga mult_max.
static func max_level() -> int:
	var step := _num("mult_step")
	if step <= 0.0:
		return 1
	return 1 + maxi(0, ceili((_num("mult_max") - _num("mult_start")) / step))


## Mnoznik nastepnej wygranej.
func mult() -> float:
	return mult_at(level)


## Zwykly spin: base = suma wyplat linii bez premii, won = byla wygrana, wins_in_row = ReelSystem.streak po spinie.
## Zmienia stan i zwraca reels_spun.hot_streak ({} – postac bez serii): {mult (na tym spinie), extra: {waluta: kwota
## do doliczenia}, change, level, next_mult; przy ended: wins, total_extra}.
func on_spin(base: Dictionary, won: bool, wins_in_row: int) -> Dictionary:
	if not available():
		return {}
	var paid_mult := mult() if won else 1.0
	var extra := _extra(base, paid_mult)
	var out := {"mult": paid_mult, "extra": extra, "change": ""}
	if level > 0 and won:
		series_wins += 1
		for k: String in extra:
			series_extra[k] = series_extra.get(k, 0) + extra[k]
		if level < max_level():
			level += 1
			out["change"] = CHANGE_STEPPED
	elif level > 0:
		out["change"] = CHANGE_ENDED
		out["wins"] = series_wins
		out["total_extra"] = series_extra.duplicate()
		level = 0
	elif won and wins_in_row >= wins_needed():
		level = 1
		series_wins = 0
		series_extra = {}
		out["change"] = CHANGE_STARTED
	out["level"] = level
	out["next_mult"] = mult()
	return out


static func _extra(base: Dictionary, m: float) -> Dictionary:
	var out := {}
	var list: Variant = DB.balance.get_value("reels.hot_streak.res", [])
	if m <= 1.0 or not list is Array:
		return out
	for r: Variant in list:
		var res := str(r)
		var add := float(base.get(res, 0)) * (m - 1.0)
		if add > 0.0:
			out[res] = add if res == ReelSystem.RES_SAND else roundi(add)
	return out


## Zdarzenie zmiany z on_spin (wolane po reels_spun i wyplacie).
func announce(change: Dictionary) -> void:
	match str(change.get("change", "")):
		CHANGE_STARTED:
			EventBus.emit(&"reels_hot_started", {"level": level, "mult": mult(), "max_level": max_level(),
				"wins": wins_needed()})
		CHANGE_STEPPED:
			EventBus.emit(&"reels_hot_stepped", {"level": level, "prev": level - 1, "mult": mult(),
				"max_level": max_level(), "at_max": level >= max_level()})
		CHANGE_ENDED:
			EventBus.emit(&"reels_hot_ended", {"reason": REASON_EMPTY, "wins": change["wins"],
				"extra": change["total_extra"]})


## Snapshot reels.hot_streak (typy JSON); wins_in_row = ReelSystem.streak.
func to_json(wins_in_row: int) -> Dictionary:
	var on := available()
	return {
		"available": on, "active": on and level > 0, "level": level, "max_level": max_level() if on else 0,
		"mult": mult(), "wins": mini(wins_in_row, wins_needed()) if on else 0, "wins_needed": wins_needed() if on else 0,
		"series_wins": series_wins, "series_extra": series_extra.duplicate(),
	}
