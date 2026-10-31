# Rozstrzygniecie pulapek (autoload ResolveSystem).
# M2 Wyrok: zawsze smierc, rozliczenie od razu po pociagnieciu dzwigni, potem odnowienie (TrapSystem.wear).
# M3 Proba: szansa przezycia (trial_chance – jedna funkcja dla UI i rzutu), HELP/HINDER, okno z pauza &"trial",
# rzut Rng: smierc (Dusza + Krew) albo Ocalaly. SIN MATCH: premia Krwi albo przezycia wg TrapDef.sin_match_kind.
# M7: Ruletka (Beben, Trzy Fiolki, Kolo Demona) w oknie z pauza &"gamble" i Zaklad o Probe w oknie Proby.
# Specyfikacje: docs/mechaniki/trap_verdict.md, docs/mechaniki/trap_trial.md, docs/mechaniki/gamble.md.
extends Node

const PAUSE_TRIAL := &"trial"
const PAUSE_GAMBLE := GambleMath.PAUSE
const KIND_ROULETTE := &"roulette"
const KIND_TRIAL_BET := &"trial_bet"
## Strony Zakladu o Probe.
const BET_SURVIVES := &"survives"
const BET_DIES := &"dies"
## Wyniki Ruletki (outcome w bet_resolved).
const OUT_EMPTY := &"empty"
const OUT_BULLET := &"bullet"
const OUT_CASH_OUT := &"cash_out"
const OUT_POISON := &"poison"
## Powody blokady hazardu (oprocz GambleMath.BLOCK_*). Tekst: tr("GAMBLE_BLOCK_" + reason.to_upper()).
const BLOCK_CLOSED := &"closed"
const BLOCK_SPUN := &"spun"
const BLOCK_OPTION := &"option"
const BLOCK_BET_PLACED := &"bet_placed"
const BLOCK_PACT := &"pact"
const BLOCK_NO_ODDS := &"no_odds"
## Tolerancja porownan szansy z granicami (blokada HELP/HINDER na granicy).
const CHANCE_EPS := 0.000001

## Gniazdo otwartego okna Proby (-1 = zamkniete).
var trial_nest: int = -1
## Czy otwarte okno zalozylo pauze &"trial" (M6, D-051: Proba prowadzona przez Spowiednika jej nie zaklada).
var _trial_paused: bool = false
## M7: gniazdo otwartego okna Ruletki (-1 = zamkniete).
var roulette_nest: int = -1
## M7: stan rzutu Ruletki w otwartym oknie ({} = jeszcze bez stawki). Klucze: option, stake, chance, mult,
## drunk (Fiolki), done, won, paid_mult, outcome, victim (&"died"/&"released").
var roulette: Dictionary = {}
## M7: Zaklad o Probe w otwartym oknie ({} = brak). Klucze: nest_id, side, stake, chance, mult, paused, resolved, won.
var trial_bet: Dictionary = {}


func _ready() -> void:
	Events.life_ended.connect(_on_life_ended)


# --- Wyrok (M2) ---

## Czy dzwignia Wyroku jest gotowa (Wyrok, ofiara w srodku, sprawna, po odnowieniu). Proba: can_pull_trial.
func can_pull(nest_id: int) -> bool:
	var n := Run.nest(nest_id)
	return n != null and n.is_ready() and n.trap().kind == TrapDef.Kind.VERDICT


## Nagroda za smierc w gniezdzie: {"souls": int, "blood": int, "sand": float}.
## Z ofiara w srodku: mnozniki VictimDef i SIN MATCH Krwi; bez ofiary = schematic_yield (Q-005).
func verdict_yield(nest_id: int) -> Dictionary:
	var n := Run.nest(nest_id)
	if n == null or not n.has_trap():
		return _zero_yield()
	return _yield_of(n.schematic, n.victim)


## Podglad wydajnosci schematu przed budowa (ekran Budowy, Q-005): ta sama regula, bez ofiary.
## Nieznany schemat -> zera.
func schematic_yield(schematic_id: StringName) -> Dictionary:
	return _yield_of(DB.schematic(schematic_id), {})


func _zero_yield() -> Dictionary:
	return {"souls": 0, "blood": 0, "sand": 0.0}


# Jedyna regula nagrody za smierc:
#   souls = round(soul_yield * yield_mult * VictimDef.soul_mult)
#   blood = round(blood_yield * yield_mult * VictimDef.blood_mult * (1 + sin_match_blood, gdy SIN MATCH typu BLOOD))
#   sand  = sand_yield * yield_mult
func _yield_of(s: SchematicDef, victim: Dictionary) -> Dictionary:
	if s == null or s.trap == null:
		return _zero_yield()
	var t := s.trap
	var m := s.yield_mult
	var soul_m := 1.0
	var blood_m := 1.0
	var vdef: VictimDef = null
	if not victim.is_empty():
		vdef = VictimSystem.victim_def(victim)
	if vdef != null:
		soul_m = vdef.soul_mult
		blood_m = vdef.blood_mult
	if _matches(t, victim) and t.sin_match_kind == TrapDef.SinMatch.BLOOD:
		blood_m *= 1.0 + Run.stat(&"sin_match_blood")
	return {
		"souls": roundi(t.soul_yield * m * soul_m),
		"blood": roundi(t.blood_yield * m * blood_m),
		"sand": t.sand_yield * m,
	}


## Ciagnie dzwignie: Wyrok (can_pull) albo Proba (can_pull_trial). false = nic sie nie stalo.
## Wyrok: smierc, Dusze + Krew (+ piasek), victim_died, zuzycie. Proba: patrz _resolve_trial.
func pull_lever(nest_id: int) -> bool:
	if Hourglass.is_life_over():
		return false
	if can_pull(nest_id):
		var n := Run.nest(nest_id)
		var matched := is_sin_match(nest_id)
		_kill(n)
		DemonShop.react_kill(matched)
		TrapSystem.wear(nest_id)
		return true
	if can_pull_trial(nest_id):
		_resolve_trial(nest_id)
		return true
	return false


# Smierc ofiary w gniezdzie: nagroda, victim_died (gniazdo juz puste). Bez zuzycia.
func _kill(n: NestState) -> void:
	Events.trap_hit.emit(n.id)
	var victim_id := n.victim_id()
	var y := verdict_yield(n.id)
	n.victim = {}
	Run.souls += int(y.souls)
	Run.blood += int(y.blood)
	if float(y.sand) > 0.0:
		Hourglass.add_sand(float(y.sand), &"victim")
	Events.victim_died.emit(victim_id, n.id)


# --- SIN MATCH (M3) ---

## Grzech ofiary w gniezdzie (&"" = brak ofiary / grzechu).
func sin_of(nest_id: int) -> StringName:
	var n := Run.nest(nest_id)
	if n == null or not n.has_victim():
		return &""
	return StringName(n.victim.get("sin", &""))


## Czy ofiara w gniezdzie ma grzech, na ktory pulapka jest skuteczniejsza (TrapDef.sin_bonus).
func is_sin_match(nest_id: int) -> bool:
	var n := Run.nest(nest_id)
	return n != null and n.has_trap() and _matches(n.trap(), n.victim)


## Podglad SIN MATCH przed wprowadzeniem: czy ofiara (slownik z Run.queue) pasuje do pulapki w gniezdzie.
func would_sin_match(nest_id: int, victim: Dictionary) -> bool:
	var n := Run.nest(nest_id)
	return n != null and n.has_trap() and _matches(n.trap(), victim)


func _matches(t: TrapDef, victim: Dictionary) -> bool:
	if t == null or t.sin_bonus == null or victim.is_empty():
		return false
	return StringName(victim.get("sin", &"")) == t.sin_bonus.id


# --- Proba (M3) ---

func _trial_nest_state(nest_id: int) -> NestState:
	var n := Run.nest(nest_id)
	if n == null or not n.has_trap() or n.trap().kind != TrapDef.Kind.TRIAL:
		return null
	return n


## Czy gniazdo stoi z Proba (sprawna lub zepsuta).
func is_trial_nest(nest_id: int) -> bool:
	return _trial_nest_state(nest_id) != null


## Szansa przezycia Proby 0..1 – JEDYNE zrodlo dla UI i rzutu (AC M3):
## clamp(base_survival + SIN MATCH(SURVIVAL) * sin_match_survival + help * trial_help_bonus
##       - hinder * trial_hinder_bonus, trial_chance_min, trial_chance_max). 0 dla gniazda bez Proby.
## M4: przy aktywnym Pakcie (Run.forced_trial_kills > 0) = 0 (bez dolnej granicy).
func trial_chance(nest_id: int) -> float:
	var n := _trial_nest_state(nest_id)
	if n == null:
		return 0.0
	if Run.forced_trial_kills > 0:
		return 0.0  # Pakt NextTrialForceKill (M4): pewna smierc, poza trial_chance_min – UI pokazuje 0%
	var t := n.trap()
	var p := _trial_base(t, StringName(n.victim.get("sin", &"")))
	p += n.trial_help * Run.stat(&"trial_help_bonus")
	p -= n.trial_hinder * Run.stat(&"trial_hinder_bonus")
	if n.led_by != &"":
		p += Run.stat(&"confessor_survival_bonus")  # M6: Proba prowadzona przez Spowiednika
	return clampf(p, Run.stat(&"trial_chance_min"), Run.stat(&"trial_chance_max"))


## M8 Sala Prob: szansa przezycia Proby trap_id dla ofiary z grzechem sin_id PRZED HELP/HINDER – te same
## skladniki co trial_chance (baza + SIN MATCH + opcjonalnie Spowiednik, clamp; Pakt = 0). 0 dla nie-Proby.
func base_trial_chance(trap_id: StringName, sin_id: StringName, led_by_confessor := false) -> float:
	return base_trial_chance_for(DB.trap(trap_id), sin_id, led_by_confessor)


## Jw. dla zasobu pulapki (np. pulapka w gniezdzie).
func base_trial_chance_for(t: TrapDef, sin_id: StringName, led_by_confessor := false) -> float:
	if t == null or t.kind != TrapDef.Kind.TRIAL:
		return 0.0
	if Run.forced_trial_kills > 0:
		return 0.0
	var p := _trial_base(t, sin_id)
	if led_by_confessor:
		p += Run.stat(&"confessor_survival_bonus")
	return clampf(p, Run.stat(&"trial_chance_min"), Run.stat(&"trial_chance_max"))


## M8: czy grzech daje SIN MATCH przezycia w tej Probie.
func is_survival_match(trap_id: StringName, sin_id: StringName) -> bool:
	return is_survival_match_for(DB.trap(trap_id), sin_id)


func is_survival_match_for(t: TrapDef, sin_id: StringName) -> bool:
	return t != null and t.sin_bonus != null and t.sin_bonus.id == sin_id and t.sin_match_kind == TrapDef.SinMatch.SURVIVAL


# Baza Proby: base_survival + SIN MATCH(SURVIVAL) * sin_match_survival (bez clamp).
func _trial_base(t: TrapDef, sin_id: StringName) -> float:
	var p := t.base_survival
	if t.sin_bonus != null and sin_id != &"" and t.sin_bonus.id == sin_id and t.sin_match_kind == TrapDef.SinMatch.SURVIVAL:
		p += Run.stat(&"sin_match_survival")
	return p


## Szansa w procentach do wyswietlenia (zaokraglona) – ta sama liczba co trial_chance.
func trial_chance_percent(nest_id: int) -> int:
	return roundi(trial_chance(nest_id) * 100.0)


## Czy dzwignia Proby jest gotowa (Proba, ofiara, sprawna, po odnowieniu).
func can_pull_trial(nest_id: int) -> bool:
	var n := _trial_nest_state(nest_id)
	return n != null and n.is_ready()


## Koszt jednego HELP w s piasku.
func trial_help_cost() -> float:
	return Run.stat(&"trial_help_cost_s")


## Koszt jednego HINDER w Krwi.
func trial_hinder_cost() -> int:
	return int(Run.stat(&"trial_hinder_cost_blood"))


func _trial_has_victim(nest_id: int) -> NestState:
	var n := _trial_nest_state(nest_id)
	if n == null or n.broken or not n.has_victim() or Hourglass.is_life_over():
		return null
	return n


## HELP mozliwe: Proba z ofiara, szansa < max, piasek > koszt (pomoc nie konczy zycia – jak Budowa).
func can_trial_help(nest_id: int) -> bool:
	if _trial_has_victim(nest_id) == null or Run.stat(&"trial_help_bonus") <= 0.0:
		return false
	if Run.forced_trial_kills > 0:
		return false  # Pakt: pomoc nic nie zmieni
	if not trial_bet.is_empty():
		return false  # M7: zaklad zamraza szanse (inaczej pewniak)
	if trial_chance(nest_id) >= Run.stat(&"trial_chance_max") - CHANCE_EPS:
		return false
	return Hourglass.sand > trial_help_cost()


## Intencja HELP: spend_sand(trial_help_cost, &"trial_help"), +trial_help_bonus szansy, trial_changed.
func trial_help(nest_id: int) -> bool:
	if not can_trial_help(nest_id):
		return false
	if not Hourglass.spend_sand(trial_help_cost(), &"trial_help"):
		return false
	Run.nest(nest_id).trial_help += 1
	Events.trial_changed.emit(nest_id)
	return true


## HINDER mozliwe: Proba z ofiara, szansa > min, Krew >= koszt.
func can_trial_hinder(nest_id: int) -> bool:
	if _trial_has_victim(nest_id) == null or Run.stat(&"trial_hinder_bonus") <= 0.0:
		return false
	if not trial_bet.is_empty():
		return false  # M7: zaklad zamraza szanse
	if trial_chance(nest_id) <= Run.stat(&"trial_chance_min") + CHANCE_EPS:
		return false
	return Run.blood >= trial_hinder_cost()


## Intencja HINDER: Run.spend_blood(trial_hinder_cost, &"hinder"), -trial_hinder_bonus szansy, trial_changed.
func trial_hinder(nest_id: int) -> bool:
	if not can_trial_hinder(nest_id):
		return false
	if not Run.spend_blood(trial_hinder_cost(), &"hinder"):
		return false
	Run.nest(nest_id).trial_hinder += 1
	Events.trial_changed.emit(nest_id)
	return true


## Panel OUTCOMES: {"dies": {"souls", "blood", "sand"}, "survives": &"survivor", "chance": float}.
func trial_outcomes(nest_id: int) -> Dictionary:
	return {"dies": verdict_yield(nest_id), "survives": &"survivor", "chance": trial_chance(nest_id)}


# Rzut Proby: Rng.roll(trial_chance). Smierc -> nagroda + victim_died; przezycie -> Run.add_survivor
# + victim_survived. Potem trial_resolved, zuzycie (kazdy PULL, Q7), zerowanie HELP/HINDER.
func _resolve_trial(nest_id: int) -> void:
	var n := Run.nest(nest_id)
	var chance := trial_chance(nest_id)
	var victim := n.victim.duplicate()
	var victim_id := n.victim_id()
	var matched := is_sin_match(nest_id)
	var survived := Rng.roll(chance)
	if Run.forced_trial_kills > 0:
		survived = false
		Run.forced_trial_kills -= 1
		Events.pact_changed.emit(Run.forced_trial_kills)
	if survived:
		n.victim = {}
		Run.add_survivor(victim)
		Events.victim_survived.emit(victim_id, nest_id)
		DemonShop.react_spare()
	else:
		_kill(n)
		DemonShop.react_kill(matched, true)
	n.trial_help = 0
	n.trial_hinder = 0
	n.led_by = &""
	Events.trial_resolved.emit(nest_id, victim_id, survived, chance)
	_resolve_trial_bet(nest_id, survived)
	TrapSystem.wear(nest_id)


## Czy mozna otworzyc okno Proby: gniazdo z Proba i ofiara, sprawne, brak innego okna.
func can_open_trial(nest_id: int) -> bool:
	return trial_nest == -1 and _trial_has_victim(nest_id) != null


## Otwiera okno Proby (pauza &"trial" + trial_opened). Okno zostaje po rzucie (wynik) do close_trial().
## M6 (D-051): Proba prowadzona przez Spowiednika (is_trial_led) – bez pauzy, piasek leci.
func open_trial(nest_id: int) -> bool:
	if not can_open_trial(nest_id):
		return false
	trial_nest = nest_id
	_trial_paused = not is_trial_led(nest_id)
	if _trial_paused:
		Hourglass.push_pause(PAUSE_TRIAL)
	Events.trial_opened.emit(nest_id)
	return true


## Zamyka okno Proby (pop_pause + trial_closed). M7: rozlicza Zaklad o Probe (po rzucie) albo go wycofuje (bez rzutu).
func close_trial() -> void:
	_close_trial(true)


func _close_trial(settle: bool) -> void:
	if trial_nest == -1:
		return
	var id := trial_nest
	var bet := trial_bet
	trial_nest = -1
	trial_bet = {}
	if bool(bet.get("paused", false)):
		Hourglass.pop_pause(PAUSE_GAMBLE)
	if _trial_paused:
		Hourglass.pop_pause(PAUSE_TRIAL)
	_trial_paused = false
	if not bet.is_empty():
		Events.trial_bet_changed.emit(id)
	Events.trial_closed.emit(id)
	if settle and bool(bet.get("resolved", false)):
		GambleMath.settle(float(bet.stake), float(bet.mult) if bool(bet.won) else 0.0, KIND_TRIAL_BET)


func is_trial_open() -> bool:
	return trial_nest != -1


## M6: czy Probe w gniezdzie prowadzi Spowiednik (NestState.led_by) – wtedy okno nie pauzuje (D-051),
## a szansa ma + confessor_survival_bonus. Rozstrzyga zawsze gracz (pull_lever).
func is_trial_led(nest_id: int) -> bool:
	var n := _trial_nest_state(nest_id)
	return n != null and n.has_victim() and n.led_by != &""


## Nowe zycie (LifeSystem): zamyka okna Proby i Ruletki bez rozliczania, zdejmuje wszystkie pauzy &"trial".
func reset() -> void:
	_close_trial(false)
	_close_roulette(false)
	while Hourglass.has_pause(PAUSE_TRIAL):
		Hourglass.pop_pause(PAUSE_TRIAL)


func _on_life_ended() -> void:
	_close_trial(false)
	_close_roulette(false)


# --- Zaklad o Probe (M7, docs/mechaniki/gamble.md) ---

## Czy w otwartym oknie Proby stoi zaklad jeszcze przed rzutem (blokuje Pakt i HELP/HINDER).
func has_trial_bet() -> bool:
	return not trial_bet.is_empty() and not bool(trial_bet.get("resolved", false))


## Kurs zakladu: {"chance", "mult", "ev"}. chance = trial_chance (PRZEZYJE) albo 1 - trial_chance (ZGINIE);
## mult = floor2((1 - trial_bet_edge) / chance). Ta sama liczba w UI i przy rozliczeniu. {} = zla strona / brak Proby.
func trial_bet_odds(nest_id: int, side: StringName) -> Dictionary:
	if _trial_nest_state(nest_id) == null or (side != BET_SURVIVES and side != BET_DIES):
		return {}
	var p := trial_chance(nest_id)
	var chance := p if side == BET_SURVIVES else 1.0 - p
	if Run.forced_trial_kills > 0:
		chance = 0.0  # Pakt: zaklad zablokowany (pewniak)
	var mult := GambleMath.payout_mult(chance, Run.stat(&"trial_bet_edge"))
	return {"chance": chance, "mult": mult, "ev": chance * mult}


## &"" = mozna postawic; inaczej powod (BLOCK_* tego pliku albo GambleMath.BLOCK_*).
func trial_bet_block_reason(nest_id: int, side: StringName, stake: float) -> StringName:
	if trial_nest != nest_id or _trial_has_victim(nest_id) == null:
		return BLOCK_CLOSED
	if not trial_bet.is_empty():
		return BLOCK_BET_PLACED
	if Run.forced_trial_kills > 0:
		return BLOCK_PACT
	var odds := trial_bet_odds(nest_id, side)
	if odds.is_empty():
		return BLOCK_OPTION
	if float(odds.chance) <= 0.0 or float(odds.mult) <= 0.0:
		return BLOCK_NO_ODDS
	return GambleMath.stake_block_reason(stake)


func can_place_trial_bet(nest_id: int, side: StringName, stake: float) -> bool:
	return trial_bet_block_reason(nest_id, side, stake) == GambleMath.BLOCK_OK


## Intencja: stawia zaklad (stawka zarezerwowana, piasek rozliczany w close_trial). Zamraza HELP/HINDER.
## Proba Spowiednika (bez pauzy &"trial") -> pauza &"gamble" do zamkniecia okna (D-066).
func place_trial_bet(nest_id: int, side: StringName, stake: float) -> bool:
	if not can_place_trial_bet(nest_id, side, stake):
		return false
	var odds := trial_bet_odds(nest_id, side)
	var paused := not _trial_paused
	if paused:
		Hourglass.push_pause(PAUSE_GAMBLE)
	trial_bet = {
		"nest_id": nest_id, "side": side, "stake": stake, "chance": float(odds.chance), "mult": float(odds.mult),
		"paused": paused, "resolved": false, "won": false,
	}
	Events.bet_placed.emit(KIND_TRIAL_BET, stake, side, float(odds.chance), float(odds.mult))
	Events.trial_bet_changed.emit(nest_id)
	Events.trial_changed.emit(nest_id)
	return true


## Intencja: wycofuje zaklad przed rzutem (bez kosztu). false = brak zakladu / juz rozstrzygniety.
func cancel_trial_bet() -> bool:
	if not has_trial_bet():
		return false
	var nest_id := int(trial_bet.nest_id)
	if bool(trial_bet.paused):
		Hourglass.pop_pause(PAUSE_GAMBLE)
	trial_bet = {}
	Events.trial_bet_changed.emit(nest_id)
	Events.trial_changed.emit(nest_id)
	return true


func _resolve_trial_bet(nest_id: int, survived: bool) -> void:
	if not has_trial_bet() or int(trial_bet.nest_id) != nest_id:
		return
	var won: bool = survived == (StringName(trial_bet.side) == BET_SURVIVES)
	trial_bet.resolved = true
	trial_bet.won = won
	var paid := float(trial_bet.mult) if won else 0.0
	Events.bet_resolved.emit(KIND_TRIAL_BET, won, {
		"nest_id": nest_id, "side": trial_bet.side, "stake": float(trial_bet.stake), "mult": paid,
		"sand_delta": GambleMath.sand_delta(float(trial_bet.stake), paid), "survived": survived,
	})


# --- Ruletka (M7, docs/mechaniki/gamble.md) ---

func _roulette_nest_state(nest_id: int) -> NestState:
	var n := Run.nest(nest_id)
	if n == null or not n.has_trap() or n.trap().kind != TrapDef.Kind.ROULETTE:
		return null
	return n


## Czy gniazdo stoi z Ruletka (sprawna lub zepsuta).
func is_roulette_nest(nest_id: int) -> bool:
	return _roulette_nest_state(nest_id) != null


## Opcje do wyboru: Beben = liczby naboi, Fiolki = punkty wyplaty (po ilu wypitych), Kolo = [0].
func roulette_options(nest_id: int) -> Array[int]:
	var out: Array[int] = []
	var n := _roulette_nest_state(nest_id)
	if n == null:
		return out
	var t := n.trap()
	if t.roulette_mode == TrapDef.RouletteMode.WHEEL:
		out.append(0)
	else:
		out.assign(t.roulette_rounds)
	return out


## Szansa, ze ofiara przezyje j fiolek z rzedu (bez zwracania): prod (slots - deadly - i) / (slots - i).
static func vials_survive_chance(t: TrapDef, drinks: int) -> float:
	return vials_chance_between(t, 0, drinks)


## Kurs Ruletki – JEDYNE zrodlo dla UI i rzutu: {"chance" (wygrana), "mult" (wygranej; Kolo: najwyzszy),
## "ev" (zwrot na 1 s stawki), "outcomes": [{id, kind, label_key, chance, mult}]}. {} = zla opcja / brak Ruletki.
## Beben k naboi: chance = (komory - k) / komory. Fiolki j: vials_survive_chance. Kolo: tabela.
## Mnozniki: GambleMath (floor2, marza Balance.roulette_edge).
func roulette_odds(nest_id: int, option: int) -> Dictionary:
	var n := _roulette_nest_state(nest_id)
	if n == null or not roulette_options(nest_id).has(option):
		return {}
	var t := n.trap()
	var edge := Run.stat(&"roulette_edge")
	var outcomes: Array[Dictionary] = []
	match t.roulette_mode:
		TrapDef.RouletteMode.DRUM:
			var c := float(t.roulette_slots - option) / float(t.roulette_slots)
			outcomes.append({"id": OUT_EMPTY, "kind": GambleOutcome.Kind.PAY, "label_key": "GAMBLE_OUT_EMPTY",
				"chance": c, "mult": GambleMath.payout_mult(c, edge)})
			outcomes.append({"id": OUT_BULLET, "kind": GambleOutcome.Kind.KILL, "label_key": "GAMBLE_OUT_BULLET",
				"chance": 1.0 - c, "mult": 0.0})
		TrapDef.RouletteMode.VIALS:
			var c := vials_survive_chance(t, option)
			outcomes.append({"id": OUT_CASH_OUT, "kind": GambleOutcome.Kind.PAY, "label_key": "GAMBLE_OUT_CASH_OUT",
				"chance": c, "mult": GambleMath.payout_mult(c, edge)})
			outcomes.append({"id": OUT_POISON, "kind": GambleOutcome.Kind.KILL, "label_key": "GAMBLE_OUT_POISON",
				"chance": 1.0 - c, "mult": 0.0})
		TrapDef.RouletteMode.WHEEL:
			outcomes = GambleMath.table_outcomes(t.roulette_table, edge)
	var best := 0.0
	for o in outcomes:
		best = maxf(best, float(o.mult))
	return {"chance": GambleMath.outcomes_win_chance(outcomes), "mult": best,
		"ev": GambleMath.outcomes_ev(outcomes), "outcomes": outcomes}


## Okno Ruletki da sie otworzyc: Ruletka z ofiara, sprawna, po odnowieniu, brak innego okna.
func can_open_roulette(nest_id: int) -> bool:
	var n := _roulette_nest_state(nest_id)
	return roulette_nest == -1 and trial_nest == -1 and n != null and n.is_ready() and not Hourglass.is_life_over()


## Otwiera okno Ruletki: pauza &"gamble", gamble_opened(&"roulette", {"nest_id"}).
func open_roulette(nest_id: int) -> bool:
	if not can_open_roulette(nest_id):
		return false
	roulette_nest = nest_id
	roulette = {}
	Hourglass.push_pause(PAUSE_GAMBLE)
	Events.gamble_opened.emit(KIND_ROULETTE, {"nest_id": nest_id})
	return true


func is_roulette_open() -> bool:
	return roulette_nest != -1


## &"" = mozna zakrecic / strzelic / podac pierwsza fiolke z ta opcja i stawka.
func roulette_block_reason(option: int, stake: float) -> StringName:
	if roulette_nest == -1 or _roulette_nest_state(roulette_nest) == null:
		return BLOCK_CLOSED
	if not roulette.is_empty():
		return BLOCK_SPUN
	if not roulette_options(roulette_nest).has(option):
		return BLOCK_OPTION
	return GambleMath.stake_block_reason(stake)


func can_roulette_spin(option: int, stake: float) -> bool:
	return roulette_block_reason(option, stake) == GambleMath.BLOCK_OK


## Intencja: stawka + rzut. Beben: Rng.roll(chance) – pusta komora = wygrana, ofiara odchodzi wolna; naboj = ofiara
## ginie (Dusza + Krew), stawka przepada (odbicie). Kolo: Rng.pick_weighted(szanse pol). Fiolki: pierwsza fiolka
## (option = pierwszy punkt wyplaty pokazany w bet_placed), dalej roulette_drink / roulette_cash_out.
## Piasek rozlicza close_roulette. Kazdy rzut = 1 uzycie pulapki.
func roulette_spin(option: int, stake: float) -> bool:
	if not can_roulette_spin(option, stake):
		return false
	var t := Run.nest(roulette_nest).trap()
	var odds := roulette_odds(roulette_nest, option)
	roulette = {
		"option": option, "stake": stake, "chance": float(odds.chance), "mult": float(odds.mult), "drunk": 0,
		"done": false, "won": false, "paid_mult": 0.0, "outcome": &"", "victim": &"",
	}
	Events.bet_placed.emit(KIND_ROULETTE, stake, option, float(odds.chance), float(odds.mult))
	match t.roulette_mode:
		TrapDef.RouletteMode.DRUM:
			var won := Rng.roll(float(odds.chance))
			_finish_roulette(won, float(odds.mult) if won else 0.0, OUT_EMPTY if won else OUT_BULLET, not won)
		TrapDef.RouletteMode.WHEEL:
			var outs: Array = odds.outcomes
			var weights: Array[float] = []
			for o in outs:
				weights.append(float(o.chance))
			var o: Dictionary = outs[Rng.pick_weighted(weights)]
			_finish_roulette(float(o.mult) > 0.0, float(o.mult), o.id, int(o.kind) == GambleOutcome.Kind.KILL)
		TrapDef.RouletteMode.VIALS:
			_drink()
	return true


## Fiolki: czy mozna podac nastepna fiolke (seria trwa, nie przekracza najwyzszego punktu wyplaty).
func can_roulette_drink() -> bool:
	var t := _open_vials()
	return t != null and int(roulette.drunk) < _max_round(t)


## Fiolki: czy mozna teraz wyplacic (liczba wypitych to punkt wyplaty).
func can_roulette_cash_out() -> bool:
	var t := _open_vials()
	return t != null and int(roulette.drunk) > 0 and t.roulette_rounds.has(int(roulette.drunk))


## Fiolki: kurs wyplaty po tylu wypitych (chance, mult) – to samo co roulette_odds(nest, drinks).
func vials_mult(drinks: int) -> float:
	var n := _roulette_nest_state(roulette_nest)
	if n == null:
		return 0.0
	return GambleMath.payout_mult(vials_survive_chance(n.trap(), drinks), Run.stat(&"roulette_edge"))


## Q-053 Fiolki: szansa, ze ofiara przezyje to, co ryzykuje teraz roulette_drink() w trwajacej serii w gniezdzie –
## kolejne fiolki az do nastepnego punktu wyplaty (dane: kazda liczba w roulette_rounds -> jedna fiolka).
## Ta sama liczba, z ktora rzuca _drink (iloczyn vial_chance). 0 = brak serii / nie mozna pic.
func vials_next_chance(nest_id: int) -> float:
	if nest_id != roulette_nest or not can_roulette_drink():
		return 0.0
	var t := _open_vials()
	var i := int(roulette.drunk)
	return vials_chance_between(t, i, vials_next_round(t, i))


## Q-053 Fiolki: mnoznik wyplaty w nastepnym punkcie wyplaty (po roulette_drink); 0 = brak serii.
func vials_next_mult(nest_id: int) -> float:
	if nest_id != roulette_nest or not can_roulette_drink():
		return 0.0
	return vials_mult(vials_next_round(_open_vials(), int(roulette.drunk)))


## Szansa przezycia jednej fiolki po `drunk` wypitych (bez zwracania): (slots - deadly - drunk) / (slots - drunk).
static func vial_chance(t: TrapDef, drunk: int) -> float:
	var left := t.roulette_slots - drunk
	if left <= 0:
		return 0.0
	return float(maxi(t.roulette_slots - t.roulette_deadly - drunk, 0)) / float(left)


## Szansa przezycia fiolek od `from` do `to` wypitych (iloczyn vial_chance; to <= from -> 1).
static func vials_chance_between(t: TrapDef, from: int, to: int) -> float:
	var p := 1.0
	for k in range(from, to):
		p *= vial_chance(t, k)
	return p


## Nastepny punkt wyplaty po `drunk` wypitych (najmniejszy z roulette_rounds > drunk; brak -> najwyzszy).
static func vials_next_round(t: TrapDef, drunk: int) -> int:
	var best := -1
	var top := 0
	for j in t.roulette_rounds:
		top = maxi(top, j)
		if j > drunk and (best < 0 or j < best):
			best = j
	return best if best >= 0 else top


## Intencja (Fiolki): ofiara pije nastepna fiolke.
func roulette_drink() -> bool:
	if not can_roulette_drink():
		return false
	_drink()
	return true


## Intencja (Fiolki): wyplata – ofiara odchodzi wolna, stawka x mnoznik przy zamknieciu okna.
func roulette_cash_out() -> bool:
	if not can_roulette_cash_out():
		return false
	_finish_roulette(true, vials_mult(int(roulette.drunk)), OUT_CASH_OUT, false)
	return true


## Zamyka okno Ruletki: rozlicza piasek (wygrana / odbicie), pop_pause, gamble_closed.
## Fiolki w trakcie serii -> wyplata (zamkniecie = WYPLAC).
func close_roulette() -> void:
	if roulette_nest == -1:
		return
	if not roulette.is_empty() and not bool(roulette.done) and can_roulette_cash_out():
		roulette_cash_out()
	_close_roulette(true)


func _close_roulette(settle: bool) -> void:
	if roulette_nest == -1:
		return
	var r := roulette
	roulette_nest = -1
	roulette = {}
	if Hourglass.has_pause(PAUSE_GAMBLE):
		Hourglass.pop_pause(PAUSE_GAMBLE)
	Events.gamble_closed.emit(KIND_ROULETTE)
	if settle and bool(r.get("done", false)):
		GambleMath.settle(float(r.stake), float(r.paid_mult), KIND_ROULETTE)


func _open_vials() -> TrapDef:
	if roulette_nest == -1 or roulette.is_empty() or bool(roulette.done):
		return null
	var n := _roulette_nest_state(roulette_nest)
	if n == null or n.trap().roulette_mode != TrapDef.RouletteMode.VIALS:
		return null
	return n.trap()


func _max_round(t: TrapDef) -> int:
	var m := 0
	for j in t.roulette_rounds:
		m = maxi(m, j)
	return m


# Jedna fiolka: szansa warunkowa (slots - deadly - i) / (slots - i). Smierc konczy serie; po najwyzszym punkcie
# wyplaty – automatyczna wyplata; poza punktem wyplaty – nastepna fiolka od razu.
func _drink() -> void:
	var t := Run.nest(roulette_nest).trap()
	var i := int(roulette.drunk)
	var alive := Rng.roll(vial_chance(t, i))
	roulette.drunk = i + 1
	Events.vial_drunk.emit(roulette_nest, i + 1, alive)
	if not alive:
		_finish_roulette(false, 0.0, OUT_POISON, true)
	elif int(roulette.drunk) >= _max_round(t):
		_finish_roulette(true, vials_mult(int(roulette.drunk)), OUT_CASH_OUT, false)
	elif not t.roulette_rounds.has(int(roulette.drunk)):
		_drink()


# Skutki dla ofiary od razu (smierc: Dusza + Krew, nastroj; wygrana: ofiara odchodzi wolna), zuzycie, bet_resolved.
func _finish_roulette(won: bool, mult: float, outcome: StringName, kill: bool) -> void:
	var n := Run.nest(roulette_nest)
	var victim_id := n.victim_id()
	var matched := is_sin_match(roulette_nest)
	if kill:
		_kill(n)
		DemonShop.react_kill(matched)
	else:
		n.victim = {}
		Events.victim_released.emit(victim_id, roulette_nest)
	roulette.done = true
	roulette.won = won
	roulette.paid_mult = mult if won else 0.0
	roulette.outcome = outcome
	roulette.victim = &"died" if kill else &"released"
	Events.bet_resolved.emit(KIND_ROULETTE, won, {
		"nest_id": roulette_nest, "option": roulette.option, "stake": float(roulette.stake),
		"mult": float(roulette.paid_mult), "sand_delta": GambleMath.sand_delta(float(roulette.stake), float(roulette.paid_mult)),
		"outcome": outcome, "victim": roulette.victim, "victim_id": victim_id, "drunk": int(roulette.drunk),
	})
	TrapSystem.wear(roulette_nest)
