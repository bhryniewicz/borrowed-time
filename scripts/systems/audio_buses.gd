# Szyny audio Master / Music / SFX budowane w kodzie (M9, bez default_bus_layout.tres).
# Specyfikacja: docs/mechaniki/audio.md. Uzywaja: Audio (odtwarzacze), Settings.apply (glosnosci).
class_name AudioBuses
extends RefCounted

const MASTER := &"Master"
const MUSIC := &"Music"
const SFX := &"SFX"


## Dokłada brakujace szyny Music i SFX (wysylka do Master). Idempotentne.
static func ensure() -> void:
	for bus_name: StringName in [MUSIC, SFX]:
		if AudioServer.get_bus_index(bus_name) != -1:
			continue
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, bus_name)
		AudioServer.set_bus_send(i, MASTER)


## Glosnosc liniowa 0..1 -> dB szyny; 0 = wyciszenie (mute).
static func set_linear(bus_name: StringName, value: float) -> void:
	ensure()
	var i := AudioServer.get_bus_index(bus_name)
	if i == -1:
		return
	var v := clampf(value, 0.0, 1.0)
	AudioServer.set_bus_mute(i, v <= 0.0)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))


## Glosnosc liniowa szyny (0, gdy wyciszona albo brak szyny).
static func get_linear(bus_name: StringName) -> float:
	var i := AudioServer.get_bus_index(bus_name)
	if i == -1 or AudioServer.is_bus_mute(i):
		return 0.0
	return db_to_linear(AudioServer.get_bus_volume_db(i))
