# Zaokraglanie walut (F8) i wspolna tolerancja liczenia. Bez instancji.
# Rozstrzyganie cykli dawnych Maszyn (Wyrok, Pokuta, Proba) usuniete 26.12.2026 – Maszyny to pulapki, placi
# PhaseSystem za oczyszczona fale. pays(), RULE_*, ROLE_* i coil_role() to namiastka dla scripts/ui (druk Maszyny,
# plakietka stwora) – do usuniecia, gdy UI przestanie je czytac.
class_name ResolveSystem
extends RefCounted

## Tolerancja zaokraglen (stala techniczna).
const EPS := 0.000001
const RULE_COIL: StringName = &"coil_fixed"
const RULE_JAR: StringName = &"jar_backfire"
const ROLE_DIE: StringName = &"die"
const ROLE_LIVE: StringName = &"live"


## Zaokraglenie walut do wielokrotnosci resolve.round_to (F8); jedno miejsce w kodzie.
## round_mode: nearest (polowki w gore) | up | down. 0 zostaje 0.
static func round_currency(value: float) -> int:
	var step := float(DB.balance.get_value("resolve.round_to", 1))
	if step <= 0.0 or value <= 0.0:
		return maxi(0, roundi(value))
	var q := value / step
	match str(DB.balance.get_value("resolve.round_mode", "nearest")):
		"up":
			q = ceilf(q - EPS)
		"down":
			q = floorf(q + EPS)
		_:
			q = floorf(q + 0.5 + EPS)
	return int(q * step)


## Namiastka dla UI: Maszyny nic nie placa.
static func pays() -> bool:
	return false


## Namiastka dla UI: dawnych Maszyn seryjnych nie ma.
static func coil_role(_idx: int, _n: int) -> StringName:
	return &""
