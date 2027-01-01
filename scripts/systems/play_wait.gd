# Czekanie na PLAY (autor 27.12.2026: przed kazda fala, takze zwykla, gracz sam klika start). Pole PhaseSystem.play.
# Fazy z ACTIONS (przygotowania, miedzy falami, przed horda, Sklep, spotkanie, oprozniona sala) nie maja limitu ani
#   wlasnego odliczania (autor 28.12.2026: jeden licznik, czas pietra) – koncza je tylko start_wave / start_horde /
#   leave_shop / leave_encounter / advance_room.
# Przejscie do nastepnego przystanku trasy (autor 30.12.2026) to osobna sprawa niz PLAY: ADVANCE, can_advance().
# Kiedy gra idzie dalej sama (autor 01.01.2027; dane: ui.auto_advance.stops, jeden wiersz na rodzaj spotkania): required –
#   bez wyboru nie ma wyjscia, wiec przystanek na pasku nie swieci (must_choose); after – po wyborze: auto = ekran po
#   ui.auto_advance.delay_s sam wola advance_action (moves_on), click = gracz klika pasek. Sklep, sala i odmowa oferty
#   firmy zawsze czekaja na klik (needs_click). To zasada dla ekranu: akcje i boty bez zmian, leave_encounter jest zawsze.
# phase.clock.runs_in_prep = false: zegar pietra wtedy stoi (pauza Hourglass.PAUSE_WAVE_READY; zakupy, budowa i automat
#   dzialaja, bo to nie nakladka, a Alembik i efekty na czas stoja razem z zegarem). true: zegar leci dalej, wiec
#   dlugie przygotowanie skraca czas na walke, a zero w przygotowaniu konczy zycie.
# Kazda zmiana (takze faza czekania -> inna faza czekania) -> play_wait_changed z polami to_json().
extends RefCounted

const KEY_RUNS := "phase.clock.runs_in_prep"
const AUTO_PATH := "ui.auto_advance."
const AFTER_AUTO := "auto"
const AFTER_CLICK := "click"
const KIND_WAVE := "wave"
const KIND_HORDE := "horde"
const KIND_BOSS := "boss"
const KIND_ROOM := "room"
## Akcja PLAY w fazie; poza nimi nie ma czego zaczac.
const ACTIONS := {
	PhaseSystem.PREP_START: PhaseSystem.ACTION_START_WAVE, PhaseSystem.BREAK: PhaseSystem.ACTION_START_WAVE,
	PhaseSystem.HORDE_READY: PhaseSystem.ACTION_START_HORDE, PhaseSystem.SHOP: PhaseSystem.ACTION_LEAVE_SHOP,
	PhaseSystem.CLEARED: PhaseSystem.ACTION_ADVANCE, PhaseSystem.ENCOUNTER: PhaseSystem.Encounter.ACTION_LEAVE,
}
## Akcja, ktora gracz przechodzi do nastepnego przystanku trasy; w innych fazach nie ma dokad isc.
const ADVANCE := {
	PhaseSystem.CLEARED: PhaseSystem.ACTION_ADVANCE, PhaseSystem.SHOP: PhaseSystem.ACTION_LEAVE_SHOP,
	PhaseSystem.EVENT: PhaseSystem.SideDeals.ACTION_DECLINE, PhaseSystem.ENCOUNTER: PhaseSystem.Encounter.ACTION_LEAVE,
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


## Akcja przejscia w tej fazie (&"" = nie ma).
func advance_action() -> StringName:
	return ADVANCE.get(Run.phase.phase, &"") if Run.is_alive else &""


## Czy przejscie jest TERAZ mozliwe, czyli czy advance_action stoi na liscie akcji (menu i Kajdany ja chowaja,
## umowa czekajaca na Rozporzadzenie ja wylacza).
func can_advance() -> bool:
	return advance_action() != &"" and not GameAPI.menu_open and not GameAPI.main_menu_open \
		and GameAPI.overlay() == Run.phase.overlay() and Run.phase.encounter.waiting() == ""


static func _rule(kind: String) -> Dictionary:
	return DB.balance.get_value(AUTO_PATH + "stops." + kind, {})


## Spotkanie czeka na obowiazkowy wybor: paskiem trasy sie z niego nie wychodzi.
func must_choose() -> bool:
	var met := Run.phase.encounter
	return Run.phase.phase == PhaseSystem.ENCOUNTER and met.result.is_empty() \
		and bool(_rule(met.kind).get("required", false))


## Wybor zapadl i nic wiecej nie ma tu do zrobienia: ekran sam przejdzie dalej (czy juz wolno: can_advance()).
func moves_on() -> bool:
	var met := Run.phase.encounter
	return Run.phase.phase == PhaseSystem.ENCOUNTER and not met.result.is_empty() \
		and str(_rule(met.kind).get("after", AFTER_CLICK)) == AFTER_AUTO


## Stad idzie sie dalej tylko klikiem w pasek trasy.
func needs_click() -> bool:
	return not must_choose() and not moves_on()


## {waiting, action (id akcji PLAY, "" = teraz nie ma), next}. next = {} bez akcji, inaczej {kind: wave | horde
## (mini-boss) | boss (glowny) | room (wyjscie ze Sklepu, ze spotkania albo z oproznionej sali),
## entry: wave | mini | main (wpis planu, ktory przyjdzie), wave (numer od 1), waves, count}. Z oproznionej sali na
## przystanek: entry = shop | event | choice | mystery | crystal | gift | wager, count 0.
func to_json() -> Dictionary:
	var p := Run.phase
	var action := String(ACTIONS.get(p.phase, &""))
	var at := p.wave_idx + int(p.phase == PhaseSystem.CLEARED)
	if action == "" or at >= p.plan.size():
		return {"waiting": held, "action": "", "next": {}}
	var row: Dictionary = PhaseSystem.Readout.entries(p)[at]
	var entry := str(row["kind"])
	var count := int(row["count"])
	var kind := KIND_WAVE
	if p.phase == PhaseSystem.CLEARED:
		kind = KIND_ROOM
		var to := str(PhaseSystem.Route.next_of(p.route_nodes()).get("kind", ""))
		if not PhaseSystem.Route.KINDS.values().has(to):
			entry = to
			count = 0
	elif p.phase == PhaseSystem.SHOP or p.phase == PhaseSystem.ENCOUNTER:
		kind = KIND_ROOM
	elif entry != PhaseSystem.KIND_WAVE:
		kind = KIND_BOSS if entry == String(PhaseSystem.BOSS_MAIN) else KIND_HORDE
	return {"waiting": held, "action": action, "next": {"kind": kind, "entry": entry, "wave": int(row["wave"]),
		"waves": p.plan.size(), "count": count}}


static func validate() -> Array[String]:
	var out: Array[String] = []
	if not DB.balance.get_value(KEY_RUNS, null) is bool:
		out.append("balance.json %s: true albo false" % KEY_RUNS)
	var delay := float(DB.balance.get_value(AUTO_PATH + "delay_s", 0.0))
	var skip := float(DB.balance.get_value(AUTO_PATH + "skip_after_s", -1.0))
	if delay <= 0.0 or skip < 0.0 or skip > delay:
		out.append("balance.json %sdelay_s > 0 i 0 <= skip_after_s <= delay_s" % AUTO_PATH)
	for kind in PhaseSystem.Route.ENCOUNTERS:
		var rule := _rule(kind)
		if not rule.get("required", null) is bool or not rule.get("after", "") in [AFTER_AUTO, AFTER_CLICK]:
			out.append("balance.json %sstops.%s: required true|false, after auto|click" % [AUTO_PATH, kind])
	return out
