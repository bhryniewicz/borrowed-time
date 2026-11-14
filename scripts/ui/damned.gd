# Damned (system designu, Postacie; makieta ScreenCellar `.cl-val`): ofiara 24×36 ×3 stojąca stopami w punkcie
# węzła (0,0), nad głową plakietka wyceny (ikona waluty + liczba; waluta, której nie da – ⊘). Zaznaczona: strzałka
# `icon_select_arrow` nad plakietką.
# Wygląd = Ciężar (twarz / maska / worek – v3 systemu); pole logiki `look` nie zmienia sprite'a (04_assety, M2 faza A).
# Ofiary v4 (14.11, paczka `borrowed-time-ofiary-v4` §4): bez taśm Animatora – statyczny sprite `victim_<typ>`
# (144×216, filtr liniowy) ruszany tweenami (czasy `ui.victim_*` w balance.json): spadek z otworu Zsypu na pierścień
# (ease-in) + squash przy lądowaniu, oddech (skala Y, sinus), droga do Maszyny (FloorView, kołysanie ±°), znikanie
# fade. Rzadcy (`VictimDef.glow`): klatki `<art>_glow_1/2` (sama poświata `alarm`, ten sam kadr co sprite) POD
# sprite'em, puls 2 kl./s. Ogranicz ruch → bez spadku, oddechu i kołysania; poświata stoi na klatce 1.
# Naznaczony – klepsydra przy wycenie (pole `marked`; taśma `marked_hourglass_badge`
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

var _body: Control  # przesunięcie (spadek) i obrót (kołysanie); stopy w (0,0)
var _figure: Control  # skala (squash, oddech) wokół stóp
var _sprite: TextureRect
var _glow: TextureRect  # rzadcy: poświata pod sprite'em
var _val: J4Box
var _arrow: TextureRect
var _art := &""
var _rare := false
var _key := ""
var _glow_t := 0.0
var _glow_frame := 1
var _breath_t := 0.0
var _move: Tween = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body = _holder()
	add_child(_body)
	_figure = _holder()
	_body.add_child(_figure)
	_glow = TextureRect.new()
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.visible = false
	_figure.add_child(_glow)
	_sprite = TextureRect.new()
	_sprite.mouse_filter = Control.MOUSE_FILTER_STOP
	_sprite.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_sprite.gui_input.connect(_on_sprite_input)
	_figure.add_child(_sprite)
	TutorialHint.tag(_sprite, "victim")  # samouczek modalny (D240): postać ofiary (prostokąt sprite'a)
	_val = J4Box.make([[Pal.INK, 3], [Pal.PANEL, 2]], Pal.VOID, 3, VAL_PAD)
	_val.resized.connect(_layout)
	_body.add_child(_val)
	_arrow = UiAssets.sprite(&"icon_select_arrow", SCALE)
	_arrow.visible = selected
	_body.add_child(_arrow)
	_layout()
	if not victim.is_empty():
		_build()


func _holder() -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## Dane ofiary (wpis snapshotu). Przebudowa tylko przy zmianie wyceny/Ciężaru.
func set_victim(v: Dictionary) -> void:
	victim = v
	victim_id = int(v.get("id", -1))
	if is_node_ready():
		_build()


## Pojawienie się przy pierścieniu: sprite wypada z `from` (otwór Zsypu, współrzędne rodzica) i spada tweenem na
## pozycję węzła (ease-in), przy lądowaniu squash. `from` = INF albo Ogranicz ruch → od razu stoi.
func play_fall(from := Vector2.INF) -> void:
	if Settings.reduce_motion or from == Vector2.INF:
		return
	_kill_move()
	_body.position = from - position
	_move = create_tween()
	_move.tween_property(_body, "position", Vector2.ZERO, _ui(&"victim_fall_s", 0.35)) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var sq := _ui(&"victim_squash_s", 0.12) * 0.5
	_move.tween_property(_figure, "scale:y", _ui(&"victim_squash_y", 0.92), sq)
	_move.tween_property(_figure, "scale:y", 1.0, sq)


## Droga do Maszyny (FloorView): tween pozycji węzła do `to` (ease-in-out) z kołysaniem ±`victim_sway_deg`,
## na końcu fade i `queue_free`. Ogranicz ruch → od razu fade w miejscu.
func play_walk(to: Vector2) -> void:
	_kill_move()
	_move = create_tween()
	if not Settings.reduce_motion:
		var t := _ui(&"victim_walk_s", 0.4)
		_move.tween_property(self, "position", to, t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		var deg := _ui(&"victim_sway_deg", 2.0)
		var sway := create_tween()
		sway.tween_property(_body, "rotation_degrees", deg, t * 0.25)
		sway.tween_property(_body, "rotation_degrees", -deg, t * 0.5)
		sway.tween_property(_body, "rotation_degrees", 0.0, t * 0.25)
	_move.tween_property(self, "modulate:a", 0.0, _ui(&"victim_fade_s", 0.2))
	_move.tween_callback(queue_free)


func _kill_move() -> void:
	if _move != null and _move.is_valid():
		_move.kill()
	_body.position = Vector2.ZERO
	_figure.scale = Vector2.ONE


func _ui(key: StringName, fallback: float) -> float:
	return float(DB.balance.get_value("ui.%s" % key, fallback))


func _process(delta: float) -> void:
	if _figure == null or Settings.reduce_motion:
		return
	if _move == null or not _move.is_valid() or not _move.is_running():
		_breath_t += delta
		var period := maxf(0.1, _ui(&"victim_breath_s", 2.4))
		_figure.scale.y = 1.0 + _ui(&"victim_breath_y", 0.015) * 0.5 * (1.0 - cos(TAU * _breath_t / period))
	if _rare:
		_glow_t += delta
		var step := 1.0 / maxf(0.1, _ui(&"victim_glow_fps", 2.0))
		if _glow_t >= step:
			_glow_t = fmod(_glow_t, step)
			_set_glow_frame(2 if _glow_frame == 1 else 1)


func _set_glow_frame(i: int) -> void:
	_glow_frame = i
	var id := StringName("%s_glow_%d" % [_art, i])
	if UiAssets.has(id):
		_glow.texture = UiAssets.texture(id)


## v4: stopy w (0,0), wysokość postaci = obrys sprite'a × skala ekranu (kadr dawnego 24×36 ×3); poświata w tym
## samym kadrze co sprite (pliki 144×216 o tym samym wyrównaniu).
func _fit() -> void:
	CellarArt.place_figure(_sprite, _sprite.texture, String(_art), CellarArt.figure_h(_art, SCALE))
	_glow.visible = _rare
	if _rare:
		for p in ["expand_mode", "stretch_mode", "custom_minimum_size", "size", "position", "texture_filter"]:
			_glow.set(p, _sprite.get(p))
	_layout()


func _build() -> void:
	var weight := StringName(str(victim.get("weight", "")))
	var def := DB.victim(weight) as VictimDef
	var art: StringName = def.art_id if def != null and def.art_id != &"" else StringName("victim_%s" % weight)
	art = UiAssets.base_of(art)  # v3 (G5): alias (contrite → light) bierze plik wpisu bazowego
	var rare := def != null and def.glow and UiAssets.has(StringName("%s_glow_1" % art))
	if art != _art or rare != _rare:
		_art = art
		_rare = rare
		_sprite.texture = UiAssets.texture(_art)
		_set_glow_frame(1)
		_fit()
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
	var top := -CellarArt.figure_h(_art, SCALE) if _art != &"" else -_sprite.size.y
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
