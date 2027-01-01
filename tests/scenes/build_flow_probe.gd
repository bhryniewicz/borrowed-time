# Sonda kupna z wyborem miejsca (01.01.2027), prawdziwa mysz: (A) puste gniazdo → spis dla miejsca → pieczątka;
# (B) zębatka → pieczątka → wolne gniazda w białej poświacie → klik w gniazdo. Uruchomienie i opcje jak nests_probe.gd.
extends "res://tests/scenes/nests_probe.gd"


func _film() -> void:
	await _go(_nest(1) + Vector2(0, 40))
	await _wait(0.6)
	await _shot("a_najechanie")
	await _click()
	await _wait(1.3)
	await _shot("a_gniazdo")
	var ms := _panel.tabs().find_child("MachinesScreen", true, false) as MachinesScreen
	await _go(ms.build_rect(&"salt_pump").get_center())
	await _wait(0.5)
	await _click()
	await _wait(3.2)
	print("A: ", _slots(), " krew=", Run.blood)
	await _shot("a_po")
	await _open_permit(&"exorcism_bell", "")
	_mouse(Vector2(760, 620))
	await _wait(0.9)
	await _shot("b_wybor")
	await _go(_nest(6))
	await _wait(1.0)
	await _shot("b_najechanie")
	await _click()
	await _wait(0.7)
	await _shot("b_budowa")
	await _wait(2.3)
	print("B: ", _slots(), " krew=", Run.blood)
	await _shot("po")
