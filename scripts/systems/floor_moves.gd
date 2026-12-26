# Przejscia miedzy salami i pietrami (25.12.2026; pole PhaseSystem.moves). Sala = wpis planu pietra (uklad ten sam):
#   room_transition – po oczyszczonym wpisie, gdy na tym samym pietrze czeka nastepny; floor_transition – po zejsciu.
# Logika podaje tylko punkt i czas, obraz robi UI. Kierunek drzwi z listy phase.transitions.room_dirs (bez Rng – nie
# rusza losow gry). Co dzieje sie z pulapkami przy zmianie pietra – nie tutaj.
# Przejscie z pauses_sand trzyma pauze Hourglass.PAUSE_TRANSITION: odlicza sie samo w tickach (takze bez ekranu), konczy
# je tez skip_transition albo start fali. Bez pauses_sand (sala) to samo zdarzenie, bez stanu i bez wplywu na gre.
extends RefCounted

const ACTION_SKIP: StringName = &"skip_transition"
const ROOM: StringName = &"room"
const FLOOR: StringName = &"floor"
const DIRS: Array[String] = ["left", "right", "up", "down"]
## Obraz zejscia (phase.transitions.floor_style): plansza tytulowa (floor_title_seconds) albo winda (floor.seconds).
const STYLE_TITLE := "title"
const STYLES: Array[String] = [STYLE_TITLE, "lift"]
const NAME_KEY_FMT := "UI_CIRCLE_TITLE_%d"  # bez nazw pieter w danych: nazwa Kregu

## Rodzaj przejscia, ktore trzyma piasek (&"" = zadne) i jego reszta.
var kind: StringName = &""
var left_ticks: int = 0


func holds() -> bool:
	return kind != &""


## Odliczanie; menu pauzy zatrzymuje takze przejscie.
func tick() -> void:
	if not holds() or Hourglass.is_paused_by(GameAPI.PAUSE_MENU):
		return
	left_ticks -= 1
	if left_ticks <= 0:
		finish(false)


## Sala `from` -> `to` (numery od 1) na pietrze `depth`.
func enter_room(from: int, to: int, depth: int, rooms: int) -> void:
	_begin(ROOM)
	EventBus.emit(&"room_transition", {"from": from, "to": to, "dir": room_dir(depth, from), "depth": depth,
		"room": to, "rooms": rooms, "seconds": seconds(ROOM), "pauses": holds()})


## Zejscie; wolane przed zmiana stanu pietra (po floor_descended, przed floor_entered).
func enter_floor(from_depth: int, to_depth: int) -> void:
	_begin(FLOOR)
	EventBus.emit(&"floor_transition", {"from_depth": from_depth, "to_depth": to_depth,
		"name": name_key(to_depth), "seconds": seconds(FLOOR), "pauses": holds()})


## Koniec przejscia, ktore trzyma piasek (czas minal, gracz pominal albo ruszyl fale).
func finish(skipped: bool) -> void:
	if not holds():
		return
	var ended := kind
	var left := left_s()
	cancel()
	EventBus.emit(&"transition_ended", {"kind": String(ended), "skipped": skipped, "left_s": left})


## Zdejmuje pauze bez zdarzenia (koniec zycia).
func cancel() -> void:
	kind = &""
	left_ticks = 0
	if Hourglass.is_paused_by(Hourglass.PAUSE_TRANSITION):
		Hourglass.pop_pause(Hourglass.PAUSE_TRANSITION)


func left_s() -> float:
	return DB.balance.ticks_to_s(left_ticks)


func to_json() -> Dictionary:
	return {"kind": String(kind), "left_s": left_s()}


## Klucz nazwy pietra (data/floors.json): ostatnie pietro zycia ma zawsze bottom_name_key, glebiej niz lista = ostatnia
## nazwa z listy.
static func name_key(depth: int) -> String:
	var bottom := str(DB.floors.get("bottom_name_key", ""))
	if bottom != "" and depth >= int(DB.balance.get_value("phase.depths", 1)):
		return bottom
	var keys: Array = DB.floors.get("name_keys", [])
	return NAME_KEY_FMT % Run.circle if keys.is_empty() else str(keys[clampi(depth - 1, 0, keys.size() - 1)])


static func floor_style() -> String:
	return str(DB.balance.get_value("phase.transitions.floor_style", STYLE_TITLE))


static func seconds(of: StringName) -> float:
	if of == FLOOR and floor_style() == STYLE_TITLE:
		return float(DB.balance.get_value("phase.transitions.floor_title_seconds", 0.0))
	return float(DB.balance.get_value("phase.transitions.%s.seconds" % of, 0.0))


## Drzwi, ktorymi wychodzi sie z sali `from` (kolejno z listy, kazde pietro zaczyna o jedno dalej).
static func room_dir(depth: int, from: int) -> String:
	var dirs: Array = DB.balance.get_value("phase.transitions.room_dirs", [])
	return str(dirs[(depth + from) % dirs.size()]) if not dirs.is_empty() else DIRS[0]


static func validate() -> Array[String]:
	var out: Array[String] = []
	for k: StringName in [ROOM, FLOOR]:
		if seconds(k) <= 0.0:
			out.append("balance.json phase.transitions.%s.seconds musi byc > 0" % k)
	for key: Variant in (DB.floors.get("name_keys", []) as Array) + [DB.floors.get("bottom_name_key", "")]:
		if not key is String or str(key) == "":
			out.append("floors.json name_keys / bottom_name_key: pusty klucz nazwy pietra")
	if not STYLES.has(floor_style()):
		out.append("balance.json phase.transitions.floor_style: '%s' – title | lift" % floor_style())
	var dirs: Variant = DB.balance.get_value("phase.transitions.room_dirs", null)
	if not dirs is Array or (dirs as Array).is_empty():
		out.append("balance.json phase.transitions.room_dirs: pusta lista")
		return out
	for d: Variant in dirs:
		if not DIRS.has(str(d)):
			out.append("balance.json phase.transitions.room_dirs: '%s' – left | right | up | down" % str(d))
	return out


func _begin(what: StringName) -> void:
	cancel()
	if not bool(DB.balance.get_value("phase.transitions.%s.pauses_sand" % what, false)):
		return
	kind = what
	left_ticks = DB.balance.s_to_ticks(seconds(what))
	Hourglass.push_pause(Hourglass.PAUSE_TRANSITION)
