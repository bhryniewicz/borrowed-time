# Koperty i Karty Losu (autoload EnvelopeSystem, M4, Q5). Specyfikacja: docs/mechaniki/envelopes.md.
# Kupno (Krew / piasek), losowanie kart wg wag rzadkosci (Rng), odkrywanie po kolei w pauzie &"envelope",
# reka (Run.hand, hand_size slotow), uzycie karty, Kronika (Meta.record_card).
# Bez class_name (nazwa autoloadu). UI tylko czyta stan i wola intencje.
extends Node

const PAUSE := &"envelope"

const BLOCK_OK := &""
const BLOCK_UNKNOWN := &"unknown"
const BLOCK_LIFE_OVER := &"life_over"
const BLOCK_OPEN := &"open"
const BLOCK_EVENT_ONLY := &"event_only"
const BLOCK_EMPTY := &"empty"
const BLOCK_NO_BLOOD := &"no_blood"
const BLOCK_NO_SAND := &"no_sand"
const BLOCK_EMPTY_SLOT := &"empty_slot"
const BLOCK_NO_CARD := &"no_card"
const BLOCK_NO_REDRAW := &"no_redraw"
## Powod Hourglass.spend_sand przy przelosowaniu Czarnej.
const REDRAW_SAND_REASON := &"black_redraw"
## M7: Koperta-hazard (EnvelopeDef.gamble) pauzuje tym samym powodem co reszta hazardu (D-066).
const PAUSE_GAMBLE := GambleMath.PAUSE

## Otwarta Koperta (&"" = zamknieta).
var current_envelope: StringName = &""
## Karty juz odkryte w otwartej Kopercie (kolejnosc odkrycia).
var revealed: Array[StringName] = []
# Karty wylosowane przy otwarciu, jeszcze zakryte.
var _pending: Array[StringName] = []
## M7: Koperta-hazard – odkryta karta czekajaca na PRZYJMIJ / PRZELOSUJ (&"" = brak; efekt jeszcze nie dzialal).
var awaiting_card: StringName = &""
# Powod pauzy otwartej Koperty (&"envelope" albo &"gamble").
var _pause_reason: StringName = PAUSE


func _ready() -> void:
	Events.life_ended.connect(_on_life_ended)


# --- Oferta ---

func envelope_def(envelope_id: StringName) -> EnvelopeDef:
	return DB.envelope(envelope_id)


func card_def(card_id: StringName) -> FateCardDef:
	return DB.card(card_id)


## Koperty do kupienia (bez EVENT): najpierw za Krew, potem za piasek, rosnaco po cenie, potem po id.
func available_envelopes() -> Array[EnvelopeDef]:
	var out: Array[EnvelopeDef] = []
	for e in DB.all(&"envelopes"):
		var env := e as EnvelopeDef
		if env != null and env.price_type != EnvelopeDef.PriceType.EVENT:
			out.append(env)
	out.sort_custom(func(a: EnvelopeDef, b: EnvelopeDef) -> bool:
		if a.price_type != b.price_type:
			return a.price_type < b.price_type
		if not is_equal_approx(a.price, b.price):
			return a.price < b.price
		return String(a.id) < String(b.id))
	return out


## Cena: price x envelope_cost_mult; Krew w gore do calych; EVENT = 0; nieznana = -1.
func price(envelope_id: StringName) -> float:
	var env := envelope_def(envelope_id)
	if env == null:
		return -1.0
	match env.price_type:
		EnvelopeDef.PriceType.EVENT:
			return 0.0
		EnvelopeDef.PriceType.BLOOD:
			return float(ceili(env.price * Run.stat(&"envelope_cost_mult") - 0.0001))
	if env.price_ratio > 0.0:
		return env.price_ratio * Run.stat(&"start_sand") * Run.stat(&"envelope_cost_mult")  # M7: skala zycia (D-068)
	return env.price * Run.stat(&"envelope_cost_mult")


## Pula Koperty: karty z data/cards dozwolone w Kopercie, z efektem i nie-redundantne (bez posiadanych schematow/kluczy).
func card_pool(envelope_id: StringName) -> Array[FateCardDef]:
	var out: Array[FateCardDef] = []
	var env := envelope_def(envelope_id)
	if env == null:
		return out
	for c in DB.all(&"cards"):
		var card := c as FateCardDef
		if env.allows(card) and card.effect != null and not card.effect.is_redundant():
			out.append(card)
	return out


## Faktyczne szanse rzadkosci 1..7 (7 wartosci, suma 1; same zera = pusta pula). To pokazuje UI (uczciwy hazard):
## waga rzadkosci bez zadnej karty w puli = 0, reszta znormalizowana.
func rarity_chances(envelope_id: StringName) -> Array[float]:
	var env := envelope_def(envelope_id)
	if env == null:
		var zeros: Array[float] = []
		zeros.resize(FateCardDef.RARITY_MAX)
		zeros.fill(0.0)
		return zeros
	return _chances(env, card_pool(envelope_id))


## M7: szanse rzadkosci karty gwarantowanej (ostatniej) – tylko rzadkosci >= EnvelopeDef.guaranteed_rarity,
## znormalizowane; brak takich kart w puli -> najwyzsza dostepna. Same zera = brak gwarancji / pusta pula.
func guaranteed_chances(envelope_id: StringName) -> Array[float]:
	var env := envelope_def(envelope_id)
	var zeros: Array[float] = []
	zeros.resize(FateCardDef.RARITY_MAX)
	zeros.fill(0.0)
	if env == null or env.guaranteed_rarity <= 0:
		return zeros
	return _guaranteed(env, card_pool(envelope_id))


## M7: szansa kazdej karty puli w jednym losowaniu {card_id: p} (rzadkosc x waga w rzadkosci). Suma 1.
func card_chances(envelope_id: StringName) -> Dictionary:
	var env := envelope_def(envelope_id)
	if env == null:
		return {}
	var pool := card_pool(envelope_id)
	return _card_chances(_chances(env, pool), pool)


## M7 (Czarna Koperta, uczciwy hazard): {"good": p, "bad": p} – bad = szansa karty Przeklenstwa w jednym losowaniu.
func outcome_chances(envelope_id: StringName) -> Dictionary:
	var bad := 0.0
	var total := 0.0
	var cc := card_chances(envelope_id)
	for card_id: StringName in cc:
		total += float(cc[card_id])
		var card := card_def(card_id)
		if card != null and card.type == FateCardDef.Type.CURSE:
			bad += float(cc[card_id])
	return {"good": maxf(total - bad, 0.0), "bad": bad}


## M7: wartosc oczekiwana piasku z jednego losowania (suma p x CardEffect.sand_value()) – dla UI i testu EV.
func expected_sand(envelope_id: StringName) -> float:
	var ev := 0.0
	var cc := card_chances(envelope_id)
	for card_id: StringName in cc:
		var card := card_def(card_id)
		if card != null and card.effect != null:
			ev += float(cc[card_id]) * card.effect.sand_value()
	return ev


func _card_chances(rarity_p: Array[float], pool: Array[FateCardDef]) -> Dictionary:
	var out := {}
	for r in rarity_p.size():
		if rarity_p[r] <= 0.0:
			continue
		var bucket: Array[FateCardDef] = []
		for c in pool:
			if c.rarity == r + 1:
				bucket.append(c)
		var w := card_weights(bucket)
		var total := 0.0
		for x in w:
			total += x
		if total <= 0.0:
			continue
		for i in bucket.size():
			out[bucket[i].id] = float(out.get(bucket[i].id, 0.0)) + rarity_p[r] * w[i] / total
	return out


# --- Kupno i otwarcie ---

## &"" = mozna kupic; inaczej BLOCK_*. Tekst: tr("ENVELOPE_BLOCK_" + reason.to_upper()).
func buy_block_reason(envelope_id: StringName) -> StringName:
	var reason := _open_block_reason(envelope_id)
	if reason != BLOCK_OK:
		return reason
	var env := envelope_def(envelope_id)
	match env.price_type:
		EnvelopeDef.PriceType.EVENT:
			return BLOCK_EVENT_ONLY
		EnvelopeDef.PriceType.BLOOD:
			if Run.blood < int(price(envelope_id)):
				return BLOCK_NO_BLOOD
		EnvelopeDef.PriceType.SAND:
			# Jak HELP: zakup nie moze zakonczyc zycia (wymaga sand > cena).
			if Hourglass.sand <= price(envelope_id):
				return BLOCK_NO_SAND
	return BLOCK_OK


func can_buy(envelope_id: StringName) -> bool:
	return buy_block_reason(envelope_id) == BLOCK_OK


## Intencja kupna: placi (Krew albo piasek) i otwiera Koperte (open). false = nic sie nie stalo.
func buy(envelope_id: StringName) -> bool:
	if not can_buy(envelope_id):
		return false
	var env := envelope_def(envelope_id)
	var cost := price(envelope_id)
	if env.price_type == EnvelopeDef.PriceType.BLOOD:
		if not Run.spend_blood(int(cost), &"envelope"):
			return false
	elif not Hourglass.spend_sand(cost, &"envelope"):
		return false
	return _open(env)


## Darmowe otwarcie (zdarzenia, Lakowa). Losuje cala zawartosc od razu, push_pause(&"envelope"), envelope_opened.
func open(envelope_id: StringName) -> bool:
	if _open_block_reason(envelope_id) != BLOCK_OK:
		return false
	return _open(envelope_def(envelope_id))


func is_open() -> bool:
	return current_envelope != &""


## Ile kart czeka na odkrycie.
func pending_count() -> int:
	return _pending.size()


## Rzadkosc nastepnej zakrytej karty (zapowiedz) albo 0.
func next_rarity() -> int:
	if _pending.is_empty():
		return 0
	var card := card_def(_pending[0])
	return card.rarity if card != null else 0


## Czy nastepna karta to „rzadka” (rarity >= card_rare_threshold) – UI pokazuje zapowiedz przed odkryciem.
func is_next_rare() -> bool:
	var r := next_rarity()
	return r > 0 and r >= int(Run.stat(&"card_rare_threshold"))


## Intencja: odkrywa nastepna karte. Kolejnosc: Kronika -> card_drawn -> efekt (INSTANT/PERMANENT)
## albo reka (HAND; pelna reka -> card_lost). Zwraca id karty albo &"" (brak).
## M7 Koperta-hazard: po card_drawn karta czeka (awaiting_card, envelope_card_pending) na accept_card / redraw_card.
func reveal_next() -> StringName:
	if not is_open() or _pending.is_empty() or awaiting_card != &"":
		return &""
	var card_id: StringName = _pending.pop_front()
	revealed.append(card_id)
	Meta.record_card(card_id)
	Events.card_drawn.emit(card_id, revealed.size() - 1)
	var env := envelope_def(current_envelope)
	if env != null and env.gamble:
		awaiting_card = card_id
		Events.envelope_card_pending.emit(card_id, redraws_left())
		return card_id
	_resolve_card(card_id)
	return card_id


## M7: przelosowania Czarnej Koperty zostale w tym zyciu (Run.stat(&"black_redraws") - zuzyte).
func redraws_left() -> int:
	return maxi(int(Run.stat(&"black_redraws")) - Run.black_redraws_used, 0)


## M7: &"" = mozna przelosowac czekajaca karte. Kolejnosc: no_card, life_over, no_redraw, empty (pula),
## no_sand (piasek <= redraw_cost). Tekst: tr("ENVELOPE_BLOCK_" + reason.to_upper()).
func redraw_block_reason() -> StringName:
	if awaiting_card == &"":
		return BLOCK_NO_CARD
	if Hourglass.is_life_over():
		return BLOCK_LIFE_OVER
	if redraws_left() <= 0:
		return BLOCK_NO_REDRAW
	if card_pool(current_envelope).is_empty():
		return BLOCK_EMPTY
	if Hourglass.sand <= redraw_cost():
		return BLOCK_NO_SAND
	return BLOCK_OK


## M7: czy mozna przelosowac czekajaca karte (redraw_block_reason() == &"").
func can_redraw() -> bool:
	return redraw_block_reason() == BLOCK_OK


## M7 (D-065, decyzja autora 2026-10-27): koszt jednego przelosowania w otwartej Kopercie-hazardzie (0 = brak okna).
func redraw_cost() -> float:
	return redraw_cost_for(current_envelope) if current_envelope != &"" else 0.0


## Koszt przelosowania w danej Kopercie: max(black_redraw_cost_ratio x cena, podloga uczciwosci), w gore do pelnych s.
## Podloga = najmniejszy koszt, przy ktorym EV Koperty przy OPTYMALNEJ strategii (black_redraws przelosowan, kazde za
## ten koszt) <= max((1 - black_redraw_edge) x cena, EV jednego losowania). Liczona z card_chances i sand_value(),
## wiec trzyma sie przy kazdym perku (start_sand, envelope_cost_mult, curse_weight_mult) i kazdej puli kart.
func redraw_cost_for(envelope_id: StringName) -> float:
	var p := maxf(price(envelope_id), 0.0)
	var cost := maxf(Run.stat(&"black_redraw_cost_ratio") * p, _fair_redraw_floor(envelope_id, p))
	return ceilf(cost - 0.0001)


## M7: EV piasku Koperty przy optymalnej strategii przelosowan (pozostale redraws_left(), kazde za redraw_cost_for),
## koszty przelosowan wliczone. Bez przelosowan = expected_sand. Dla UI: uczciwa wartosc opcji PRZELOSUJ.
func expected_sand_with_redraw(envelope_id: StringName) -> float:
	var k := redraws_left()
	if k <= 0:
		return expected_sand(envelope_id)
	return redraw_value(_card_values(envelope_id), redraw_cost_for(envelope_id), k)


## Optymalna strategia: wartosc z k przelosowaniami za cost (V_0 = E[v], V_k = E[max(v, V_(k-1) - cost)]).
## values: [[p, v], ...]. Gracz przelosowuje karte o v < V_(k-1) - cost.
static func redraw_value(values: Array, cost: float, k: int) -> float:
	var v := 0.0
	for pv: Array in values:
		v += float(pv[0]) * float(pv[1])
	for i in maxi(k, 0):
		var nxt := 0.0
		for pv: Array in values:
			nxt += float(pv[0]) * maxf(float(pv[1]), v - cost)
		v = nxt
	return v


## Prog strategii optymalnej: przelosuj karte o wartosci < ten prog (przy k pozostalych przelosowaniach).
func redraw_threshold(envelope_id: StringName, k: int) -> float:
	return redraw_value(_card_values(envelope_id), redraw_cost_for(envelope_id), k - 1) - redraw_cost_for(envelope_id)


# [[p, sand_value], ...] z card_chances.
func _card_values(envelope_id: StringName) -> Array:
	var out: Array = []
	var cc := card_chances(envelope_id)
	for card_id: StringName in cc:
		var card := card_def(card_id)
		out.append([float(cc[card_id]), card.effect.sand_value() if card != null and card.effect != null else 0.0])
	return out


# Najmniejszy koszt (bisekcja), przy ktorym redraw_value <= cel; k = Run.stat(black_redraws) (najgorszy przypadek
# na zycie, wiec przelosowania rozlozone na kilka Kopert tez mieszcza sie w granicy).
func _fair_redraw_floor(envelope_id: StringName, p: float) -> float:
	var k := int(Run.stat(&"black_redraws"))
	var values := _card_values(envelope_id)
	if k <= 0 or values.is_empty():
		return 0.0
	var e1 := redraw_value(values, 0.0, 0)
	var target := maxf((1.0 - Run.stat(&"black_redraw_edge")) * p, e1)
	if redraw_value(values, 0.0, k) <= target:
		return 0.0
	var v_min := INF
	for pv: Array in values:
		v_min = minf(v_min, float(pv[1]))
	var lo := 0.0
	var hi := maxf(e1 - v_min, 0.0)
	for i in 60:
		var mid := (lo + hi) * 0.5
		if redraw_value(values, mid, k) <= target:
			hi = mid
		else:
			lo = mid
	return hi


## M7 Intencja PRZYJMIJ: czekajaca karta dziala (efekt / reka jak w reveal_next).
func accept_card() -> bool:
	if awaiting_card == &"":
		return false
	var card_id := awaiting_card
	awaiting_card = &""
	_resolve_card(card_id)
	return true


## M7 Intencja PRZELOSUJ: czekajaca karta przepada bez efektu (zostaje w Kronice), nowa karta z tej samej puli
## i z tymi samymi szansami (rarity_chances) -> card_drawn (ten sam index) -> znowu czeka. Zuzywa 1 przelosowanie
## i placi redraw_cost() (Hourglass.spend_sand(koszt, &"black_redraw")); zablokowane przy sand <= koszt (no_sand).
func redraw_card() -> bool:
	if not can_redraw():
		return false
	var env := envelope_def(current_envelope)
	var cost := redraw_cost()
	var card := _draw(env, card_pool(current_envelope))
	if card == null or not Hourglass.spend_sand(cost, REDRAW_SAND_REASON):
		return false
	Run.black_redraws_used += 1
	Events.black_redraw_used.emit(redraws_left())
	revealed[revealed.size() - 1] = card.id
	awaiting_card = card.id
	Meta.record_card(card.id)
	Events.card_drawn.emit(card.id, revealed.size() - 1)
	Events.envelope_card_pending.emit(card.id, redraws_left())
	return true


# Skutek odkrytej karty: INSTANT/PERMANENT = efekt, HAND = reka albo card_lost.
func _resolve_card(card_id: StringName) -> void:
	var card := card_def(card_id)
	if card == null:
		return
	if card.timing == FateCardDef.Timing.HAND:
		if Run.hand.size() < hand_capacity():
			Run.hand.append(card_id)
			Events.hand_changed.emit()
		else:
			Events.card_lost.emit(card_id)
	elif card.effect != null:
		card.effect.apply(Run, _source(card_id))


## Intencja zamkniecia: odkrywa reszte kart, pop_pause, envelope_closed.
func close() -> void:
	if is_open() and awaiting_card != &"":
		accept_card()
	while is_open() and not _pending.is_empty():
		reveal_next()
		if is_open() and awaiting_card != &"":
			accept_card()
	if is_open():
		_close()


# --- Reka ---

func hand_capacity() -> int:
	return int(Run.stat(&"hand_size"))


## Karta w slocie reki albo null.
func hand_card(slot: int) -> FateCardDef:
	if slot < 0 or slot >= Run.hand.size():
		return null
	return card_def(Run.hand[slot])


## &"" = mozna uzyc; BLOCK_EMPTY_SLOT, BLOCK_LIFE_OVER albo powod efektu (np. &"queue_full").
## Tekst: tr("CARD_BLOCK_" + reason.to_upper()).
func use_block_reason(slot: int) -> StringName:
	var card := hand_card(slot)
	if card == null or card.effect == null:
		return BLOCK_EMPTY_SLOT
	if Hourglass.is_life_over():
		return BLOCK_LIFE_OVER
	return card.effect.block_reason()


func can_use_card(slot: int) -> bool:
	return use_block_reason(slot) == BLOCK_OK


## Intencja: uzywa karty z reki. Efekt nieudany -> karta zostaje (false).
func use_card(slot: int) -> bool:
	if not can_use_card(slot):
		return false
	var card_id: StringName = Run.hand[slot]
	if not hand_card(slot).effect.apply(Run, _source(card_id)):
		return false
	Run.hand.remove_at(slot)
	Events.card_used.emit(card_id, slot)
	Events.hand_changed.emit()
	return true


## Intencja: odrzuca karte z reki (robi miejsce). Karta zostaje w Kronice.
func discard_card(slot: int) -> bool:
	if slot < 0 or slot >= Run.hand.size():
		return false
	var card_id: StringName = Run.hand[slot]
	Run.hand.remove_at(slot)
	Events.card_discarded.emit(card_id, slot)
	Events.hand_changed.emit()
	return true


# --- Losowanie ---

## Jedno losowanie karty z Koperty (bez skutkow poza Rng): rzadkosc wg rarity_chances, potem karta
## rowno sposrod kart tej rzadkosci w puli. &"" = pusta pula.
func draw_card(envelope_id: StringName) -> StringName:
	var env := envelope_def(envelope_id)
	if env == null:
		return &""
	var card := _draw(env, card_pool(envelope_id))
	return card.id if card != null else &""


func _draw(env: EnvelopeDef, pool: Array[FateCardDef], chances: Array[float] = []) -> FateCardDef:
	var i := Rng.pick_weighted(chances if not chances.is_empty() else _chances(env, pool))
	if i < 0:
		return null
	var bucket: Array[FateCardDef] = []
	for c in pool:
		if c.rarity == i + 1:
			bucket.append(c)
	if bucket.is_empty():
		return null
	return bucket[_pick_in_bucket(bucket)]


## Indeks karty w obrebie rzadkosci: wagi = 1, Przeklenstwa = Run.stat(curse_weight_mult) (M5).
## Przy mnozniku 1 – zwykle losowanie rowne (jak w M4).
func _pick_in_bucket(bucket: Array[FateCardDef]) -> int:
	var mult := Run.stat(&"curse_weight_mult")
	if is_equal_approx(mult, 1.0):
		return Rng.randi_range(0, bucket.size() - 1)
	var i := Rng.pick_weighted(card_weights(bucket))
	return i if i >= 0 else Rng.randi_range(0, bucket.size() - 1)


## Wagi kart jednej rzadkosci (Przeklenstwa * curse_weight_mult). Dla UI: szansa karty w rzadkosci = waga / suma.
func card_weights(bucket: Array[FateCardDef]) -> Array[float]:
	var mult := Run.stat(&"curse_weight_mult")
	var out: Array[float] = []
	for c in bucket:
		out.append(mult if c.type == FateCardDef.Type.CURSE else 1.0)
	return out


func _chances(env: EnvelopeDef, pool: Array[FateCardDef]) -> Array[float]:
	var out: Array[float] = []
	out.resize(FateCardDef.RARITY_MAX)
	out.fill(0.0)
	var total := 0.0
	for i in mini(env.rarity_weights.size(), FateCardDef.RARITY_MAX):
		var w := maxf(env.rarity_weights[i], 0.0)
		if w <= 0.0:
			continue
		for c in pool:
			if c.rarity == i + 1:
				out[i] = w
				total += w
				break
	if total > 0.0:
		for i in out.size():
			out[i] /= total
	return out


# M7: rzadkosci >= guaranteed_rarity z waga Koperty (waga 0 -> 1, zeby gwarancja nie znikala), znormalizowane;
# brak kart takich rzadkosci w puli -> najwyzsza rzadkosc obecna w puli.
func _guaranteed(env: EnvelopeDef, pool: Array[FateCardDef]) -> Array[float]:
	var out: Array[float] = []
	out.resize(FateCardDef.RARITY_MAX)
	out.fill(0.0)
	var present: Array[bool] = []
	present.resize(FateCardDef.RARITY_MAX)
	present.fill(false)
	for c in pool:
		if c.rarity >= 1 and c.rarity <= FateCardDef.RARITY_MAX:
			present[c.rarity - 1] = true
	var total := 0.0
	for r in range(env.guaranteed_rarity, FateCardDef.RARITY_MAX + 1):
		if present[r - 1]:
			var w := env.rarity_weights[r - 1] if r - 1 < env.rarity_weights.size() else 0.0
			out[r - 1] = w if w > 0.0 else 1.0
			total += out[r - 1]
	if total <= 0.0:
		for r in range(FateCardDef.RARITY_MAX, 0, -1):
			if present[r - 1]:
				out[r - 1] = 1.0
				return out
		return out
	for i in out.size():
		out[i] /= total
	return out


# --- Wewnetrzne ---

func _open_block_reason(envelope_id: StringName) -> StringName:
	if envelope_def(envelope_id) == null:
		return BLOCK_UNKNOWN
	if Hourglass.is_life_over():
		return BLOCK_LIFE_OVER
	if is_open():
		return BLOCK_OPEN
	if card_pool(envelope_id).is_empty():
		return BLOCK_EMPTY
	return BLOCK_OK


# Losuje card_count kart. Karta PERMANENT wypada z puli po wylosowaniu (bez dubli schematu/klucza w jednej Kopercie).
func _open(env: EnvelopeDef) -> bool:
	var pool := card_pool(env.id)
	_pending.clear()
	revealed.clear()
	for i in env.card_count:
		var guaranteed: Array[float] = []
		if env.guaranteed_rarity > 0 and i == env.card_count - 1:
			guaranteed = _guaranteed(env, pool)  # M7: ostatnia karta gwarantowana (Lakowa: Legendarna)
		var card := _draw(env, pool, guaranteed)
		if card == null:
			break
		_pending.append(card.id)
		if card.timing == FateCardDef.Timing.PERMANENT:
			pool.erase(card)
	current_envelope = env.id
	awaiting_card = &""
	_pause_reason = PAUSE_GAMBLE if env.gamble else PAUSE
	Hourglass.push_pause(_pause_reason)
	Events.envelope_opened.emit(env.id, _pending.size())
	return true


func _close() -> void:
	var envelope_id := current_envelope
	current_envelope = &""
	awaiting_card = &""
	_pending.clear()
	if Hourglass.has_pause(_pause_reason):
		Hourglass.pop_pause(_pause_reason)
	Events.envelope_closed.emit(envelope_id)


func _source(card_id: StringName) -> StringName:
	return StringName("card:%s" % card_id)


## Nowe zycie (LifeSystem.start_new_life): zamyka Koperte bez odkrywania, zdejmuje wszystkie pauzy &"envelope".
func reset() -> void:
	if is_open():
		_close()
	revealed.clear()
	while Hourglass.has_pause(PAUSE):
		Hourglass.pop_pause(PAUSE)


# Koniec zycia (np. klatwa AddSand w trakcie odkrywania): Koperta sie zamyka, zakryte karty przepadaja.
func _on_life_ended() -> void:
	if is_open():
		_close()
