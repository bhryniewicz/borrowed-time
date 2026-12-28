# Czekanie na PLAY (autor 27.12.2026: przed kazda fala, takze zwykla, gracz sam klika start). Pole PhaseSystem.play.
# Fazy z ACTIONS (przygotowania, miedzy falami, przed horda, Sklep) nie maja limitu ani wlasnego odliczania (autor
#   28.12.2026: jeden licznik, czas pietra) – koncza je tylko start_wave / start_horde / leave_shop.
# phase.clock.runs_in_prep = false: zegar pietra wtedy stoi (pauza Hourglass.PAUSE_WAVE_READY; zakupy, budowa i automat
#   dzialaja, bo to nie nakladka, a Alembik i efekty na czas stoja razem z zegarem). true: zegar leci dalej, wiec
#   dlugie przygotowanie skraca czas na walke, a zero w przygotowaniu konczy zycie.
# Kazda zmiana (takze faza czekania -> inna faza czekania) -> play_wait_changed z polami to_json().
extends RefCounted

const KEY_RUNS := "phase.clock.runs_in_prep"
const KIND_WAVE := "wave"
const KIND_HORDE := "horde"
const KIND_BOSS := "boss"
const KIND_ROOM := "room"
## Akcja PLAY w fazie; poza nimi nie ma czego zaczac.
const ACTIONS := {
	PhaseSystem.PREP_START: PhaseSystem.ACTION_START_WAVE, PhaseSystem.BREAK: PhaseSystem.ACTION_START_WAVE,
	PhaseSystem.HORDE_READY: PhaseSystem.ACTION_START_HORDE, PhaseSystem.SHOP: PhaseSystem.ACTION_LEAVE_SHOP,
}

## Gra czeka na PLAY (zegar pietra moze przy tym leciec: clock_runs()).
var held: bool = false


## Czy zegar pietra leci, gdy gra czeka na PLAY.
static func clock_runs() -> bool:
	return bool(DB.balance.get_value(KEY_RUNS, false))


## PhaseSystem po kazdej zmianie fazy (i po wczytaniu). true = stan czekania sie zmienil albo trwa w nowej fazie.
func sync(phase: StringName) -> bool:
	var was := held
	held = ACTIONS.has(phase)
	var stands := held and not clock_runs()
	var on_stack := Hourglass.is_paused_by(Hourglass.PAUSE_WAVE_READY)
	if stands and not on_stack:
		Hourglass.push_pause(Hourglass.PAUSE_WAVE_READY)
	elif on_stack and not stands:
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
	if not DB.balance.get_value(KEY_RUNS, null) is bool:
		out.append("balance.json %s: true albo false" % KEY_RUNS)
	return out
