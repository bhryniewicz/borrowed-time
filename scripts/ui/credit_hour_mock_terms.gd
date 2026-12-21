# CreditHourMockTerms – warunki pożyczki na makietach „Godziny na kredyt” (21.12.2026, DO DECYZJI AUTORA). Kwota i limit
# są prawdziwe (`counter.credit_sand_s`, `counter.credit_limit`). Spłaty w grze NIE MA (efekt sand_on_credit =
# planned), więc makieta składa PROPOZYCJĘ z istniejących liczb balansu: odsetki i termin z karty Pożyczka Demona
# (`cards.loan_*`), droższe raty z Długiej Nocy (`cards.long_night_mult`), wycena w Krwi z Fiolki Godziny
# (`counter.hour_vial_*`). Po decyzji liczyć to ma Mechanik (snapshot), a ten plik znika.
class_name CreditHourMockTerms
extends RefCounted

const PARTS := 3  # MAKIETA: liczba rat (brak w danych)


static func _v(path: String) -> float:
	return float(DB.balance.get_value(path, 0.0))


## Pożyczony piasek (s).
static func give_s() -> float:
	return _v("counter.credit_sand_s")


static func limit() -> int:
	return int(_v("counter.credit_limit"))


## Mnożnik długu Pożyczki Demona (150 / 120 = 1,25).
static func rate() -> float:
	return absf(_v("cards.loan_take_s")) / _v("cards.loan_give_s")


static func after_s() -> float:
	return _v("cards.loan_after_s")


## Spłata jednorazowa w piasku (s) za `n` godzin.
static func pay_s(n := 1) -> float:
	return give_s() * rate() * n


## Rata przy spłacie w PARTS ratach (s).
static func part_s() -> float:
	return give_s() * _v("cards.long_night_mult") / PARTS


## Spłata w Krwi: tyle piasku po cenie Fiolki Godziny, z odsetkami.
static func pay_blood() -> int:
	return int(_v("counter.hour_vial_cost") * give_s() / _v("counter.hour_vial_sand_s") * rate())


## (c) O ile % szybciej spada piasek przy `n` odważnikach.
static func faster_pct(n := 1) -> int:
	return roundi((rate() - 1.0) * 100.0) * n


## (c) Po jakim czasie szybszy piasek spłaci dług (s) – taki sam dla każdego n.
static func faster_for_s() -> float:
	return pay_s() / (rate() - 1.0)


static func mmss(s: float) -> String:
	return Hourglass.format_seconds(roundi(s))


## Wspólne pola tekstów.
static func args(n := 1) -> Dictionary:
	return {"now": mmss(give_s() * n), "pay": mmss(pay_s(n)), "after": mmss(after_s()), "blood": pay_blood(),
		"part": mmss(part_s()), "parts": PARTS, "total": mmss(part_s() * PARTS), "pct": faster_pct(n),
		"for": mmss(faster_for_s())}
