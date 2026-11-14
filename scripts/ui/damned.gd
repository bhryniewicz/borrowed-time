# Damned (system designu, Postacie; makieta ScreenCellar `.cl-val`): ofiara 24×36 ×3 stojąca stopami w punkcie
# węzła (0,0), nad głową plakietka wyceny (ikona waluty + liczba; waluta, której nie da – ⊘). Zaznaczona: strzałka
# `icon_select_arrow` nad plakietką.
# Wygląd = Ciężar (twarz / maska / worek – v3 systemu); pole logiki `look` nie zmienia sprite'a (04_assety, M2 faza A).
# Animacje Animatora: `idle` (pętla), `fall` (raz, przy pojawieniu się), `walk` (droga do Maszyny).
# M7 (Q1, system designu – D56): rzadcy (`VictimDef.glow`) stoją jako sprite z poświatą `<art>_glow_1` 36×52
# ×2 (72×104, makiety ScreenCellar/ScreenHooks) – puls `<art>_glow` (Animator), bez taśm fall/walk 24×36; wycena
# w tej samej ramce co zwykli (v4); Naznaczony – klepsydra przy wycenie (pole `marked`; taśma `marked_hourglass_badge`
# Animatora, klatka 0 = `icon_marked`), w tooltipie lata `+4 / +6` (`marked_years {kill, spare}`).
# Przegląd 13.11 (Z09, D206/D218, makieta ScreenCellar-v4 `.val`): nad ofiarą TYLKO Krew i Dusze – ok. 50 % większe
# (Silkscreen 24, ikony 24), na ciemnym tle (`void`, obrys `ink` 3 + ramka `panel` 2, cień 3); wszyscy (zwykli,
# Niewinni, Szczególni) w tej samej ramce – rzadkość mówi poświata wokół ofiary. Plakietki Ciężaru i grzechu pod
# stopami nie ma (grzech usunięty z gry, Ciężar tylko wygląd); podpowiedź – nazwa tylko u rzadkich (`name_key`).
# Przyzwana kartą (`summoned`) – ramka `alarm` zamiast `panel`.
# Komponent nic nie liczy: dane z wpisu ofiary w snapshot (`Run.snapshot().chute.rings[i]`).
class_name Damned
extends Control

signal pressed(victim_id: int)
signal released(victim_id: int, global_pos: Vector2)

const SCALE := 3
const VAL_GAP := 10  # .val margin-bottom (v4)
const ARROW_GAP := 4
const VAL_ICON := 24
const VAL_PAD := Vector4(5, 3, 6, 3)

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
var _val: J4Box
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
	TutorialHint.tag(_sprite, "victim")  # samouczek modalny (D240): postać ofiary (prostokąt sprite'a)
	_anim.target = _sprite
	_anim.finished.connect(_on_anim_finished)
	add_child(_anim)
	_val = J4Box.make([[Pal.INK, 3], [Pal.PANEL, 2]], Pal.VOID, 3, VAL_PAD)
	_val.resized.connect(_layout)
	add_child(_val)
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
	if Settings.reduce_motion or not _play_move(&"fall"):
		_play_idle()


func play_walk() -> void:
	if not _play_move(&"walk"):
		_play_idle()


## `fall` / `walk` z taśmy `<base>_<anim>`. Z02: rzadki z własnymi taśmami ruchu (Niewinny v3: fall/idle/walk) też
## idzie i spada – w kadrze zwykłej ofiary (sprite `<base>` ×3, obrys klatki 0 `idle`); bez taśm (Szczególni) – puls.
func _play_move(anim: StringName) -> bool:
	if _rare and not (UiAssets.has(_anim_id(anim)) and UiAssets.has(_base) and UiAssets.has(_anim_id(&"idle"))):
		return false
	if not _anim.play(_anim_id(anim), anim):
		return false
	_fit(true, _rare)
	return true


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
## `rare_move` – rzadki w taśmie ruchu: wysokość i obrys jak zwykła ofiara (bez kadru poświaty `_glow_1`).
func _fit(framed: bool, rare_move := false) -> void:
	var glow := _rare and not rare_move
	var fh := CellarArt.figure_h(_base, SCALE) if rare_move else CellarArt.figure_h(_art, 0 if _rare else SCALE)
	var ref_id := _anim_id(&"glow" if glow else &"idle")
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
	var key := "%s|%s|%s|%s|%s|%s|%s" % [weight, victim.get("blood", 0), victim.get("souls", 0),
		victim.get("only", ""), victim.get("marked", false), victim.get("summoned", false), TranslationServer.get_locale()]
	if key == _key:
		return
	_key = key
	_build_val()
	_val.visible = show_plaques
	# Z09: Ciężar nie jest cechą na ekranie – nazwa tylko u rzadkich (Niewinny, Szczególni: `name_key` wpisu)
	_sprite.tooltip_text = tr(def.name_key) if def != null and def.is_rare and def.name_key != "" else ""
	var my: Dictionary = victim.get("marked_years", {})
	if bool(victim.get("marked", false)) and not my.is_empty():
		var mt := tr("UI_MARKED_YEARS_FMT").format({"kill": TextFmt.fmt(my.get("kill", 0.0), "num"),
			"spare": TextFmt.fmt(my.get("spare", 0.0), "num")})
		_sprite.tooltip_text = (_sprite.tooltip_text + "\n" + mt) if _sprite.tooltip_text != "" else mt


func _build_val() -> void:
	UiBits.clear(_val)
	var only := str(victim.get("only", ""))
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
		var icon := &"icon_blood" if cur == "blood" else &"icon_soul"
		if none:
			icon = &"icon_blood_none" if cur == "blood" else &"icon_soul_none"
		var ic := UiAssets.boxed(icon, Vector2(VAL_ICON, VAL_ICON))
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(ic)
		if not none:
			row.add_child(UiBits.label(str(int(victim.get(cur, 0))), &"LabelTitle", Pal.BONE))
	_val.add_child(row)
	# M8: przyzwana kartą – ramka `alarm` (zagrożenie/ciężka ofiara); reszta ta sama ramka (v4)
	_val.rings = [[Pal.INK, 3], [Pal.ALARM if bool(victim.get("summoned", false)) else Pal.PANEL, 2]]
	_val.restyle()


func _layout() -> void:
	if _sprite == null or _val == null or _arrow == null:
		return
	var top := -CellarArt.figure_h(_art, 0 if _rare else SCALE) if _art != &"" else -_sprite.size.y
	_val.position = Vector2(roundf(-_val.size.x * 0.5), top - VAL_GAP - _val.size.y)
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
