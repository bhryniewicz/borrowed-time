# Hazard poza pulapkami (autoload GambleSystem, M7): Gra z Demonem (minimalne zdarzenie, D-068) i Ostatnia Szansa
# (D-067). Ruletka i Zaklad o Probe zyja w ResolveSystem, Czarna/Lakowa w EnvelopeSystem; wspolna matematyka: GambleMath.
# Bez class_name (nazwa autoloadu). Inne systemy NIE odwoluja sie do GambleSystem po nazwie (dziala tez przed wpisem
# w project.godot; LifeSystem resetuje go po sciezce). Specyfikacja: docs/mechaniki/gamble.md.
extends Node

const KIND_DEMON_GAME := &"demon_game"
const KIND_LAST_CHANCE := &"last_chance"
const DEMON_TABLE := &"demon_game"
const REWARD_SCARS := &"scars"
const REWARD_SAND := &"sand"

const BLOCK_CLOSED := &"closed"
const BLOCK_NO_OFFER := &"no_offer"
const BLOCK_OPEN := &"open"
const BLOCK_PLAYED := &"played"
const BLOCK_USED := &"used"
const BLOCK_NO_ALARM := &"no_alarm"
const BLOCK_OPTION := &"option"
const BLOCK_NO_TABLE := &"no_table"
## Otwarte inne okno decyzji (Budowa, Proba, Ruletka, Koperta, wybor klasy) – nie da sie przyjac oferty / Ostatniej Szansy.
const BLOCK_WINDOW_OPEN := &"window_open"

# Okna decyzji innych systemow: [sciezka autoloadu, metoda bool] (po sciezce – dziala tez z instancjami w testach).
const _OTHER_WINDOWS: Array = [
	[^"/root/TrapSystem", &"is_build_open"],
	[^"/root/ResolveSystem", &"is_trial_open"],
	[^"/root/ResolveSystem", &"is_roulette_open"],
	[^"/root/EnvelopeSystem", &"is_open"],
	[^"/root/ConversionSystem", &"is_choice_open"],
]

## Otwarte okno: &"" / KIND_DEMON_GAME / KIND_LAST_CHANCE.
var open_kind: StringName = &""
## Wynik w otwartym oknie ({} = jeszcze bez rzutu). Gra z Demonem: stake, outcome (id), kind, mult, won, envelope_id.
## Ostatnia Szansa: reward, won, scar_mult.
var result: Dictionary = {}
## s czasu gry, przez ktore oferta Gry z Demonem jeszcze czeka (0 = brak oferty).
var offer_left: float = 0.0
## Oferty w tym zyciu (limit demon_game_per_life).
var offers_this_life: int = 0
# s czasu gry od ostatniego rzutu na oferte.
var _offer_timer: float = 0.0
# Ostatnio wyslany stan last_chance_available.
var _lc_available: bool = false


func _ready() -> void:
	Events.life_ended.connect(_on_life_ended)
	Events.alarm_started.connect(_refresh_last_chance)
	Events.alarm_ended.connect(_refresh_last_chance)
	# Okna decyzji zmieniaja dostepnosc Ostatniej Szansy (bramka any_decision_window_open).
	for sig: Signal in [Events.build_opened, Events.build_closed, Events.trial_opened, Events.trial_closed,
			Events.gamble_opened, Events.gamble_closed, Events.envelope_opened, Events.envelope_closed,
			Events.class_choice_opened, Events.class_choice_closed]:
		sig.connect(_on_window_changed)


func _process(delta: float) -> void:
	if Hourglass.is_paused() or Hourglass.is_life_over():
		return
	tick(delta)


## Czas gry (bez pauz): odlicza oferte i rzuca na nowa co demon_game_interval_s (Rng, szansa demon_game_chance).
func tick(delta: float) -> void:
	if offer_left > 0.0:
		offer_left -= delta
		if offer_left <= 0.0:
			offer_left = 0.0
			Events.demon_game_expired.emit()
		return
	if open_kind != &"" or offers_this_life >= int(Run.stat(&"demon_game_per_life")):
		return
	if Hourglass.life_time < Run.stat(&"demon_game_min_life_s"):
		return
	_offer_timer += delta
	var interval := Run.stat(&"demon_game_interval_s")
	while _offer_timer >= interval and offer_left <= 0.0:
		_offer_timer -= interval
		if Rng.roll(Run.stat(&"demon_game_chance")):
			_offer()


func is_open() -> bool:
	return open_kind != &""


## Wspolna bramka hazardu: czy otwarte jest JAKIEKOLWIEK okno decyzji (Budowa, Proba, Ruletka, Koperta,
## wybor klasy albo okno GambleSystem). Gdy true – oferty Gry z Demonem i Ostatniej Szansy nie da sie otworzyc.
func any_decision_window_open() -> bool:
	return is_open() or other_window_open()


## Jak any_decision_window_open, ale bez okna samego GambleSystem.
func other_window_open() -> bool:
	for w: Array in _OTHER_WINDOWS:
		var n := get_node_or_null(w[0] as NodePath)
		if n != null and n.has_method(w[1]) and bool(n.call(w[1])):
			return true
	return false


# --- Gra z Demonem ---

func has_offer() -> bool:
	return offer_left > 0.0


func demon_table() -> GambleTableDef:
	return DB.gamble_table(DEMON_TABLE)


## Kurs Gry z Demonem – JEDYNE zrodlo dla UI i rzutu: {"chance" (wygrana), "mult" (najwyzszy), "ev",
## "outcomes": [{id, kind, label_key, chance, mult}]}. Marza Balance.demon_game_edge. {} = brak tabeli.
func demon_game_odds() -> Dictionary:
	var t := demon_table()
	if t == null:
		return {}
	var outs := GambleMath.table_outcomes(t, Run.stat(&"demon_game_edge"))
	var best := 0.0
	for o in outs:
		best = maxf(best, float(o.mult))
	return {"chance": GambleMath.outcomes_win_chance(outs), "mult": best, "ev": GambleMath.outcomes_ev(outs), "outcomes": outs}


## &"" = mozna przyjac oferte Gry z Demonem (open_demon_game). Oferta wisi dalej mimo blokady.
## Kolejnosc: life_over, no_offer, open (okno GambleSystem), window_open (inne okno decyzji), no_table.
func demon_offer_block_reason() -> StringName:
	if Hourglass.is_life_over():
		return GambleMath.BLOCK_LIFE_OVER
	if not has_offer():
		return BLOCK_NO_OFFER
	if is_open():
		return BLOCK_OPEN
	if other_window_open():
		return BLOCK_WINDOW_OPEN
	if demon_table() == null:
		return BLOCK_NO_TABLE
	return GambleMath.BLOCK_OK


func can_open_demon_game() -> bool:
	return demon_offer_block_reason() == GambleMath.BLOCK_OK


## Intencja: otwiera oferte (pauza &"gamble"). Oferta zuzyta. false (oferta zostaje) przy demon_offer_block_reason != &"".
func open_demon_game() -> bool:
	if not can_open_demon_game():
		return false
	offer_left = 0.0
	_open(KIND_DEMON_GAME)
	return true


## Intencja: odrzuca oferte bez gry.
func decline_demon_game() -> bool:
	if not has_offer():
		return false
	offer_left = 0.0
	Events.demon_game_expired.emit()
	return true


## &"" = mozna zagrac za te stawke.
func demon_game_block_reason(stake: float) -> StringName:
	if open_kind != KIND_DEMON_GAME:
		return BLOCK_CLOSED
	if not result.is_empty():
		return BLOCK_PLAYED
	if demon_table() == null:
		return BLOCK_NO_TABLE
	return GambleMath.stake_block_reason(stake)


## Intencja: rzut Koscia Demona (Rng.pick_weighted z szans tabeli). Skutki (piasek, Przeklenstwo, Koperta) przy close.
func play_demon_game(stake: float) -> bool:
	if demon_game_block_reason(stake) != GambleMath.BLOCK_OK:
		return false
	var odds := demon_game_odds()
	Events.bet_placed.emit(KIND_DEMON_GAME, stake, 0, float(odds.chance), float(odds.mult))
	var outs: Array = odds.outcomes
	var weights: Array[float] = []
	for o in outs:
		weights.append(float(o.chance))
	var i := Rng.pick_weighted(weights)
	var o: Dictionary = outs[i]
	var def: GambleOutcome = demon_table().outcomes[i]
	var won := float(o.mult) > 0.0
	result = {
		"stake": stake, "outcome": o.id, "kind": int(o.kind), "mult": float(o.mult), "won": won,
		"envelope_id": def.envelope_id if def.kind == GambleOutcome.Kind.ENVELOPE else &"",
		"curse_card": _pick_curse() if def.kind == GambleOutcome.Kind.CURSE else &"",
	}
	Events.bet_resolved.emit(KIND_DEMON_GAME, won, {
		"stake": stake, "mult": float(o.mult), "sand_delta": GambleMath.sand_delta(stake, float(o.mult)),
		"outcome": o.id, "envelope_id": result.envelope_id, "curse_card": result.curse_card,
	})
	return true


# Losowa karta Przeklenstwa z efektem (rowno, Rng); &"" = brak w danych.
func _pick_curse() -> StringName:
	var curses: Array[FateCardDef] = []
	for c in DB.all(&"cards"):
		var card := c as FateCardDef
		if card != null and card.type == FateCardDef.Type.CURSE and card.effect != null:
			curses.append(card)
	if curses.is_empty():
		return &""
	return curses[Rng.randi_range(0, curses.size() - 1)].id


# --- Ostatnia Szansa ---

## &"" = mozna otworzyc: alarm, zycie trwa, nieuzyta w tym zyciu, brak innego okna.
## Kolejnosc: life_over, used, open (okno GambleSystem), window_open (inne okno decyzji), no_alarm.
func last_chance_block_reason() -> StringName:
	if Hourglass.is_life_over():
		return GambleMath.BLOCK_LIFE_OVER
	if not Run.last_chance.is_empty():
		return BLOCK_USED
	if is_open():
		return BLOCK_OPEN
	if other_window_open():
		return BLOCK_WINDOW_OPEN
	if not Hourglass.is_alarm():
		return BLOCK_NO_ALARM
	return GambleMath.BLOCK_OK


func can_last_chance() -> bool:
	return last_chance_block_reason() == GambleMath.BLOCK_OK


## Kurs Ostatniej Szansy – to samo w UI i w rzucie: {"chance", "scars_now", "scars_win", "scars_lose",
## "sand_win", "ev" (Blizny, wariant x2)}. Rozliczenie Blizn: LifeSystem.settle_life (floor, po minimum).
func last_chance_odds() -> Dictionary:
	var now := _preview_scars()
	var p := Run.stat(&"last_chance_win_chance")
	var win_m := Run.stat(&"last_chance_win_scar_mult")
	var lose_m := Run.stat(&"last_chance_loss_scar_mult")
	return {
		"chance": p, "scars_now": now, "scars_win": floori(now * win_m + 0.000001),
		"scars_lose": floori(now * lose_m + 0.000001), "sand_win": Run.stat(&"last_chance_win_sand"),
		"win_scar_mult": win_m, "loss_scar_mult": lose_m, "ev": p * win_m + (1.0 - p) * lose_m,
	}


## Intencja: otwiera okno Ostatniej Szansy (pauza &"gamble").
func open_last_chance() -> bool:
	if not can_last_chance():
		return false
	_open(KIND_LAST_CHANCE)
	return true


## Intencja: rzut. reward = &"scars" (wygrana: Blizny zycia x2) albo &"sand" (wygrana: +last_chance_win_sand s).
## Przegrana: Blizny zycia x last_chance_loss_scar_mult. Zapis w Run.last_chance (raz na zycie).
func play_last_chance(reward: StringName) -> bool:
	if open_kind != KIND_LAST_CHANCE or not result.is_empty():
		return false
	if reward != REWARD_SCARS and reward != REWARD_SAND:
		return false
	var odds := last_chance_odds()
	Events.bet_placed.emit(KIND_LAST_CHANCE, float(odds.scars_now), reward, float(odds.chance),
		float(odds.win_scar_mult) if reward == REWARD_SCARS else 1.0)
	var won := Rng.roll(float(odds.chance))
	var scar_mult := 1.0
	if not won:
		scar_mult = float(odds.loss_scar_mult)
	elif reward == REWARD_SCARS:
		scar_mult = float(odds.win_scar_mult)
	Run.last_chance = {"used": true, "won": won, "reward": reward, "scar_mult": scar_mult}
	result = {"reward": reward, "won": won, "scar_mult": scar_mult}
	Events.bet_resolved.emit(KIND_LAST_CHANCE, won, {
		"reward": reward, "scar_mult": scar_mult, "scars_now": int(odds.scars_now),
		"sand_delta": float(odds.sand_win) if won and reward == REWARD_SAND else 0.0,
	})
	Events.last_chance_used.emit(won, reward)
	_refresh_last_chance()
	return true


# --- Zamkniecie i stan ---

## Zamyka otwarte okno: rozlicza (piasek, Przeklenstwo, Koperta), pop_pause, gamble_closed.
func close() -> void:
	_close(true)


func _close(settle: bool) -> void:
	if open_kind == &"":
		return
	var kind := open_kind
	var r := result
	open_kind = &""
	result = {}
	if Hourglass.has_pause(GambleMath.PAUSE):
		Hourglass.pop_pause(GambleMath.PAUSE)
	Events.gamble_closed.emit(kind)
	if not settle or r.is_empty():
		_refresh_last_chance()
		return
	match kind:
		KIND_DEMON_GAME:
			GambleMath.settle(float(r.stake), float(r.mult), KIND_DEMON_GAME)
			if StringName(r.curse_card) != &"" and not Hourglass.is_life_over():
				var card := DB.card(StringName(r.curse_card))
				Meta.record_card(card.id)
				card.effect.apply(Run, StringName("card:%s" % card.id))
			if StringName(r.envelope_id) != &"" and not Hourglass.is_life_over():
				_open_envelope(StringName(r.envelope_id))
		KIND_LAST_CHANCE:
			if bool(r.won) and r.reward == REWARD_SAND:
				Hourglass.add_sand(Run.stat(&"last_chance_win_sand"), KIND_LAST_CHANCE)
	_refresh_last_chance()


func _open(kind: StringName) -> void:
	open_kind = kind
	result = {}
	Hourglass.push_pause(GambleMath.PAUSE)
	Events.gamble_opened.emit(kind, {})


func _offer() -> void:
	offers_this_life += 1
	offer_left = Run.stat(&"demon_game_offer_s")
	Events.demon_game_offered.emit(offer_left)


# EnvelopeSystem/LifeSystem po sciezce (dziala tez w testach z instancja skryptu).
func _open_envelope(envelope_id: StringName) -> void:
	var es := get_node_or_null(^"/root/EnvelopeSystem")
	if es != null:
		es.call(&"open", envelope_id)


func _preview_scars() -> int:
	var ls := get_node_or_null(^"/root/LifeSystem")
	return int(ls.call(&"preview_scars")) if ls != null else 0


func _on_window_changed(_a: Variant = null, _b: Variant = null) -> void:
	_refresh_last_chance()


func _refresh_last_chance(_a: Variant = null) -> void:
	var now := can_last_chance()
	if now != _lc_available:
		_lc_available = now
		Events.last_chance_available.emit(now)


## Nowe zycie (LifeSystem po sciezce): zamyka okno bez rozliczenia, zeruje oferty.
func reset() -> void:
	_close(false)
	offer_left = 0.0
	offers_this_life = 0
	_offer_timer = 0.0
	_lc_available = false
	_refresh_last_chance()


func _on_life_ended() -> void:
	_close(false)
	offer_left = 0.0
	_refresh_last_chance()
