# Stan biezacego zycia + instancje systemow (RefCounted) wolane w stalej kolejnosci z tick().
# Czas tylko w tickach (TICK = DB.balance.tick_seconds). Zadnych wezlow, _process, Timer, Time (wym. 1, 2).
# Kolejnosc ticku: Hourglass -> Years -> Chute -> Machine -> Resolve -> Survivor -> Helper -> Backroom
#   -> Counter -> Envelope -> Schematic -> Demon -> Tutorial -> Life (docs/mechaniki/ARCHITEKTURA.md §Tick).
#   M2: Hourglass (osobno, pierwszy) -> effects -> chute -> machines (-> resolve) -> survivors -> streak
#   M6: survivors (karty, Chor, Alembik) -> helpers (pomocnicy) przed streak.
#   M7: years_sys (strumienie lat) zaraz po effects (Hourglass -> Years -> Chute); trophies (bez timerow) po helpers.
#   -> trough (P-100 A: Koryto, wylaczone domyslnie) -> backroom (M4: produkcja Zlomowiska)
#   -> counter (M4: odnowienie oferty) -> envelopes (M8: Drobny Druk)
#   -> schematics -> demon -> tutorial -> life. HandSystem (M8) i UpgradeTreeSystem (M10) nie tickuja (Run.hand,
#   Run.upgrades).
#   victims/floor/resolve/profile nie tickuja (wolane przez chute/machines).
#   Pauza (Hourglass.is_paused()) zatrzymuje systemy z runs_in_pause() == false; Demon i Tutorial tickuja dalej
#   (dymki znikaja, samouczek nie czeka). tick_count plynie zawsze, life_time_ticks tylko poza pauza.
# Zmiany stanu tylko przez GameAPI i systemy. Specyfikacja: docs/mechaniki/API.md §Run.
# M12 (D29): zapis zycia w toku – Save.run_to_dict() koduje pola Run, Hourglass i kazdego systemu (SaveCodec);
#   Save.on_tick() na koncu ticku liczy autosave.
extends Node

## Z10: zrodlo piasku za Krew (sand_added.source).
const SOURCE_BLOOD_TO_SAND: StringName = &"blood_to_sand"

var tick_count: int = 0
## Piasek w tickach – zmienia tylko Hourglass (add_sand/remove_sand/tick).
var sand_ticks: int = 0
## Czas zycia bez pauz (plynie tez przy Zatrzymanej Klepsydrze) – fale, wycena, efekty na czas.
var life_time_ticks: int = 0
var run_seed: int = 0
## Numer zycia (Meta.lives_played + 1 w chwili startu).
var life_index: int = 0
var is_alive: bool = false
var character: StringName = Meta.DEFAULT_CHARACTER
var circle: int = 1
## Powod konca zycia (pusty, gdy trwa).
var end_reason: StringName = &""
## Zasoby zycia (M1: zera; rosna od M2+).
var blood: int = 0
var souls: int = 0
var scrap: int = 0
var slots_total: int = 0
var slots_used: int = 0
## Zapas krysztalow: id -> liczba (M4). crystals_machines_only – osobny zapas tylko do Maszyn (Quartz Seed, S4).
var crystals: Dictionary = {}
var crystals_machines_only: Dictionary = {}
var keys: int = 0
var kills: int = 0
var spared: int = 0
## Lup zarobiony w zyciu (Waga, metryki) – tylko przychody, bez wydatkow.
var blood_total_earned: int = 0
var souls_total_earned: int = 0
## Z10 (feedback 14.11.2026): Krew zebrana od ostatniej zamiany na piasek (stat blood_to_sand_s).
var blood_sand_acc: int = 0
## Chor: czlonkowie na miejscach zwyklych (M6 – SurvivorSystem) i Trofea czekajace na tace (M7).
var choir_count: int = 0
## Trofea z zabojstw w tym zyciu (M2 licznik; M7: taca i Haki – Run.trophies).
var trophies_pending: int = 0
## M7: Lata; M9: Prog, Kajdany, Scena (YearsSystem). years_peak – najwyzszy stan w zyciu (progi i Scena od peak).
## Darmowe Koperty z Talii (M7/M8).
var years: float = 0.0
var years_peak: float = 0.0
var free_envelopes: int = 0
## Otwarte ekrany decyzji (stos id, np. [&"build"]) – akcje open_build / close_screen. Pauza: Hourglass.
var screens: Array[StringName] = []
## Systemy RefCounted z metoda tick(ticks: int); kolejnosc listy = kolejnosc ticku.
var systems: Array = []
var effects: EffectSystem = null
var demon: DemonSystem = null
var tutorial: TutorialSystem = null
var life: LifeSystem = null
var floor_sys: FloorSystem = null
var victims: VictimSystem = null
var chute: ChuteSystem = null
var streak: StreakSystem = null
var profile: RunProfile = null
var survivors: SurvivorSystem = null
## M6: pomocnicy (Kat, Spowiednik).
var helpers: HelperSystem = null
var resolve: ResolveSystem = null
var machines: MachineSystem = null
## M4: Zaplecze (pomieszczenia, klucze, Kaplica) i Lada Demona.
var backroom: BackroomSystem = null
var counter: CounterSystem = null
## M5: Stol kreslarski (schematy, cele, oferta demona).
var schematics: SchematicSystem = null
## M7: Lata (licznik, strumienie Naznaczonych) i Trofea (taca, Haki, Piec).
var years_sys: YearsSystem = null
var trophies: TrophySystem = null
## M8: Koperty i Karty Losu, Reka.
var envelopes: EnvelopeSystem = null
var hand: HandSystem = null
## M10: drzewko Maszyny (na to zycie, za piasek; nie tickuje – poza systems).
var upgrades: UpgradeTreeSystem = null
## Z24 (D225): Danina demona (demon_tribute).
var tribute: TributeSystem = null
## P-100 A: Koryto (trough.enabled, domyslnie wylaczone).
var trough: TroughSystem = null
## Automat 3×3 w prawym panelu (pull_lever; nie tickuje – poza systems, bez wplywu na gre).
var reels: ReelSystem = null


## Zeruje stan zycia i buduje systemy. opts: seed, life_index, character, circle, demon_carry (dymki z poprzedniego).
func start(opts: Dictionary = {}) -> void:
	dispose_systems()
	tick_count = 0
	sand_ticks = 0
	life_time_ticks = 0
	blood = 0
	souls = 0
	scrap = 0
	slots_total = 0
	slots_used = 0
	crystals = {}
	crystals_machines_only = {}
	keys = 0
	kills = 0
	spared = 0
	blood_total_earned = 0
	blood_sand_acc = 0
	souls_total_earned = 0
	choir_count = 0
	trophies_pending = 0
	years = 0.0
	years_peak = 0.0
	free_envelopes = 0
	screens = []
	run_seed = int(opts.get("seed", 0))
	life_index = int(opts.get("life_index", Meta.lives_played + 1))
	character = StringName(str(opts.get("character", Meta.DEFAULT_CHARACTER)))
	circle = clampi(int(opts.get("circle", 1)), 1, maxi(1, DB.circle_count()))
	end_reason = &""
	effects = EffectSystem.new()
	var carry: Variant = opts.get("demon_carry", [])
	demon = DemonSystem.new(carry if carry is Array else [])
	tutorial = TutorialSystem.new(demon)
	life = LifeSystem.new(effects, demon)
	floor_sys = FloorSystem.new()
	victims = VictimSystem.new(effects)
	chute = ChuteSystem.new(victims, effects)
	streak = StreakSystem.new(effects)
	trough = TroughSystem.new(effects)
	reels = ReelSystem.new()
	profile = RunProfile.new()
	survivors = SurvivorSystem.new(effects)
	helpers = HelperSystem.new(effects)
	years_sys = YearsSystem.new()
	trophies = TrophySystem.new(effects)
	resolve = ResolveSystem.new(effects, streak, profile, survivors)
	resolve.helpers = helpers
	resolve.trophies = trophies
	resolve.years = years_sys
	resolve.trough = trough
	machines = MachineSystem.new(floor_sys, effects, resolve)
	backroom = BackroomSystem.new(effects, floor_sys)
	counter = CounterSystem.new(effects)
	schematics = SchematicSystem.new(effects, demon)
	envelopes = EnvelopeSystem.new(effects, demon)
	hand = HandSystem.new(effects)
	upgrades = UpgradeTreeSystem.new(effects)
	tribute = TributeSystem.new(demon)
	systems = [effects, years_sys, chute, machines, survivors, helpers, trophies, streak, trough, backroom, counter,
		envelopes, schematics, tribute, demon, tutorial, life]
	is_alive = true


## Posadzka i Zsyp na start zycia (po life_started): zasoby startowe ze statow, Maszyna startowa (darmowa),
## ofiary startowe. M11: Maszyna startowa z postaci (CharacterDef.start_machine; brak – machines.start_machine).
func start_floor() -> void:
	scrap = int(effects.stat(&"scrap_start"))
	slots_total = int(effects.stat(&"slots_start"))
	slots_used = 0
	floor_sys.reset()
	upgrades.start_life()
	schematics.start_life()
	var start_id := CharacterSystem.start_machine(character)
	if start_id != &"" and DB.machine(start_id) != null:
		machines.build(start_id, true)
	survivors.start_life()
	helpers.start_life()
	backroom.start_life()
	counter.start_life()
	tribute.start_life()
	envelopes.start_life()
	chute.start_life()


## Przychod waluty (blood/souls/scrap) -> currency_changed. Krew i Dusze licza sie do Wagi.
func earn(currency: StringName, amount: int, source: StringName, machine: int = -1) -> void:
	if amount <= 0:
		return
	match currency:
		&"blood":
			blood += amount
			blood_total_earned += amount
			_blood_to_sand(amount)
		&"souls":
			souls += amount
			souls_total_earned += amount
		&"scrap":
			scrap += amount
		_:
			push_error("Run.earn: nieznana waluta '%s'" % currency)
			return
	_emit_currency(currency, amount, source, machine)
	if profile != null and currency != &"scrap":
		profile.refresh()


## Z10: co hourglass.blood_to_sand_block zdobytej Krwi +blood_to_sand_s piasku (limit zabojstw – add_kill_sand).
## Przy statcie 0 nic nie liczy (zakup w trakcie zycia zaczyna od zera).
func _blood_to_sand(amount: int) -> void:
	var s := effects.stat(&"blood_to_sand_s") if effects != null else 0.0
	var block := int(DB.balance.get_value("hourglass.blood_to_sand_block", 0))
	if s <= 0.0 or block <= 0:
		return
	blood_sand_acc += amount
	while blood_sand_acc >= block:
		blood_sand_acc -= block
		Hourglass.add_kill_sand(s, SOURCE_BLOOD_TO_SAND)


## Wydatek (sprawdz stan wczesniej). false = za malo (nic nie pobrane). M9: years – YearsSystem.spend_years.
func spend(currency: StringName, amount: int, source: StringName) -> bool:
	if amount <= 0:
		return true
	if currency == &"years":
		return years_sys != null and years_sys.spend_years(float(amount), source)
	if currency_value(currency) < amount:
		return false
	match currency:
		&"blood":
			blood -= amount
		&"souls":
			souls -= amount
		&"scrap":
			scrap -= amount
	_emit_currency(currency, -amount, source, -1)
	return true


## M4: krysztaly do zapasu (Lada, perk Quartz Seed, karty M8) -> crystal_gained. machines_only = zapas tylko do
## Maszyn (nie do schematow – S4).
func add_crystal(id: StringName, count: int, source: StringName, machines_only: bool = false) -> void:
	if count <= 0:
		return
	var stock := crystals_machines_only if machines_only else crystals
	stock[id] = int(stock.get(id, 0)) + count
	EventBus.emit(&"crystal_gained", {
		"crystal": String(id), "count": count, "source": String(source), "machines_only": machines_only,
		"stock": crystal_count(id),
	})


## Zapas krysztalu (oba zapasy) – liczba w zakladce CRYSTALS.
func crystal_count(id: StringName) -> int:
	return int(crystals.get(id, 0)) + int(crystals_machines_only.get(id, 0))


## Zdejmuje 1 krysztal do Maszyny: najpierw z zapasu machines_only (tylko tam sie przyda), potem ogolny.
## Zwraca {ok, machines_only}.
func take_crystal_for_machine(id: StringName) -> Dictionary:
	for pair: Array in [[crystals_machines_only, true], [crystals, false]]:
		var stock: Dictionary = pair[0]
		if int(stock.get(id, 0)) > 0:
			stock[id] = int(stock[id]) - 1
			if int(stock[id]) <= 0:
				stock.erase(id)
			return {"ok": true, "machines_only": pair[1]}
	return {"ok": false, "machines_only": false}


## M5: zdejmuje 1 krysztal z zapasu ogolnego (nie machines_only) – zaplata za schemat (S4). false = brak.
func take_crystal_general(id: StringName) -> bool:
	if int(crystals.get(id, 0)) <= 0:
		return false
	crystals[id] = int(crystals[id]) - 1
	if int(crystals[id]) <= 0:
		crystals.erase(id)
	EventBus.emit(&"crystal_spent", {"crystal": String(id), "target": "schematic", "stock": crystal_count(id)})
	return true


## M4: +n kluczy (debug F8; karta KEY – M8) -> key_gained.
func add_keys(n: int, source: StringName) -> void:
	if n <= 0:
		return
	keys += n
	EventBus.emit(&"key_gained", {"count": n, "keys": keys, "source": String(source)})


func currency_value(currency: StringName) -> int:
	match currency:
		&"blood":
			return blood
		&"souls":
			return souls
		&"scrap":
			return scrap
		&"years":
			return years_sys.whole_years() if years_sys != null else 0
	return 0


## M9: pola biezacego Kregu (DB.circle scalone raz na zycie w YearsSystem; bez zycia – DB.circle).
func circle_def() -> Dictionary:
	return years_sys.circle if years_sys != null else DB.circle(circle)


func screen() -> StringName:
	return screens.back() if not screens.is_empty() else &""


func _emit_currency(currency: StringName, delta: int, source: StringName, machine: int) -> void:
	var d := {
		"currency": String(currency), "delta": delta, "total": currency_value(currency), "source": String(source),
	}
	if machine >= 0:
		d["machine"] = machine
	EventBus.emit(&"currency_changed", d)


## Odlacza systemy od EventBus (przed nowym zyciem).
func dispose_systems() -> void:
	for s: Variant in systems:
		(s as RefCounted).call(&"dispose")
	systems = []
	# M9: RunProfile slucha EventBus (poza lista ticku).
	if profile != null:
		profile.dispose()


## Jeden krok staly. Pauza zatrzymuje systemy bez runs_in_pause(); licznik ticku plynie zawsze.
func tick() -> void:
	if not is_alive:
		return
	tick_count += 1
	var paused := Hourglass.is_paused()
	Hourglass.tick()
	for s: Variant in systems:
		if not is_alive:
			break
		var sys := s as RefCounted
		if paused and not bool(sys.call(&"runs_in_pause")):
			continue
		sys.call(&"tick", 1)
	if EventBus.verbose and tick_count % DB.balance.ticks_per_second() == 0:
		EventBus.emit(&"tick_1s", {"t": tick_count})
	# M12: autosave zycia w toku (D29) – Save liczy czas gry poza pauza, zapis poza tickiem; w symulacji wylaczony.
	if is_alive:
		Save.on_tick()


func seconds() -> float:
	return DB.balance.ticks_to_s(tick_count)


## Kopia stanu bez systemow, tylko typy JSON.
func snapshot() -> Dictionary:
	var d := {
		"tick": tick_count,
		"seconds": seconds(),
		"sand_ticks": sand_ticks,
		"seed": run_seed,
		"life": life_index,
		"is_alive": is_alive,
		"character": String(character),
		"circle": circle,
		"end_reason": String(end_reason),
		"life_time_s": DB.balance.ticks_to_s(life_time_ticks),
		"blood": blood,
		"souls": souls,
		"scrap": scrap,
		"slots_total": slots_total,
		"slots_used": slots_used,
		"crystals": crystals.duplicate(true),
		"crystals_machines_only": crystals_machines_only.duplicate(true),
		"keys": keys,
		"kills": kills,
		"spared": spared,
		"blood_total": blood_total_earned,
		"souls_total": souls_total_earned,
		"choir_count": choir_count,
		"trophies_pending": trophies_pending,
		"screen": String(screen()),
		"floor": floor_sys.to_json() if floor_sys != null else {},
		"machines": machines.to_json() if machines != null else [],
		"chute": chute.to_json() if chute != null else {},
		"streak": streak.to_json() if streak != null else {},
		"trough": trough.to_json() if trough != null else {},
		"reels": reels.to_json() if reels != null else {},
		"profile": profile.to_json() if profile != null else {},
		"choir": survivors.to_json() if survivors != null else {},
		"survivors": survivors.survivors_json() if survivors != null else {},
		"alembic": survivors.alembic_json() if survivors != null else {},
		"helpers": helpers.to_json() if helpers != null else {},
		"speech": demon.current_json() if demon != null else {},
		"effects": effects.mods_json() if effects != null else [],
		"scars_found": life.scars_found if life != null else 0,
		"rescues_left": effects.rescues_left() if effects != null else 0,
		"chips": effects.active_chips() if effects != null else [],
		"backroom": backroom.to_json() if backroom != null else {},
		"counter": counter.to_json() if counter != null else {},
		"schematics": schematics.to_json() if schematics != null else {},
		"years": years,
		"years_peak": years_peak,
		"years_streams": years_sys.streams_json() if years_sys != null else [],
		"years_pending": years_sys.pending_streams() if years_sys != null else 0.0,
		"years_state": years_sys.to_json() if years_sys != null else {},
		"free_envelopes": free_envelopes,
		"trophies": trophies.to_json() if trophies != null else {},
		"envelopes": envelopes.to_json() if envelopes != null else {},
		"hand": hand.to_json() if hand != null else {},
		"upgrades": upgrades.to_json() if upgrades != null else {},
		"demon": demon.state_json() if demon != null else {},
		"demon_phase": demon.phase() if demon != null else 1,
		"tribute": tribute.to_json() if tribute != null else {},
		"cellar_panel": CellarPanel.to_json() if is_alive and machines != null else {},
		"tutorial": tutorial.to_json() if tutorial != null else {},
	}
	d.merge(Hourglass.snapshot())
	return d
