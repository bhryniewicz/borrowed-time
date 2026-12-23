# AlembicTabGlow – PROPOZYCJA (23.12.2026): gdy jakieś naczynie jest gotowe (`PanelTabButton.marked`), ikona Alembiku
# co PERIOD_S rozbłyska na zielono: ikona zalewa się zielenią, w łuku zapala się żar, w górę idzie kilka iskier.
# Między rozbłyskami ikona jest zwykła, szara. Otwarta zakładka nie błyska (gracz już tam jest). Wpięcie jedną linią
# (PanelTabs, po utworzeniu przycisków): `AlembicTabGlow.attach(button(&"alembic"))`. Siatka 3 px, tylko tokeny.
# „Ogranicz ruch” – ikona świeci na zielono stale, bez błysków i iskier.
class_name AlembicTabGlow
extends Control

const PERIOD_S := 4.0
const FLASH_S := 1.5
const RISE_S := 0.18
const HOLD_S := 0.75
const FIRST_S := 0.6  # pierwszy rozbłysk tyle po tym, jak naczynie jest gotowe
const G := 3.0
const SPARKS := 10
const SHADER := preload("res://shaders/alembic_tab_glow.gdshader")
const SOUND := "alembic_glass"
const SOUND_DB := -14.0

var _tab: PanelTabButton
var _t := 0.0
var _icon: TextureRect
var _mat: ShaderMaterial
var _halo: Control


static func attach(tab: PanelTabButton) -> AlembicTabGlow:
	var g := AlembicTabGlow.new()
	g.name = "ReadyGlow"
	g._tab = tab
	tab.add_child(g)
	return g


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	size = _tab.size
	_halo = Control.new()
	_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_halo.show_behind_parent = true
	_halo.size = size
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_halo.material = add
	_halo.draw.connect(_draw_halo)
	add_child(_halo)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	for c: Array in [[&"low", Pal.VOID], [&"mid", Pal.GRACE_DARK], [&"high", Pal.GRACE], [&"top", Pal.BONE]]:
		_mat.set_shader_parameter(c[0], c[1])
	_icon = TextureRect.new()
	_icon.material = _mat
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_icon)
	_show(0.0)


func _process(delta: float) -> void:
	if not _tab.marked or _tab.active or _tab.disabled:
		_t = PERIOD_S - FIRST_S
		_show(0.0)
		return
	if Settings.reduce_motion:
		_show(1.0)
		return
	var was := fmod(_t, PERIOD_S)
	_t += delta
	var t := fmod(_t, PERIOD_S)
	if t < was:
		AudioHub.play(SOUND, {"volume_db": SOUND_DB})
	_show(_power(t))


## Siła rozbłysku 0…1: szybko w górę, stoi, wolno gaśnie.
static func _power(t: float) -> float:
	if t < RISE_S:
		return t / RISE_S
	if t < HOLD_S:
		return 1.0
	return clampf(1.0 - (t - HOLD_S) / (FLASH_S - HOLD_S), 0.0, 1.0)


func _show(k: float) -> void:
	visible = k > 0.0
	if not visible:
		return
	_icon.texture = UiAssets.texture(_tab.icon_id(true), PanelTabButton.ICON_SIZE)
	_icon.size = _icon.texture.get_size()
	_icon.position = (_center() - _icon.size * 0.5).round()
	_mat.set_shader_parameter(&"amount", snappedf(k, 0.1))
	var t := fmod(_t, PERIOD_S)
	_mat.set_shader_parameter(&"sweep", -1.0 if Settings.reduce_motion else snappedf(t / 0.6 * 1.3 - 0.15, 0.05))
	_halo.modulate.a = snappedf(k, 0.1)
	_halo.queue_redraw()
	queue_redraw()


## Środek ikony w przycisku (ta sama liczba co w PanelTabButton).
func _center() -> Vector2:
	return _tab._icon_c


func _draw_halo() -> void:
	var c := _center()
	SoftLight.disc(_halo, c, 62.0, Color(Pal.GRACE, 0.55))
	SoftLight.disc(_halo, Vector2(c.x, _tab.arch.end.y - 6.0), 58.0, Color(Pal.GRACE, 0.5), Vector2(1.0, 0.5))


func _draw() -> void:
	if Settings.reduce_motion:
		return
	var t := fmod(_t, PERIOD_S)
	for i in SPARKS:
		var u := (t - 0.1 - 0.05 * i) / 0.9
		if u <= 0.0 or u >= 1.0:
			continue
		var p := _center() + Vector2((AlembicWinFx.rnd(i, 1.0) - 0.5) * 54.0, 18.0 - 78.0 * u)
		var n := 2 if i % 3 == 0 and u < 0.6 else 1
		AlembicWinFx.dot(self, p, n, Pal.BONE if u < 0.3 else (Pal.GRACE if u < 0.75 else Pal.GRACE_DARK))
