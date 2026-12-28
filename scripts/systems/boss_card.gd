# Karta bossa pietra (26.12.2026; pole PhaseSystem.card): malowana plansza przed wejsciem do ostatniej sali pietra.
# Kolejnosc: boss_card (faza PhaseSystem.BOSS_CARD, piasek stoi – Hourglass.PAUSE_BOSS_CARD) -> boss_card_ended ->
#   room_transition -> HORDE_READY (przygotowania bez limitu fazy, zegar pietra leci) -> start_horde.
# Konczy ja akcja boss_card_done albo sama logika po phase.boss_card.seconds (takze bez ekranu). Obraz robi UI.
# Karta stoi tylko przed wejsciem do sali: pietro z jednym wpisem (testy) jej nie ma.
extends RefCounted

const ACTION_DONE: StringName = &"boss_card_done"
const BossPool := preload("res://scripts/systems/boss_pool.gd")

## Rodzaj bossa na karcie: mini | main (&"" = karty nie ma) i reszta jej czasu.
var boss: StringName = &""
## Kto to (id z data/bosses.json).
var boss_def: String = ""
var left_ticks: int = 0


## Czy boss `kind` konczacy pietro ma karte.
static func shows(kind: StringName) -> bool:
	return bool(DB.balance.get_value("phase.boss_card.enabled", false)) \
		and (DB.balance.get_value("phase.boss_card.bosses", []) as Array).has(String(kind))


static func seconds() -> float:
	return float(DB.balance.get_value("phase.boss_card.seconds", 0.0))


func active() -> bool:
	return boss != &""


func open(kind: StringName, def: String, depth: int, wave: int, waves: int) -> void:
	boss = kind
	boss_def = def
	left_ticks = DB.balance.s_to_ticks(seconds())
	Hourglass.push_pause(Hourglass.PAUSE_BOSS_CARD)
	EventBus.emit(&"boss_card", info().merged({"boss": String(boss), "depth": depth, "name": name_key(), "wave": wave,
		"waves": waves, "seconds": seconds()}))


## Odliczanie (true = czas minal); menu pauzy i wybor Kajdan je zatrzymuja.
func tick() -> bool:
	if Hourglass.is_paused_by(GameAPI.PAUSE_MENU) or Hourglass.is_paused_by(YearsSystem.OVERLAY_PICK):
		return false
	left_ticks -= 1
	return left_ticks <= 0


func finish(skipped: bool, depth: int) -> void:
	var p := {"boss": String(boss), "id": boss_def, "depth": depth, "skipped": skipped, "left_s": left_s()}
	cancel()
	EventBus.emit(&"boss_card_ended", p)


## Zdejmuje karte i pauze bez zdarzenia (koniec zycia).
func cancel() -> void:
	boss = &""
	boss_def = ""
	left_ticks = 0
	if Hourglass.is_paused_by(Hourglass.PAUSE_BOSS_CARD):
		Hourglass.pop_pause(Hourglass.PAUSE_BOSS_CARD)


## Tozsamosc bossa z karty (BossPool.info); zapis sprzed puli bossow ma sam rodzaj.
func info() -> Dictionary:
	return BossPool.info(boss_def if boss_def != "" else String(boss))


func name_key() -> String:
	return str(info()["name_key"])


func left_s() -> float:
	return DB.balance.ticks_to_s(maxi(0, left_ticks))


func to_json() -> Dictionary:
	return info().merged({"active": active(), "boss": String(boss), "name": name_key(), "left_s": left_s()})


static func validate() -> Array[String]:
	var out: Array[String] = []
	if seconds() <= 0.0:
		out.append("balance.json phase.boss_card.seconds musi byc > 0")
	var list: Variant = DB.balance.get_value("phase.boss_card.bosses", null)
	if not list is Array:
		return out + (["balance.json phase.boss_card.bosses: brak listy"] as Array[String])
	for k: Variant in list:
		if not [String(PhaseSystem.BOSS_MINI), String(PhaseSystem.BOSS_MAIN)].has(str(k)):
			out.append("balance.json phase.boss_card.bosses: '%s' – mini | main" % str(k))
	return out
