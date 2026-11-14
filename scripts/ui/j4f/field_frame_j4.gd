# Rama pola gry Piwnicy v4 (Z05, D222; makieta ScreenCellar-v4 `.fr4`): pole sięga do dołu ekranu, rama to tylko
# 4 px `ink` u góry, z lewej i na dole (z prawej pole kończy drewniany słup – J4Beam), bez pierścieni w ramce.
# Dwa nity 18×18 przy lewych rogach (ramka `ink` 3, wnętrze `bone-shade`, cień wewnętrzny `flesh-dark` 3 w prawo
# i w dół). Wnętrze przezroczyste – tło świata (cellar_floor_v4) pod spodem. W alarmie bez zmian. Tylko rysuje.
class_name J4FieldFrame
extends Control

const OUTER := 4
const RIVET := 18
const RIVET_AT := 4

## Wnętrze ramy w układzie węzła.
var inner_rect: Rect2:
	get:
		return Rect2(Vector2(OUTER, OUTER), size - Vector2(OUTER, 2 * OUTER))


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	draw_rect(Rect2(0, 0, size.x, OUTER), Pal.INK)
	draw_rect(Rect2(0, size.y - OUTER, size.x, OUTER), Pal.INK)
	draw_rect(Rect2(0, 0, OUTER, size.y), Pal.INK)
	for p: Vector2 in [Vector2(RIVET_AT, RIVET_AT), Vector2(RIVET_AT, size.y - RIVET_AT - RIVET - 4)]:
		draw_rect(Rect2(p, Vector2(RIVET, RIVET)), Pal.INK)
		draw_rect(Rect2(p + Vector2(3, 3), Vector2(RIVET - 6, RIVET - 6)), Pal.BONE_SHADE)
		draw_rect(Rect2(p + Vector2(RIVET - 6, 3), Vector2(3, RIVET - 6)), Pal.FLESH_DARK)
		draw_rect(Rect2(p + Vector2(3, RIVET - 6), Vector2(RIVET - 6, 3)), Pal.FLESH_DARK)
