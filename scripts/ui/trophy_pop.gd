# TrophyPop – `+1 TROPHY` nad Maszyną (M7; makieta ScreenCellar/ScreenHooks `.rm-drop`): plakietka void z ramką
# `blood` (specjalne: ramka `alarm` i `!` – `.rm-drop.sp`), ikona Trofeum ×3, napis `+1 TROPHY` i nazwa (`flesh`).
# Klik → Hakownia (`open_backroom`, potem `open_room {room: hooks}` – akcje z available_actions). Iskry Animatora
# `trophy_pop` / `trophy_pop_special` (25×25 ×3, raz) środkiem na ikonie Trofeum; „Ogranicz ruch” – bez iskier
# (stan końcowy). Piwnica stawia plakietkę nad Maszyną na `trophy_added` i zdejmuje po czasie. Nic nie liczy.
class_name TrophyPop
extends Control

const ICON_SCALE := 3
const SPARK_SCALE := 3
## v3 (G1): ikona Trofeum v3 mieszczona w kadrze dawnej ikony ×3, iskry v3 (A2) w skali ilustracji (2/3 – ok. 75 px
## jak dawne 25×25 ×3); filtr liniowy na grafikach v3 (UiAssets).
const ICON_FIT := Vector2(36, 39)
const SPARK_V3_SCALE := 0.66

## Instancja Trofeum (wpis `run.trophies.tray[]` albo payload `trophy_added`).
var trophy: Dictionary = {}

var _panel: PanelContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


func set_trophy(t: Dictionary) -> void:
	trophy = t
	if is_node_ready():
		_build()


func _build() -> void:
	UiBits.clear(self)
	var special := TrophyBits.is_special(trophy)
	_panel = UiBits.panel(&"PanelTrophyCardRare" if special else &"PanelSumBlood")
	var row := UiBits.hbox(8)
	var icon := UiAssets.sprite_fit(TrophyBits.art(trophy), ICON_SCALE, ICON_FIT)
	row.add_child(icon)
	row.add_child(UiBits.label(tr("UI_TROPHY_DROP")))
	if not trophy.is_empty():
		row.add_child(UiBits.label(TrophyBits.name_of(trophy), &"LabelLabel", Pal.FLESH))
	_panel.add_child(row)
	add_child(_panel)
	RoomBits.clickable(_panel, _open_hooks)
	_panel.reset_size()
	size = _panel.size
	if special:
		var b := UiBits.panel(&"PanelBang")
		b.custom_minimum_size = Vector2(22, 22)
		var l := UiBits.label("!", &"LabelDark")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_child(l)
		add_child(b)
		b.reset_size()
		b.position = Vector2(size.x - b.size.x + 10, -12)
	_spark.call_deferred(icon, special)


## Iskry `+1 TROPHY` na środku ikony Trofeum (po ułożeniu kontenerów); koniec taśmy → węzeł znika.
func _spark(icon: TextureRect, special: bool) -> void:
	var id := &"trophy_pop_special" if special else &"trophy_pop"
	if Settings.reduce_motion or not is_instance_valid(icon) or UiAssets.sprite_frames(id) == null:
		return
	var fx := TextureRect.new()
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var anim := UiAnim.new(fx)
	fx.add_child(anim)
	add_child(fx)
	if not UiAssets.show_in(fx, anim, id, UiAssets.anim_box(id, SPARK_SCALE, SPARK_V3_SCALE)):
		fx.queue_free()
		return
	var c := icon.global_position - global_position + icon.size * 0.5
	fx.position = (c - fx.size * 0.5).round()
	anim.finished.connect(fx.queue_free)


func _open_hooks() -> void:
	var acts := GameAPI.available_actions()
	var a := SurvivorBits.find(acts, ["open_backroom"])
	if bool(a.get("enabled", false)):
		GameAPI.decide({"id": "open_backroom"})
		acts = GameAPI.available_actions()
	SurvivorBits.decide(SurvivorBits.find(acts, ["open_room"], {"room": "hooks"}))
