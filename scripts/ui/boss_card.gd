# Plansza bossa (26.12.2026), na cały ekran: malowana brama do ostatniej sali piętra i boss za nią. Stoi od pierwszej
# klatki zdarzenia `boss_card` (piasek trzyma i czas liczy logika – scripts/systems/boss_card.gd), klik, Enter albo
# spacja = `boss_card_done`. Po `boss_card_ended` kamera przechodzi przez bramę, a plansza przenika w salę, w której
# leci już przejście `room_transition` (scripts/ui/transitions).
# Grafiki: `bosscard_<rodzaj>` (całość) i warstwy LAYERS z data/assets.json; tam też `text_area` [x, y, szer., wys.]
# na napisy. Boss bez własnej planszy dostaje DEFAULT_ART ze swoim imieniem.
# Boss z ilustracją `boss_splash_<id>` (losowi z puli, data/bosses.json) dostaje zamiast planszy scenkę BossSplash
# (scripts/ui/boss_splash.gd): obraz na cały ekran, nazwa na sztandarze w lewym górnym rogu, zdanie na druku u dołu.
# „Ogranicz ruch”: sama całość bez paralaksy, dymu i przenikania.
extends Control

const TAPES := preload("res://scripts/ui/transitions/_tapes.gd")
const SPLASH := preload("res://scripts/ui/boss_splash.gd")
const STAGE := Vector2(1920, 1080)
const ART_FMT := "bosscard_%s"
const DEFAULT_ART := "bosscard_main"
## Warstwy od spodu: ruch za myszą (px), powiększenie na start, dojazd kamery do końca planszy.
const LAYERS: Array[Dictionary] = [
	{"id": "_tlo", "move": 7.0, "zoom": 1.02, "push": 0.012},
	{"id": "_boss", "move": 12.0, "zoom": 1.02, "push": 0.02},
	{"id": "_dym", "move": 20.0, "zoom": 1.07, "push": 0.03},
	{"id": "_przod", "move": 28.0, "zoom": 1.05, "push": 0.05},
]
const SMOKE := 2  # numer warstwy dymu
const SMOKE_PX := 26.0
const SMOKE_S := 9.0
const SWAY_S := 7.0
const SWAY := Vector2(0.35, 0.2)  # własne kołysanie, część ruchu za myszą
const RISE := 0.5  # ruch w pionie słabszy
const FOLLOW := 3.0
const WALK := 0.3  # przejście przez bramę: przód rośnie o tyle, dalsze warstwy mniej
const OUT_S := 0.36
const DARK := 0.55  # do tej części OUT_S obraz gaśnie, potem plansza odsłania salę
const GUARD_S := 0.4  # klik z walki nie zdejmuje planszy, zanim ją widać
const NAME_PX := 92
const NAME_MIN := 48
const FLOOR_PX := 40
const HINT_PX := 28
const FLOOR_H := 38.0
const HINT_H := 40.0
const SPLASH_AREA := Rect2(0.0, 900.0, 1920.0, 122.0)  # pod nim wskazówka, pod drukiem scenki
const STAMP_S := 0.16
const STAMP_SCALE := 1.25
const HINT_S := 0.25
const MAX_STEP := 1.0 / 15.0
const SOUND := "transition_portcullis_slam"

var hold: PhaseSpellHold  # skutki zaklęcia, które skończyło falę, najpierw wybrzmiewają

var _tapes: TAPES
var _art := ""
var _whole := false
var _t := -1.0
var _s := 1.0
var _out := -1.0
var _look := Vector2.ZERO

@onready var _back: ColorRect = $Back
@onready var _stage: Control = $Stage
@onready var _splash: SPLASH = $Splash
@onready var _text: Control = $Text
@onready var _floor: Label = $Text/Floor
@onready var _boss: Label = $Text/Boss
@onready var _hint: Label = $Text/Hint


## Plansza na warstwie `top` (nad panelem, pod menu pauzy).
static func attach(top: Control, spell_hold: PhaseSpellHold) -> Control:
	var c: Control = (load("res://scenes/ui/boss_card.tscn") as PackedScene).instantiate()
	c.set(&"hold", spell_hold)
	top.add_child(c)
	return c


## Id całej planszy bossa `kind`.
static func art_of(kind: String) -> String:
	var id := ART_FMT % kind
	return id if UiAssets.has_file(StringName(id)) else DEFAULT_ART


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.color = Pal.VOID_DEEP
	_stage.draw.connect(_draw_art)
	_dress(_floor, Pal.BONE, FLOOR_PX, 10)
	_dress(_boss, Pal.BONE, NAME_PX, 14)
	_dress(_hint, Pal.BONE, HINT_PX, 8)
	resized.connect(_fit)
	_fit()
	EventBus.boss_card.connect(_on_card)
	EventBus.boss_card_ended.connect(_on_ended)
	EventBus.phase_changed.connect(_on_phase)
	EventBus.run_loaded.connect(_on_loaded)
	for s: Signal in [EventBus.life_started, EventBus.life_ended, EventBus.wave_started]:
		s.connect(func(_p: Dictionary) -> void: drop())


func _exit_tree() -> void:
	if _tapes != null:
		_tapes.release()


func active() -> bool:
	return _t >= 0.0


## Znika od razu i oddaje tekstury.
func drop() -> void:
	_t = -1.0
	_out = -1.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()
	_splash.drop()
	if _tapes != null:
		_tapes.release()


## Czas wyjścia z planszy albo scenki.
func out_s() -> float:
	return SPLASH.OUT_S if _splash.art != "" else OUT_S


## Wczytuje w tle planszę bossa `kind` albo ilustrację `splash`.
func prepare(kind: String, splash := "") -> void:
	if SPLASH.has(splash):
		_splash.prepare(splash)
		return
	_splash.drop()
	var id := art_of(kind)
	if id != _art or _whole != Settings.reduce_motion:
		if _tapes != null:
			_tapes.release()
		_art = id
		_whole = Settings.reduce_motion or not UiAssets.has_file(StringName(id + str(LAYERS[0]["id"])))
		var ids: Array[StringName] = []
		if _whole:
			ids.append(StringName(id))
		else:
			for l in LAYERS:
				ids.append(StringName(id + str(l["id"])))
		_tapes = TAPES.new(ids)
	_tapes.prepare()


## Zdarzenie `boss_card`.
func open(p: Dictionary) -> void:
	var kind := str(p.get("boss", ""))
	_out = -1.0
	prepare(kind, str(p.get("splash", "")))
	if _splash.art == "":
		_tapes.take()
	var key := str(p.get("name", ""))
	var title := tr(key)
	if title == key:
		title = BossIntro.name_of({"kind": kind})
	_set_text(_boss, ScreenBanner.title_case(title), float(_text_area().size.x))
	var depth := int(p.get("depth", 1))
	var place := LevelPaper.circle_name(PhaseSystem.Moves.name_key(depth))
	_floor.text = ScreenBanner.title_case("%s · %s" % [
		tr("UI_FLOOR_NO_FMT").format({"n": depth}), place])
	if _splash.art != "":
		_splash.open(_splash.art, key, str(p.get("intro_key", "")), _floor.text)
	_stage.visible = _splash.art == ""
	_floor.visible = _stage.visible
	_boss.visible = _stage.visible
	_hint.text = tr("UI_BOSS_CARD_HINT")
	_place_text()
	_s = maxf(0.1, float(p.get("seconds", 0.0)))
	_t = 0.0
	_look = Vector2.ZERO
	modulate.a = 1.0
	mouse_filter = Control.MOUSE_FILTER_STOP
	show()
	_apply()
	AudioHub.play(SOUND)


func _on_card(p: Dictionary) -> void:
	var f := func() -> void:
		if Run.phase != null and Run.phase.card.active():
			open(p)
	if hold == null or not hold.defer(f):
		f.call()


func _on_ended(_p: Dictionary) -> void:
	if not active():
		return
	if Settings.reduce_motion:
		drop()
		return
	_out = 0.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _on_loaded(_p: Dictionary) -> void:
	drop()
	if Run.phase == null or not Run.phase.card.active():
		return
	var c: Dictionary = GameAPI.snapshot()["run"]["phase"]["boss_card"]
	open(c.merged({"depth": Run.phase.depth, "seconds": c["left_s"]}))


## Obraz czeka gotowy od sali przed bossem.
func _on_phase(_p: Dictionary) -> void:
	if active() or Run.phase == null:
		return
	var list := PhaseSystem.Readout.entries(Run.phase)
	if list.is_empty() or Run.phase.wave_idx != list.size() - 2:
		return
	var kind := str(list.back()["kind"])
	if PhaseSystem.BossCard.shows(StringName(kind)):
		prepare(kind, str(Run.phase.bosses.floor_info()["splash"]))


func _enter() -> void:
	if _out < 0.0 and _t >= GUARD_S:
		GameAPI.decide({"id": PhaseSystem.BossCard.ACTION_DONE})


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		accept_event()
		if (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_enter()


func _input(e: InputEvent) -> void:
	if active() and _out < 0.0 and not GameAPI.menu_open and e.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		_enter()


func _process(delta: float) -> void:
	if not active() or GameAPI.menu_open:
		return
	var d := minf(delta, MAX_STEP)
	_t += d
	if _out >= 0.0:
		_out += d
		if _out >= out_s():
			drop()
			return
	if not Settings.reduce_motion:
		var m := (get_local_mouse_position() / size * 2.0 - Vector2.ONE).clamp(-Vector2.ONE, Vector2.ONE)
		_look = _look.lerp(m, minf(1.0, d * FOLLOW))
	_apply()


func _apply() -> void:
	_stage.queue_redraw()
	_text.visible = _out < 0.0
	if _splash.art != "":
		_splash.pose(_t, _way(), clampf(_out / out_s(), 0.0, 1.0), _eye())
	if Settings.reduce_motion:
		_boss.scale = Vector2.ONE
		_boss.modulate.a = 1.0
		_hint.modulate.a = 1.0
		return
	var into := clampf(_t / STAMP_S, 0.0, 1.0)
	_boss.scale = Vector2.ONE * lerpf(STAMP_SCALE, 1.0, into * into)
	_boss.modulate.a = into
	var hint_at := GUARD_S if _splash.art == "" else SPLASH.NOTE_AT + SPLASH.NOTE_S  # dopiero gdy druk stoi
	_hint.modulate.a = clampf((_t - hint_at) / HINT_S, 0.0, 1.0)
	modulate.a = 1.0 if _out < 0.0 else clampf((1.0 - _out / out_s()) / (1.0 - DARK), 0.0, 1.0)


## Spojrzenie: mysz i własne kołysanie, -1…1.
func _eye() -> Vector2:
	var sway := Vector2(sin(_t * TAU / SWAY_S), sin(_t * TAU / SWAY_S * 0.7)) * SWAY
	return (_look * (Vector2.ONE - SWAY) + sway) * Vector2(1.0, RISE)


## Droga kamery 0…1 przez cały czas planszy.
func _way() -> float:
	var way := clampf(_t / _s, 0.0, 1.0)
	return way * (2.0 - way)


func _draw_art() -> void:
	if not active() or _tapes == null or _splash.art != "":
		return
	if _out >= OUT_S * DARK:  # sala wychodzi z ciemności, nie prześwituje przez bossa
		_stage.draw_rect(Rect2(Vector2.ZERO, STAGE), Pal.VOID_DEEP)
		return
	if _whole:
		_tapes.draw(_stage, StringName(_art), Vector2.ZERO)
		return
	var eye := _eye()
	var way := _way()
	var walk := pow(clampf(_out / OUT_S, 0.0, 1.0), 1.5) * WALK
	for i in LAYERS.size():
		var l := LAYERS[i]
		var near := float(i + 1) / LAYERS.size()
		var k := float(l["zoom"]) + float(l["push"]) * way + walk * near * near
		var off := -eye * float(l["move"])
		if i == SMOKE:
			off.x += sin(_t * TAU / SMOKE_S) * SMOKE_PX
		# środek w miejscu; tekstura rysowana bez zaokrąglania pozycji – ruch jest wolny i musi być gładki
		_stage.draw_set_transform(STAGE * 0.5 * (1.0 - k) + off, 0.0, Vector2(k, k))
		_tapes.draw(_stage, StringName(_art + str(l["id"])), Vector2.ZERO)
	_stage.draw_set_transform(Vector2.ZERO)
	if _out >= 0.0:
		_stage.draw_rect(Rect2(Vector2.ZERO, STAGE), Color(Pal.VOID_DEEP, clampf(_out / (OUT_S * DARK), 0.0, 1.0)))


## Obraz zakrywa cały ekran; napisy trzymają się dołu i zawsze się mieszczą.
func _fit() -> void:
	var k := maxf(size.x / STAGE.x, size.y / STAGE.y)
	_stage.scale = Vector2(k, k)
	_stage.position = (size - STAGE * k) * 0.5
	var tk := minf(size.x / STAGE.x, size.y / STAGE.y)
	_text.scale = Vector2(tk, tk)
	_text.position = Vector2((size.x - STAGE.x * tk) * 0.5, size.y - STAGE.y * tk)


func _text_area() -> Rect2:
	if _splash.art != "":
		return SPLASH_AREA
	var a: Array = UiAssets.entry(StringName(_art)).get("text_area", [0.0, STAGE.y - 190.0, STAGE.x, 130.0])
	return Rect2(float(a[0]), float(a[1]), float(a[2]), float(a[3]))


## Od góry pola: piętro, imię, pod polem wskazówka. Napis wyższy od swojego paska wystaje równo w obie strony.
func _place_text() -> void:
	var r := _text_area()
	for part: Array in [[_floor, r.position.y, FLOOR_H], [_boss, r.position.y + FLOOR_H, r.size.y - FLOOR_H],
			[_hint, r.end.y, HINT_H]]:
		var l: Label = part[0]
		l.size = Vector2(r.size.x, l.get_minimum_size().y)
		l.position = Vector2(r.position.x, roundf(float(part[1]) + (float(part[2]) - l.size.y) * 0.5))
		l.pivot_offset = l.size * 0.5


static func _dress(l: Label, col: Color, px: int, outline: int) -> void:
	l.add_theme_font_override(&"font", BannerCloth.font())
	l.add_theme_font_size_override(&"font_size", px)
	l.add_theme_color_override(&"font_color", col)
	l.add_theme_color_override(&"font_outline_color", Pal.VOID_DEEP)
	l.add_theme_constant_override(&"outline_size", outline)
	l.add_theme_constant_override(&"shadow_offset_x", 0)
	l.add_theme_constant_override(&"shadow_offset_y", 0)


static func _set_text(l: Label, text: String, room: float) -> void:
	var fs := NAME_PX
	while fs > NAME_MIN and BannerCloth.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
		fs -= 2
	l.add_theme_font_size_override(&"font_size", fs)
	l.text = text
