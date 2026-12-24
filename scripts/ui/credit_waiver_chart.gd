# CreditWaiverChart – losowanie na aneksie „Umorzenie kary”: to samo notowanie co na aneksie raportu
# (SummaryGambleChart), tylko odczytane jako kara: górna szyna = kara umorzona (0), dolna = kara po przegranej, metka
# pokazuje karę w tej chwili. Wynik przychodzi z zewnątrz.
class_name CreditWaiverChart
extends SummaryGambleChart


## `amount` – kara z druku, `loss` – kara po przegranej (same liczby), `chance` – szansa umorzenia w procentach.
func _init(amount: int, loss: int, chance: int) -> void:
	super({"stake": amount, "win": loss, "chance": chance})


func _outcome(_amount: String, chance: int, y: float) -> Control:
	return super("0" if y == RAIL_TOP else str(_win), chance, y)


func _draw_tag(h: float) -> void:
	super(h)
	_tag.text = str(roundi((1.0 - h) * _win))
