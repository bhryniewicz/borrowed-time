# Wspolna matematyka hazardu (M7, docs/mechaniki/gamble.md). Bez stanu – same funkcje statyczne,
# uzywane przez ResolveSystem (Ruletka, Zaklad o Probe), GambleSystem (Gra z Demonem, Ostatnia Szansa) i UI.
# Zasada: jedna liczba dla UI i rzutu – mnoznik liczony tu, rzut z tej samej szansy.
class_name GambleMath
extends RefCounted

## Jeden powod pauzy dla wszystkich okien hazardu (D-066). Zmiana P-047 = tylko to miejsce.
const PAUSE := &"gamble"
const MULT_EPS := 0.000001

const BLOCK_OK := &""
const BLOCK_LIFE_OVER := &"life_over"
const BLOCK_STAKE_LOW := &"stake_low"
const BLOCK_STAKE_HIGH := &"stake_high"
const BLOCK_NO_SAND := &"no_sand"


## Zaokraglenie mnoznika w dol do 0.01 (na korzysc demona; wyswietlana liczba = liczba w kodzie).
static func floor2(x: float) -> float:
	return floorf(x * 100.0 + MULT_EPS) / 100.0


## Mnoznik wyplaty dla wygranej z szansa chance: floor2((1 - edge) / chance). 0 przy chance <= 0.
static func payout_mult(chance: float, edge: float) -> float:
	if chance <= 0.0:
		return 0.0
	return floor2((1.0 - edge) / chance)


## Mnoznik z uczciwego mnoznika tabeli: floor2(fair x (1 - edge)).
static func table_mult(fair_mult: float, edge: float) -> float:
	if fair_mult <= 0.0:
		return 0.0
	return floor2(fair_mult * (1.0 - edge))


## Minimalna stawka: min(gamble_stake_min, floor(piasek)).
static func stake_min() -> float:
	return minf(Run.stat(&"gamble_stake_min"), floorf(Hourglass.sand))


## Maksymalna stawka: floor(piasek x gamble_stake_max_ratio). Przy 1.0 stawka moze zabic (D-065).
static func stake_max() -> float:
	return floorf(Hourglass.sand * Run.stat(&"gamble_stake_max_ratio"))


## Krok stawki w UI (-/+).
static func stake_step() -> float:
	return Run.stat(&"gamble_stake_step")


## Przycina stawke do [stake_min, stake_max].
static func clamp_stake(stake: float) -> float:
	return clampf(stake, stake_min(), stake_max())


## &"" = stawka poprawna; inaczej BLOCK_*. Tekst: tr("GAMBLE_BLOCK_" + reason.to_upper()).
static func stake_block_reason(stake: float) -> StringName:
	if Hourglass.is_life_over():
		return BLOCK_LIFE_OVER
	if stake > Hourglass.sand:
		return BLOCK_NO_SAND
	if stake_max() < 1.0:
		return BLOCK_NO_SAND
	if stake > stake_max() + MULT_EPS:
		return BLOCK_STAKE_HIGH
	if stake < stake_min() - MULT_EPS or stake <= 0.0:
		return BLOCK_STAKE_LOW
	return BLOCK_OK


## Zmiana piasku po rozliczeniu: stawka x mnoznik - stawka (przegrana = -stawka).
static func sand_delta(stake: float, mult: float) -> float:
	return stake * mult - stake


## Rozlicza piasek przy zamknieciu okna (zasada wspolna: wynik widac, potem piasek).
## Przegrana moze zabic (add_sand przycina do 0 -> life_ended). Odbicie -> Events.backfire(stawka).
static func settle(stake: float, mult: float, reason: StringName) -> float:
	var delta := sand_delta(stake, mult)
	if Hourglass.is_life_over() or is_zero_approx(delta):
		return 0.0
	if delta < 0.0:
		Events.backfire.emit(-delta)
	Hourglass.add_sand(delta, reason)
	return delta


## Szanse i mnozniki tabeli przy marzy: [{id, kind, label_key, chance, mult}], ta sama kolejnosc co outcomes.
static func table_outcomes(table: GambleTableDef, edge: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if table == null:
		return out
	var p := table.chances()
	for i in table.outcomes.size():
		var o := table.outcomes[i]
		out.append({
			"id": o.id, "kind": o.kind, "label_key": o.label_key, "chance": p[i],
			"mult": table_mult(o.fair_mult, edge) if o.pays() else 0.0,
		})
	return out


## EV (zwrot na 1 s stawki) z listy wynikow: suma chance x mult.
static func outcomes_ev(outcomes: Array[Dictionary]) -> float:
	var ev := 0.0
	for o in outcomes:
		ev += float(o.chance) * float(o.mult)
	return ev


## Szansa wygranej z listy wynikow (suma chance wynikow z mult > 0).
static func outcomes_win_chance(outcomes: Array[Dictionary]) -> float:
	var p := 0.0
	for o in outcomes:
		if float(o.mult) > 0.0:
			p += float(o.chance)
	return p
