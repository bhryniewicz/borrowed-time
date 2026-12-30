# Start zegara pietra (autor 27.12.2026: czas rusza dopiero na ekranie gry; pole PhaseSystem.clock). Od wejscia na
# KAZDE pietro piasek trzyma pauza Hourglass.PAUSE_CLOCK_START – pod pieczatka i plansza pietra.
# Gdy nic juz nie zaslania sali (poza nia stoi najwyzej pauza samouczka: jego punkty trzymaja piasek az do startu fali,
#   wiec czas pokazuje sie przed telefonem) -> floor_clock_ready {depth, time_s, seconds}: UI pokazuje czas
#   na srodku i wrzuca go do licznika, a na koniec wola akcje start_floor_clock -> floor_clock_started.
# Bezpiecznik: UI milczy przez seconds + guard_seconds (ui.clock_start) – zegar rusza sam; start fali tez go puszcza.
# Tylko z ekranem (GameAPI.clock_ui, ustawia main.gd): boty, testy i symulacja nie maja tej pauzy ani zdarzen.
extends RefCounted

const ACTION_START: StringName = &"start_floor_clock"
const BY_UI := "ui"
const BY_TIMEOUT := "timeout"
const BY_WAVE := "wave"
## Pauzy, przy ktorych sala jest odslonieta.
const WITH: Array[StringName] = [Hourglass.PAUSE_CLOCK_START, Hourglass.PAUSE_TUTORIAL,
	Hourglass.PAUSE_WAVE_READY]

## Pauza trwa; ready = floor_clock_ready juz poszlo, left_ticks = reszta bezpiecznika.
var held: bool = false
var ready: bool = false
var left_ticks: int = 0


static func seconds() -> float:
	return float(DB.balance.get_value("ui.clock_start.seconds", 0.0))


static func guard_s() -> float:
	return float(DB.balance.get_value("ui.clock_start.guard_seconds", 0.0))


## Czas startowy pietra w gore do pelnych phase.clock.round_start_to_s (autor 28.12.2026: 9:53 -> 10:00; 0 = bez).
static func round_start(ticks: int) -> int:
	var step := DB.balance.s_to_ticks(float(DB.balance.get_value("phase.clock.round_start_to_s", 0.0)))
	return ceili(float(ticks) / step) * step if step > 0 else ticks


## Czas startowy krotszy o `seconds_off` sekund, juz po zaokragleniu – licznik pokazuje dokladnie tyle mniej.
static func cut(ticks: int, seconds_off: int) -> int:
	return maxi(1, ticks - DB.balance.s_to_ticks(seconds_off))


func holds() -> bool:
	return held


## Wejscie na pietro, przed floor_entered.
func begin() -> void:
	cancel()
	if not GameAPI.clock_ui or not bool(DB.balance.get_value("ui.clock_start.enabled", false)):
		return
	held = true
	Hourglass.push_pause(Hourglass.PAUSE_CLOCK_START)


## Plansza, menu i kazda inna pauza zatrzymuje takze bezpiecznik; samouczek nie (WITH).
func tick() -> void:
	if not GameAPI.clock_ui:  # zapis z ekranu wczytany bez niego
		cancel()
		return
	if Hourglass.pause_reasons().any(func(r: StringName) -> bool: return not WITH.has(r)):
		return
	if not ready:
		ready = true
		left_ticks = DB.balance.s_to_ticks(seconds() + guard_s())
		EventBus.emit(&"floor_clock_ready", {"depth": Run.phase.depth, "time_s": Hourglass.sand_s(),
			"seconds": seconds()})
		return
	left_ticks -= 1
	if left_ticks <= 0:
		finish(BY_TIMEOUT)


func finish(by: String) -> void:
	if not held:
		return
	cancel()
	EventBus.emit(&"floor_clock_started", {"depth": Run.phase.depth, "time_s": Hourglass.sand_s(), "by": by})


## Zdejmuje pauze bez zdarzenia (koniec zycia).
func cancel() -> void:
	held = false
	ready = false
	left_ticks = 0
	if Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START):
		Hourglass.pop_pause(Hourglass.PAUSE_CLOCK_START)


## SaveCodec: po wczytaniu floor_clock_ready idzie jeszcze raz, zeby UI zagralo animacje od nowa.
func after_load() -> void:
	ready = false
	left_ticks = 0


func to_json() -> Dictionary:
	return {"held": held, "ready": ready, "time_s": Hourglass.sand_s() if held else 0.0, "seconds": seconds()}


static func validate() -> Array[String]:
	var out: Array[String] = []
	if seconds() <= 0.0:
		out.append("balance.json ui.clock_start.seconds musi byc > 0")
	if guard_s() <= 0.0:
		out.append("balance.json ui.clock_start.guard_seconds musi byc > 0")
	if float(DB.balance.get_value("phase.clock.round_start_to_s", 0.0)) < 0.0:
		out.append("balance.json phase.clock.round_start_to_s musi byc >= 0")
	return out
