# Pomocnicy przy gniazdach (M6): sylwetki HD (HelperDef.sprite 32×48, ×1) stoja na podlodze pod Gniazdem,
# przy ktorym ostatnio pracowaly (Events.helper_acted). Nowy wezel w Scene nad Decals – uklad cellar.tscn
# bez zmian. Stan idle (D-053): sylwetka ASH + tabliczka „BRAK KRWI” / „BRAK PIASKU”.
# Juice akcji: podskok 2 px (cale piksele) + blysk ramki Gniazda (robi NestView.flash_helper);
# Settings.reduce_motion – bez podskoku. Bez krwi – nic do wylaczania przy krwi ograniczonej.
# Specyfikacja: docs/grafika/ekrany/cellar_helpers.md.
class_name HelperFloor
extends Control

## Stopy pomocnikow (wsp. Scene): miedzy dolem gniazd (220) i celem Konstruktora (222..233) a dolnymi panelami (296).
const FEET_Y := 282
const SLOT_X: Array[int] = [10, 44, 76]   # 3 miejsca pod Gniazdem 112 px (sprite 32 px)
const NEST_X := 4
const NEST_STEP := 120
const HOP_STEP := 0.05

## helper_id -> nest_id (gdzie stoi)
var _place: Dictionary = {}
## helper_id -> Control (figura)
var _figures: Dictionary = {}


func _init() -> void:
	name = "HelperFloor"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(480, 360)


func _ready() -> void:
	Events.helper_joined.connect(func(_s: StringName, _h: StringName) -> void: rebuild())
	Events.life_started.connect(rebuild)
	Events.helper_state_changed.connect(func(_id: StringName, _st: StringName) -> void: _refresh_states())
	Events.helper_acted.connect(_on_helper_acted)
	rebuild()


## Odtwarza figury z Run.helpers (miejsce: ostatnie gniazdo albo kolejne gniazda po indeksie).
func rebuild() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_figures.clear()
	var keep := {}
	for i in Run.helpers.size():
		var h: Dictionary = Run.helpers[i]
		var id: StringName = h.get("id", &"")
		keep[id] = _place.get(id, i % 4)
		var fig := _make_figure(h)
		if fig != null:
			add_child(fig)
			_figures[id] = fig
	_place = keep
	_layout()
	_refresh_states()


func _make_figure(h: Dictionary) -> Control:
	var hdef := DB.get_def(&"helpers", h.get("helper", &"")) as HelperDef
	if hdef == null:
		return null
	var tex: Texture2D = hdef.sprite if hdef.sprite != null else hdef.icon
	var fig := Control.new()
	fig.name = "Helper_%s" % h.get("id", "")
	fig.mouse_filter = Control.MOUSE_FILTER_PASS
	fig.size = tex.get_size() if tex != null else Vector2(32, 48)
	fig.tooltip_text = tr(hdef.name_key)
	fig.set_meta(&"helper", hdef.id)
	var spr := UiUtil.sprite(tex, 1)
	spr.name = "Sprite"
	fig.add_child(spr)
	fig.set_meta(&"tex", tex)
	var tag := UiUtil.sin_plate(" ", false)
	tag.name = "IdleTag"
	tag.visible = false
	fig.add_child(tag)
	return fig


## Figury pod gniazdami: kolejne wolne miejsce w gniezdzie (max 3; nadmiar w ostatnim miejscu).
func _layout() -> void:
	var used := {}
	for id: StringName in _figures:
		var nest: int = clampi(int(_place.get(id, 0)), 0, 3)
		var k: int = used.get(nest, 0)
		used[nest] = k + 1
		var fig: Control = _figures[id]
		var x := NEST_X + NEST_STEP * nest + SLOT_X[mini(k, SLOT_X.size() - 1)]
		fig.position = Vector2(x, FEET_Y - fig.size.y)


func _refresh_states() -> void:
	for id: StringName in _figures:
		var fig: Control = _figures[id]
		var idle := HelperSystem.helper_state(id) == HelperSystem.STATE_IDLE
		var tex: Texture2D = fig.get_meta(&"tex")
		var spr := fig.get_node("Sprite") as TextureRect
		spr.texture = UiUtil.silhouette(tex, Pal.ASH, Pal.VOID) if idle else tex
		var tag := fig.get_node("IdleTag") as PanelContainer
		tag.visible = idle
		if idle:
			var lack := idle_text(fig.get_meta(&"helper"))
			(tag.get_child(0) as Label).text = lack
			(tag.get_child(0) as Label).add_theme_color_override(&"font_color", Pal.BONE_SHADE)
			var w := UiUtil.caption_width(lack) + 6
			tag.position = Vector2(maxf(floorf((fig.size.x - w) / 2.0), 2.0 - fig.position.x), 18)   # na szarej sylwetce (nad glowa stoi cel Konstruktora)
			fig.tooltip_text = tr("HELPER_IDLE_TIP") % (tr("HELPER_NO_BLOOD") if fig.get_meta(&"helper") == HelperSystem.EXECUTIONER else tr("HELPER_NO_SAND")).to_lower()


## „BRAK KRWI” (Kat, utrzymanie Krwia) / „BRAK PIASKU” (Spowiednik) – wg HelperDef.upkeep_type.
static func idle_text(helper_class: StringName) -> String:
	var d := DB.get_def(&"helpers", helper_class) as HelperDef
	if d != null and d.upkeep_type == HelperDef.Upkeep.BLOOD:
		return TranslationServer.translate("HELPER_NO_BLOOD")
	return TranslationServer.translate("HELPER_NO_SAND")


func _on_helper_acted(helper_id: StringName, _action: StringName, nest_id: int) -> void:
	if not _figures.has(helper_id):
		rebuild()
	if nest_id >= 0 and int(_place.get(helper_id, -1)) != nest_id:
		_place[helper_id] = nest_id
		_layout()
	if Settings.reduce_motion or not _figures.has(helper_id):
		return
	var spr := (_figures[helper_id] as Control).get_node("Sprite") as Control
	var tw := create_tween()
	for dy: int in [-1, -2, -1, 0]:
		tw.tween_callback(spr.set_position.bind(Vector2(0, dy)))
		tw.tween_interval(HOP_STEP)


## Do zrzutow/testow: gdzie stoi pomocnik.
func place_of(helper_id: StringName) -> int:
	return int(_place.get(helper_id, -1))
