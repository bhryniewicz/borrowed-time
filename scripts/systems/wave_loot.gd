# Pula fali (decyzja autora 29.12.2026: lupy z zabojstw dopiero po fali) · ROBOCZE.
# Przelacznik phase.loot.pay_after_wave: true = waluty z zabojstw (premia Deszczu monet, Dusze Separatora) czekaja tu do
# konca fali albo hordy i wchodza na liczniki razem z zaplata (PhaseSystem._pay_entry -> wave_paid.loot, loot_sources);
# false = od razu do licznikow. Poza walka zawsze od razu. Zycie zakonczone w srodku fali: pula przepada.
# Stan = pole PhaseSystem.loot (zapis zycia: SaveCodec); snapshot run.phase.wave_loot {waluta: ile}.
extends RefCounted

## {zrodlo: {waluta: ile}} w kolejnosci pierwszego lupu.
var by_source: Dictionary = {}


static func after_wave() -> bool:
	return bool(DB.balance.get_value("phase.loot.pay_after_wave", false))


## Lup z zabojstwa: do puli albo prosto do licznikow.
func add(currency: StringName, amount: int, source: StringName, machine: int = -1) -> void:
	if amount <= 0:
		return
	if not after_wave() or not Run.phase.is_fighting():
		Run.earn(currency, amount, source, machine)
		return
	var row: Dictionary = by_source.get_or_add(String(source), {})
	row[String(currency)] = int(row.get(String(currency), 0)) + amount


func totals() -> Dictionary:
	var out := {}
	for row: Dictionary in by_source.values():
		for cur: String in row:
			out[cur] = int(out.get(cur, 0)) + int(row[cur])
	return out


## Wyplata calej puli (currency_changed z pierwotnym zrodlem). Zwraca wyplacone {zrodlo: {waluta: ile}}.
func pay_out() -> Dictionary:
	var paid := by_source
	by_source = {}
	for source: String in paid:
		for cur: String in paid[source]:
			Run.earn(StringName(cur), int(paid[source][cur]), StringName(source))
	return paid
