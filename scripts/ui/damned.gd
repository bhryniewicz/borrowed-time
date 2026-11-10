# Damned (system designu, Postacie; makieta ScreenCellar `.cl-val`): ofiara 24×36 ×3 stojąca stopami w punkcie
# węzła (0,0), nad głową plakietka wyceny (ikona waluty + liczba; waluta, której nie da – ⊘), pod stopami plakietka
# Ciężaru i grzechu (grzech zawsze widoczny – D17). Zaznaczona: strzałka `icon_select_arrow` nad plakietką.
# Wygląd = Ciężar (twarz / maska / worek – v3 systemu); pole logiki `look` nie zmienia sprite'a (04_assety, M2 faza A).
# Animacje Animatora: `idle` (pętla), `fall` (raz, przy pojawieniu się), `walk` (droga do Maszyny).
# M7 (Q1, system designu – D56): rzadcy (`VictimDef.glow`) stoją jako sprite z poświatą `<art>_glow_1` 36×52
# ×2 (72×104, makiety ScreenCellar/ScreenHooks) – puls `<art>_glow` (Animator), bez taśm fall/walk 24×36; wycena
# w ramce `PanelValInnocent` (bone) / `PanelValSpecial` (flesh) jak `.cl-val.inn/.spc`; Szczególny ma znak zawodu
# `icon_special_<id>` na plakietce; Naznaczony – klepsydra przy wycenie (pole `marked`; taśma `marked_hourglass_badge`
# Animatora, klatka 0 = `icon_marked`), w tooltipie lata `+4 / +6` (`marked_years {kill, spare}`).
# Komponent nic nie liczy: dane z wpisu ofiary w snapshot (`Run.snapshot().chute.rings[i]`).
class_name Damned
extends Control

signal pressed(victim_id: int)
signal released(victim_id: int, global_pos: Vector2)

const SCALE := 3
const VAL_GAP := 6  # .cl-val margin-bottom
const TAG_GAP := 6
const ARROW_GAP := 4

var victim: Dictionary = {}
var victim_id := -1
var selected := false:
	set(v):
		selected = v
		if _arrow != null:
			_arrow.visible = v
var show_plaques := true

var _sprite: TextureRect
var _anim := UiAnim.new()
var _val: PanelContainer
var _tag: PanelContainer
var _arrow: TextureRect
var _art := &""
var _base := &""
var _rare := false  # sprite z poświatą (36×52 ×2) – bez taśm fall/walk
var _key := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sprite = TextureRect.new()
	_sprite.mouse_filter = Control.MOUSE_FILTER_STOP
	_sprite.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_sprite.gui_input.connect(_on_sprite_input)
	add_child(_sprite)
	_anim.target = _sprite
	_anim.finished.connect(_on_anim_finished)
	add_child(_anim)
	_val = UiBits.panel(&"PanelVal")
	_val.resized.connect(_layout)
	add_child(_val)
	_tag = UiBits.panel(&"PanelTagSin")
	_tag.resized.connect(_layout)
	add_child(_tag)
	_arrow = UiAssets.sprite(&"icon_select_arrow", SCALE)
	_arrow.visible = selected
	add_child(_arrow)
	_layout()
	if not victim.is_empty():
		_build()


## Dane ofiary (wpis snapshotu). Przebudowa tylko przy zmianie wyceny/Ciężaru.
func set_victim(v: Dictionary) -> void:
	victim = v
	victim_id = int(v.get("id", -1))
	if is_node_ready():
		_build()


## Pojawienie się przy pierścieniu: `fall` (raz), potem `idle`. Ogranicz ruch → od razu `idle` na klatce 0.
func play_fall() -> void:
	if _rare or Settings.reduce_motion or not _anim.play(_anim_id(&"fall"), &"fall"):
		_play_idle()
	else:
		_fit(true)


func play_walk() -> void:
	if _rare or not _anim.play(_anim_id(&"walk"), &"walk"):
		_play_idle()
	else:
		_fit(true)


func _play_idle() -> void:
	if _rare:
		if not _anim.play(_anim_id(&"glow"), &"glow"):
			_sprite.texture = UiAssets.texture(_art)
			_fit(false)
		else:
			_fit(true)
		return
	if not _anim.play(_anim_id(&"idle"), &"idle"):
		_sprite.texture = UiAssets.texture(_art)
		_fit(false)
	else:
		_fit(true)


## v3 (G5): stopy w (0,0), wysokość postaci = postać ze sprite'a statycznego (plik × display_scale; pixel art ×3,
## rzadcy ×2); klatki taśmy (kadr 170×256 / 177×256 zamiast 144×216) dopasowane obrysem klatki 0 idle/glow.
func _fit(framed: bool) -> void:
	var fh := CellarArt.figure_h(_art, 0 if _rare else SCALE)
	var ref_id := _anim_id(&"glow" if _rare else &"idle")
	var ref: Texture2D = CellarArt.frame0(ref_id) if framed else null
	var key := String(ref_id)
	if ref == null:
		ref = UiAssets.texture(_art)
		key = String(_art)
	CellarArt.place_figure(_sprite, ref, key, fh)
	_layout()


func _anim_id(anim: StringName) -> StringName:
	return StringName("%s_%s" % [_base, anim])


func _on_anim_finished() -> void:
	if _anim.is_playing(&"fall"):
		_play_idle()


func _build() -> void:
	var weight := StringName(str(victim.get("weight", "")))
	var def := DB.victim(weight) as VictimDef
	var art: StringName = def.art_id if def != null and def.art_id != &"" else StringName("victim_%s" % weight)
	var glow_art := StringName("%s_glow_1" % art)
	var rare := def != null and def.glow and UiAssets.has(glow_art)
	if rare:
		art = glow_art
	else:
		art = UiAssets.base_of(art)  # v3 (G5): alias (contrite → light) bierze plik v3 wpisu bazowego
	if art != _art:
		_art = art
		_rare = rare
		_base = UiAssets.base_of(StringName(String(art).trim_suffix("_glow_1")))
		_sprite.texture = UiAssets.texture(_art)
		_fit(false)
		if not _anim.is_playing(&"fall") and not _anim.is_playing(&"walk"):
			_play_idle()
	var key := "%s|%s|%s|%s|%s|%s|%s|%s" % [weight, victim.get("sin", ""), victim.get("blood", 0), victim.get("souls", 0),
		victim.get("only", ""), victim.get("marked", false), victim.get("summoned", false), TranslationServer.get_locale()]
	if key == _key:
		return
	_key = key
	_build_val(def)
	_build_tag(weight, def)
	_val.visible = show_plaques
	_tag.visible = show_plaques
	_sprite.tooltip_text = "%s · %s" % [tr(def.name_key) if def != null and def.name_key != "" else
		tr("WEIGHT_%s" % String(weight).to_upper()),
		tr("SIN_%s" % String(victim.get("sin", "")).to_upper())]
	var my: Dictionary = victim.get("marked_years", {})
	if bool(victim.get("marked", false)) and not my.is_empty():
		_sprite.tooltip_text += "\n" + tr("UI_MARKED_YEARS_FMT").format({"kill": TextFmt.fmt(my.get("kill", 0.0), "num"),
			"spare": TextFmt.fmt(my.get("spare", 0.0), "num")})


func _build_val(def: VictimDef) -> void:
	UiBits.clear(_val)
	var only := str(victim.get("only", ""))
	var variation := &"PanelVal"
	if def != null and def.special_id != &"":
		variation = &"PanelValSpecial"
	elif def != null and def.is_rare:
		variation = &"PanelValInnocent"
	_val.theme_type_variation = variation
	var row := UiBits.hbox(4)
	if bool(victim.get("marked", false)):
		var badge := UiAssets.sprite(&"icon_marked", 2)
		var bf := CellarArt.frame0(&"marked_hourglass_badge")
		if bf != null and bf.get_height() > 16:  # v3: kadr 138×208 – proporcje taśmy przy wysokości 32 px
			badge.custom_minimum_size = Vector2(roundf(32.0 * bf.get_width() / bf.get_height()), 32)
			badge.size = badge.custom_minimum_size
			UiAssets.linear(badge)
		var anim := UiAnim.new(badge)
		badge.add_child(anim)
		anim.play(&"marked_hourglass_badge", &"hourglass_badge")
		row.add_child(badge)
	for cur in ["blood", "souls"]:
		var none: bool = only != "" and only != cur
		row.add_child(UiBits.currency_icon(cur, none))
		if not none:
			row.add_child(UiBits.label(str(int(victim.get(cur, 0)))))
	_val.add_child(row)
	if bool(victim.get("summoned", false)):  # M8: przyzwana kartą – krawędź `alarm` (zagrożenie/ciężka ofiara)
		_val.add_theme_stylebox_override(&"panel", SchemBits.flat(Pal.VOID_2, 3, Vector4(6, 2, 6, 2), Pal.ALARM))
	else:
		_val.remove_theme_stylebox_override(&"panel")


func _build_tag(weight: StringName, def: VictimDef) -> void:
	UiBits.clear(_tag)
	var row := UiBits.hbox(4)
	if def != null and def.special_id != &"":  # M7: znak zawodu Szczególnego przed grzechem (D17 – grzech zostaje)
		var sicon := StringName("icon_special_%s" % def.special_id)
		if UiAssets.has(sicon):
			row.add_child(UiAssets.sprite(sicon, 2))
	var wicon := StringName("icon_weight_%s" % weight)
	if UiAssets.has(wicon):
		row.add_child(UiAssets.sprite(wicon, 2))
	var sin := StringName(str(victim.get("sin", "")))
	var sd := DB.sin_def(sin) as SinDef
	if sd != null and sd.icon_id != &"":
		row.add_child(UiAssets.sprite(sd.icon_id, 2))
	# Tag „w grze”: pod ofiarą w kolejce 3 litery, gdy pełna nazwa się nie mieści (README Tag)
	var name := tr(sd.name_key if sd != null else "SIN_%s" % String(sin).to_upper())
	row.add_child(UiBits.label(name.substr(0, 3)))
	_tag.add_child(row)


func _layout() -> void:
	if _sprite == null or _val == null or _tag == null or _arrow == null:
		return
	var top := -CellarArt.figure_h(_art, 0 if _rare else SCALE) if _art != &"" else -_sprite.size.y
	_val.position = Vector2(roundf(-_val.size.x * 0.5), top - VAL_GAP - _val.size.y)
	_tag.position = Vector2(roundf(-_tag.size.x * 0.5), TAG_GAP)
	_arrow.position = Vector2(roundf(-_arrow.size.x * 0.5), _val.position.y - ARROW_GAP - _arrow.size.y)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_key = ""
		_build()


func _on_sprite_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := e as InputEventMouseButton
		if mb.pressed:
			pressed.emit(victim_id)
		else:
			released.emit(victim_id, mb.global_position)
		accept_event()
