# Czekanie na PLAY (autor 27.12.2026: przed kazda fala, takze zwykla, gracz sam klika start). Pole PhaseSystem.play.
# W fazach phase.wait_phases (przygotowania, przerwa, przed horda, Sklep) zegar pietra stoi: pauza
#   Hourglass.PAUSE_WAVE_READY, bez limitu, az do start_wave / start_horde / leave_shop. Zakupy, budowa i automat
#   dzialaja (to nie nakladka); Alembik i efekty na czas stoja razem z zegarem.
# phase.wait_for_play = false: jak dawniej – zegar leci w przygotowaniach, a przerwa po zwyklej fali ma losowany limit.
# Kazda zmiana (takze faza czekania -> inna faza czekania) -> play_wait_changed z polami to_json().
extends RefCounted

const KIND_WAVE := "wave"
const KIND_HORDE := "horde"
const KIND_BOSS := "boss"
const KIND_ROOM := "room"
## Akcja PLAY w fazie; poza nimi nie ma czego zaczac.
const ACTIONS := {
	PhaseSystem.PREP_START: PhaseSystem.ACTION_START_WAVE, PhaseSystem.BREAK: PhaseSystem.ACTION_START_WAVE,
	PhaseSystem.HORDE_READY: PhaseSystem.ACTION_START_HORDE, PhaseSystem.SHOP: PhaseSystem.ACTION_LEAVE_SHOP,
}

## Gra czeka na PLAY (pauza PAUSE_WAVE_READY jest na stosie).
var held: bool = false


## Czy w tej fazie gra czeka na gracza ze stojacym zegarem.
static func wants(phase: StringName) -> bool:
	return bool(DB.balance.get_value("phase.wait_for_play", false)) \
		and (DB.balance.get_value("phase.wait_phases", []) as Array).has(String(phase))


## PhaseSystem po kazdej zmianie fazy (i po wczytaniu). true = stan czekania sie zmienil albo trwa w nowej fazie.
func sync(phase: StringName) -> bool:
	var was := held
	held = wants(phase)
	var on_stack := Hourglass.is_paused_by(Hourglass.PAUSE_WAVE_READY)
	if held and not on_stack:
		Hourglass.push_pause(Hourglass.PAUSE_WAVE_READY)
	elif on_stack and not held:
		Hourglass.pop_pause(Hourglass.PAUSE_WAVE_READY)
	return was or held


## Koniec zycia: zdejmuje pauze bez zdarzenia.
func cancel() -> void:
	held = false
	if Hourglass.is_paused_by(Hourglass.PAUSE_WAVE_READY):
		Hourglass.pop_pause(Hourglass.PAUSE_WAVE_READY)


## {waiting, action (id akcji PLAY, "" = teraz nie ma), next}. next = {} bez akcji, inaczej {kind: wave | horde
## (mini-boss) | boss (glowny) | room (wyjscie ze Sklepu), entry: wave | mini | main (wpis planu, ktory przyjdzie),
## wave (numer od 1), waves, count}.
func to_json() -> Dictionary:
	var p := Run.phase
	var action := String(ACTIONS.get(p.phase, &""))
	if action == "" or p.wave_idx >= p.plan.size():
		return {"waiting": held, "action": "", "next": {}}
	var row: Dictionary = PhaseSystem.Readout.entries(p)[p.wave_idx]
	var entry := str(row["kind"])
	var kind := KIND_WAVE
	if p.phase == PhaseSystem.SHOP:
		kind = KIND_ROOM
	elif entry != PhaseSystem.KIND_WAVE:
		kind = KIND_BOSS if entry == String(PhaseSystem.BOSS_MAIN) else KIND_HORDE
	return {"waiting": held, "action": action, "next": {"kind": kind, "entry": entry, "wave": int(row["wave"]),
		"waves": p.plan.size(), "count": int(row["count"])}}


static func validate() -> Array[String]:
	var out: Array[String] = []
	for v: Variant in DB.balance.get_value("phase.wait_phases", []):
		if not ACTIONS.has(StringName(str(v))):
			out.append("balance.json phase.wait_phases: '%s' – faza bez akcji startu" % v)
	return out
