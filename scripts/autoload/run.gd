# Stan biezacego zycia + instancje systemow (RefCounted) wolane w stalej kolejnosci z tick().
# Czas tylko w tickach (TICK = DB.balance.tick_seconds). Zadnych wezlow, _process, Timer, Time (wym. 1, 2).
# Kolejnosc ticku: Hourglass (osobno, pierwszy) -> effects -> years_sys -> phase (petla pietra) -> battle (automat
#   bitewny) -> chute -> machines -> traps (walka) -> survivors (Alembik) -> helpers -> counter
#   -> schematics -> life. victims/floor/profile/demon nie tickuja.
#   Pauza (Hourglass.is_paused()) zatrzymuje systemy z runs_in_pause() == false. tick_count plynie zawsze,
#   life_time_ticks tylko poza pauza.
# Zmiany stanu tylko przez GameAPI i systemy. Specyfikacja: docs/mechaniki/API.md §Run.
# M12 (D29): zapis zycia w toku – Save.run_to_dict() koduje pola Run, Hourglass i kazdego systemu (SaveCodec);
#   Save.on_tick() na koncu ticku liczy autosave.
extends Node

const SideDeals := preload("res://scripts/systems/side_deal_system.gd")
const Difficulty := preload("res://scripts/systems/difficulty_system.gd")
const RoomLayout := preload("res://scripts/systems/room_layout.gd")

## Z10: zrodlo piasku za Krew (sand_added.source).
const SOURCE_BLOOD_TO_SAND: StringName = &"blood_to_sand"
const Journal := preload("res://scripts/systems/journal_system.gd")
const TutorialSystem := preload("res://scripts/systems/tutorial_system.gd")
const JackpotPick := preload("res://scripts/systems/jackpot_pick.gd")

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
## Perki TEGO zycia (data/perks/; miedzy zyciami nic nie zostaje): nagroda po hordzie, jackpot automatu, Mentor albo
## opts startu (testy, symulacja: perks, perk_levels). Zmienia je tylko perk_levels.gd.
var perks: Array[StringName] = []
## Poziom perka: id -> int (brak wpisu przy posiadanym = 1). Czytaj przez perk_level().
var perk_levels: Dictionary = {}
## Zamkniete rodziny pulapek (machines.locked_families) otwarte w tym zyciu – SchematicSystem.unlock_family.
var families_unlocked: Array[StringName] = []
var circle: int = 1
## Poziom trudnosci zlecenia (balance.json → difficulty.levels).
var difficulty: StringName = &""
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
var kills: int = 0
## Lup zarobiony w zyciu (Waga, metryki) – tylko przychody, bez wydatkow.
var blood_total_earned: int = 0
var souls_total_earned: int = 0
## Z10 (feedback 14.11.2026): Krew zebrana od ostatniej zamiany na piasek (stat blood_to_sand_s).
var blood_sand_acc: int = 0
## Otwarte ekrany decyzji (stos id, np. [&"build"]) – akcje open_build / close_screen. Pauza: Hourglass.
var screens: Array[StringName] = []
## Systemy RefCounted z metoda tick(ticks: int); kolejnosc listy = kolejnosc ticku.
var systems: Array = []
var effects: EffectSystem = null
var demon: DemonSystem = null
var life: LifeSystem = null
var floor_sys: FloorSystem = null
var victims: VictimSystem = null
var chute: ChuteSystem = null
var profile: RunProfile = null
var survivors: SurvivorSystem = null
## M6: pomocnicy (Kat, Spowiednik).
var helpers: HelperSystem = null
var machines: MachineSystem = null
## M4: Sklep.
var counter: CounterSystem = null
## 22.12.2026: Godzina na kredyt (jedna oferta na zycie).
## M5: Stol kreslarski (schematy, cele, oferta demona).
var schematics: SchematicSystem = null
## M9: Kajdany.
var years_sys: YearsSystem = null
## Petla pietra (fale, hordy, zejscie).
var phase: PhaseSystem = null
## Umowy na boku: oferta obcej korporacji na trasie, podejrzenie (nie tickuje).
var side_deals: SideDeals = null
## Walka pulapek ze stworami.
var traps: TrapSystem = null
## Automat bitewny (fale i hordy).
var battle: BattleReelSystem = null
## Automat 3×3 w prawym panelu (pull_lever; nie tickuje – poza systems, bez wplywu na gre).
var reels: ReelSystem = null
## Jackpot bebna bonusowego: wybor perka.
var jackpot: JackpotPick = null
## Dziennik: statystyki zlecenia i bestiariusz (slucha EventBus, nie tickuje).
var journal: Journal = null
## Samouczek: jedna instancja na caly czas gry (start() jej nie rusza, poza systems; tick na koncu, takze w pauzie).
var tutorial: TutorialSystem = TutorialSystem.new()


## Zeruje stan zycia i buduje systemy. opts: seed, life_index, character, circle, difficulty.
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
	kills = 0
	blood_total_earned = 0
	blood_sand_acc = 0
	souls_total_earned = 0
	screens = []
	run_seed = int(opts.get("seed", 0))
	life_index = int(opts.get("life_index", Meta.lives_played + 1))
	perks = []
	families_unlocked = []
	for p: Variant in opts.get("perks", []):
		perks.append(StringName(str(p)))
	perk_levels = {}
	for p: Variant in opts.get("perk_levels", {}):
		perk_levels[StringName(str(p))] = int(opts["perk_levels"][p])
	character = StringName(str(opts.get("character", Meta.DEFAULT_CHARACTER)))
	circle = clampi(int(opts.get("circle", 1)), 1, maxi(1, DB.circle_count()))
	difficulty = Difficulty.resolve(StringName(str(opts.get("difficulty", ""))))
	end_reason = &""
	effects = EffectSystem.new()
	phase = PhaseSystem.new()
	side_deals = SideDeals.new()
	traps = TrapSystem.new()
	battle = BattleReelSystem.new()
	demon = DemonSystem.new()
	life = LifeSystem.new(effects)
	floor_sys = FloorSystem.new()
	victims = VictimSystem.new(effects)
	chute = ChuteSystem.new(victims, effects)
	reels = ReelSystem.new()
	jackpot = JackpotPick.new()
	profile = RunProfile.new()
	journal = Journal.new()
	survivors = SurvivorSystem.new(effects)
	helpers = HelperSystem.new(effects)
	years_sys = YearsSystem.new()
	machines = MachineSystem.new(floor_sys, effects)
	counter = CounterSystem.new(effects)
	schematics = SchematicSystem.new()
	systems = [effects, years_sys, jackpot, phase, side_deals, battle, chute, machines, traps, survivors, helpers,
		counter, schematics, life]
	is_alive = true


## Posadzka i Zsyp na start zycia (po life_started): zasoby startowe ze statow, Maszyna startowa (darmowa),
## pierwsze pietro. M11: Maszyna startowa z postaci (CharacterDef.start_machine; brak – machines.start_machine).
func start_floor() -> void:
	scrap = int(effects.stat(&"scrap_start"))
	blood = ReelSystem.ReelFuel.start_coins()
	slots_total = int(effects.stat(&"slots_start"))
	slots_used = 0
	floor_sys.reset()
	schematics.start_life()
	var start_id := CharacterSystem.start_machine(character)
	if start_id != &"" and DB.machine(start_id) != null:
		machines.build(start_id, true)
	survivors.start_life()
	helpers.start_life()
	counter.start_life()
	chute.start_life()
	phase.start_life()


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


## Wydatek (sprawdz stan wczesniej). false = za malo (nic nie pobrane).
func spend(currency: StringName, amount: int, source: StringName) -> bool:
	if amount <= 0:
		return true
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


## M4: krysztaly do zapasu (Lada, perk Quartz Seed) -> crystal_gained. machines_only = zapas tylko do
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


## M5: zdejmuje 1 krysztal z zapasu ogolnego (nie machines_only) – zaplata (S4; target: schematic, contracts).
## false = brak.
func take_crystal_general(id: StringName, target: StringName = &"schematic") -> bool:
	if int(crystals.get(id, 0)) <= 0:
		return false
	crystals[id] = int(crystals[id]) - 1
	if int(crystals[id]) <= 0:
		crystals.erase(id)
	EventBus.emit(&"crystal_spent", {"crystal": String(id), "target": String(target), "stock": crystal_count(id)})
	return true


## Poziom perka w tym zyciu (0 = gracz go nie ma).
func perk_level(id: StringName) -> int:
	return int(perk_levels.get(id, 1)) if perks.has(id) else 0


## Rodzina pulapek zamknieta w tym zyciu (nie da sie jej budowac).
func is_family_locked(family: StringName) -> bool:
	return (DB.balance.get_value("machines.locked_families", []) as Array).has(String(family)) \
		and not families_unlocked.has(family)


func currency_value(currency: StringName) -> int:
	match currency:
		&"blood":
			return blood
		&"souls":
			return souls
		&"scrap":
			return scrap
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
	if journal != null:
		journal.dispose()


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
	if is_alive and tutorial.active:
		tutorial.tick()
	if EventBus.verbose and tick_count % DB.balance.ticks_per_second() == 0:
		EventBus.emit(&"tick_1s", {"t": tick_count})
	# M12: autosave zycia w toku (D29) – Save liczy czas gry poza pauza, zapis poza tickiem; w symulacji wylaczony.
	if is_alive:
		Save.on_tick()


func perk_levels_json() -> Dictionary:
	var out := {}
	for id in perks:
		out[String(id)] = perk_level(id)
	return out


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
		"perks": perks.map(func(p: StringName) -> String: return String(p)),
		"perk_levels": perk_levels_json(),
		"perks_max": int(DB.balance.get_value("phase.reward.max_perks", 0)),
		"circle": circle,
		"difficulty": String(difficulty),
		"end_reason": String(end_reason),
		"life_time_s": DB.balance.ticks_to_s(life_time_ticks),
		"blood": blood,
		"souls": souls,
		"scrap": scrap,
		"slots_total": slots_total,
		"slots_used": slots_used,
		"crystals": crystals.duplicate(true),
		"crystals_machines_only": crystals_machines_only.duplicate(true),
		"kills": kills,
		"blood_total": blood_total_earned,
		"souls_total": souls_total_earned,
		"screen": String(screen()),
		"floor": floor_sys.to_json() if floor_sys != null else {},
		"room": RoomLayout.to_json(phase.depth) if phase != null else {},
		"machines": machines.to_json() if machines != null else [],
		"zones": traps.field.zones_json() if traps != null else [],
		"jailed": traps.field.jailed_json() if traps != null else [],
		"families": SchematicSystem.families_json(),
		"chute": chute.to_json() if chute != null else {},
		"phase": phase.to_json() if phase != null else {"enabled": false},
		"battle_reels": battle.to_json() if battle != null else {"enabled": false},
		"reels": reels.to_json() if reels != null else {},
		"jackpot": jackpot.to_json() if jackpot != null else {},
		"profile": profile.to_json() if profile != null else {},
		"journal": journal.to_json() if journal != null else {},
		"survivors": survivors.survivors_json() if survivors != null else {},
		"alembic": survivors.alembic_json() if survivors != null else {},
		"helpers": helpers.to_json() if helpers != null else {},
		"effects": effects.mods_json() if effects != null else [],
		"scars_found": life.scars_found if life != null else 0,
		"rescues_left": effects.rescues_left() if effects != null else 0,
		"chips": effects.active_chips() if effects != null else [],
		"counter": counter.to_json() if counter != null else {},
		"side_deals": side_deals.to_json() if side_deals != null and is_alive else {},
		"schematics": schematics.to_json() if schematics != null else {},
		"years_state": years_sys.to_json() if years_sys != null else {},
		"demon": demon.state_json() if demon != null else {},
		"demon_phase": demon.phase() if demon != null else 1,
		"tutorial": tutorial.to_json(),
		"cellar_panel": CellarPanel.to_json() if is_alive and machines != null else {},
	}
	d.merge(Hourglass.snapshot())
	return d
