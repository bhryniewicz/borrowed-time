# BossEndStamp – stempel pokonanego bossa (pętla piętra; uwagi autora 24.12.2026): rogata czaszka demona przekreślona
# krzyżem, bez słów (`stamp_boss_down`, art/v3/gen_boss_stamp.py). Pada na środek pola po `boss_killed`, gdy to boss
# kończący piętro (główny albo z ostatniej hordy planu); bossowie w środku piętra – bez stempla.
# Ruch jak przy pieczątkach raportu: spada, uderza (wstrząs całymi pikselami), stoi HOLD_S i gaśnie; pole pod nim
# przygasa. Wybór nagrody i „Co dalej?” czekają, aż zniknie (PhaseHud), a gdy zabicie kończy zlecenie – raport:
# wtedy pod stemplem zostaje ostatni obraz Piwnicy, a ekran raportu wyłania się dopiero po nim.
# Boss z taśmą śmierci (`<art>_die`) najpierw pada do końca, bez przygaszenia; stempel spada AFTER_S później
# (28.12.2026, dotąd zasłaniał śmierć). Ekrany czekają już od zabicia.
# Gdy zabicie kończy całe zlecenie, Piwnica gaśnie w tej samej chwili: śmierć gra wtedy na zamrożonym obrazie pola
# zdjętym bez figury i paska (`_plate`), z tą samą taśmą w tym samym miejscu, a pasek życia spada obok do zera.
# Cios zadany zaklęciem: stempel czeka na bębny (PhaseSpellHold). Klik w obraz po końcu zlecenia pomija.
# „Ogranicz ruch”: odcisk od razu, bez spadania i wstrząsu.
class_name BossEndStamp
extends CanvasLayer

signal finished

const ART := &"stamp_boss_down"
const LAYER := 49  # nad ekranami wyboru i raportem, pod przejściami
const WIDTH := 660.0
const TILT := -8.0
const MID_Y := 0.46  # środek odcisku w wysokości pola
const DIM_A := 0.45
const FALL_FROM := SummarySheet.STAMP_FROM
const FALL_S := SummarySheet.STAMP_FALL_S
const AFTER_S := 0.2  # chwila pustej sali między końcem śmierci a stemplem
const HOLD_S := 1.3
const OUT_S := 0.3
const OUT_STEPS := 5
const SOUND := SummarySheet.STAMP_SOUND
const TAPE := preload("res://scripts/ui/figure_tape.gd")

static var playing: BossEndStamp  # stempel na ekranie (jeden na raz) – czekają na niego ekrany

var hold: PhaseSpellHold

var _t := -1.0
var _due := false  # boss padł od zaklęcia, bębny jeszcze jadą
var _wait := 0.0  # do końca taśmy śmierci bossa
var _shot: Texture2D  # ostatni obraz gry pod stemplem, gdy zlecenie się skończyło
var _kill_shot: Texture2D
var _ghost := {}  # figura z chwili zabicia: {art, at, rest, s, plate}, a gdy śmierć gra – {tape, body}
var _stage := Control.new()  # śmierć na zamrożonym obrazie
var _over := false  # zlecenie skończone
var _root := Control.new()
var _mark := TextureRect.new()


func _init() -> void:
	name = "BossEndStamp"
	layer = LAYER
	visible = false


func _ready() -> void:
	_root.name = "Root"
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.draw.connect(_draw_back)
	_root.gui_input.connect(_on_input)
	add_child(_root)
	_stage.name = "Death"
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.clip_contents = true
	_root.add_child(_stage)
	var tex := UiAssets.texture(ART, Vector2i(960, 474))
	_mark.texture = tex
	_mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mark.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mark.size = Vector2(WIDTH, roundf(WIDTH * tex.get_height() / tex.get_width()))
	_mark.pivot_offset = _mark.size * 0.5
	_mark.rotation_degrees = TILT
	_root.add_child(_mark)
	EventBus.boss_killed.connect(_on_killed)
	EventBus.life_ended.connect(_on_life_ended)
	for s: Signal in [EventBus.life_started, EventBus.run_loaded]:
		s.connect(func(_p: Dictionary) -> void: clear())


func _exit_tree() -> void:
	clear()


## Boss kończący piętro: główny albo z ostatniego wpisu planu.
static func closes_floor(p: Dictionary) -> bool:
	return StringName(str(p.get("kind", ""))) == PhaseSystem.BOSS_MAIN or Run.phase.is_last_entry()


func play() -> void:
	_due = false
	_wait = 0.0
	_t = 0.0
	playing = self
	visible = true
	_mark.visible = true
	AudioHub.play(SOUND)
	_apply()


## Stempel wisi albo zaraz spadnie.
func busy() -> bool:
	return _t >= 0.0 or _due


func clear() -> void:
	_due = false
	_wait = 0.0
	_over = false
	_shot = null
	_kill_shot = null
	_ghost = {}
	for c in _stage.get_children():
		c.queue_free()
	_t = -1.0
	visible = false
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if playing == self:
		playing = null


func _on_killed(p: Dictionary) -> void:
	if not closes_floor(p):
		return
	clear()
	_keep_figure()
	_kill_shot = _screen()
	_due = true
	if hold == null or not hold.defer(_play_due):
		_play_due()


func _play_due() -> void:
	if not _due:
		return
	var figure := get_tree().get_first_node_in_group(BossFigure.GROUP) as BossFigure
	_wait = figure.die_s() if figure != null else 0.0
	if _wait > 0.0:
		_wait += AFTER_S
		playing = self
	else:
		play()


## Zabicie zamknęło zlecenie: ekran raportu już wchodzi, więc pod stemplem zostaje obraz pola. Śmierci jeszcze nie było
## widać (całej) – gra teraz do końca, stempel i raport dopiero po niej.
func _on_life_ended(_p: Dictionary) -> void:
	if not busy() and _wait <= 0.0:
		return
	_over = true
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	if _t < 0.0 and not _ghost.is_empty() and not Settings.reduce_motion:
		_play_death()
		return
	var falling := _due or _t < FALL_S
	_shot = _kill_shot if falling else _screen()
	_mark.visible = falling  # późniejszy obraz ma już odcisk na sobie
	if _t < 0.0:
		play()


## Figura znika z końcem życia, więc jej wygląd i miejsce trzeba zapamiętać w chwili zabicia.
func _keep_figure() -> void:
	var figure := get_tree().get_first_node_in_group(BossFigure.GROUP) as BossFigure
	if figure == null or figure.die_s() <= 0.0:
		return
	var px := figure._px
	_ghost = {"art": figure._art, "at": figure._body.get_global_transform(), "s": figure.die_s(),
		"rest": Rect2(Vector2(-roundf(px.x * 0.5), -px.y), px), "plate": _plate(figure)}


## Obraz pola bez bossa i bez tabliczek jego walki; bez okna null.
func _plate(figure: BossFigure) -> Texture2D:
	if DisplayServer.get_name() == "headless":
		return null
	var hide: Array[CanvasItem] = [figure]
	var hud := get_parent() as PhaseHud
	if hud != null:
		for c in hud.get_children():
			if c is CanvasItem and c != hud._glow and (c as CanvasItem).visible:
				hide.append(c)
	for c in hide:
		c.visible = false
	RenderingServer.force_draw(false)
	var shot := _screen()
	for c in hide:
		c.visible = true
	return shot


func _play_death() -> void:
	_due = false
	var whole := float(_ghost["s"]) + AFTER_S
	var seen := whole - _wait if _wait > 0.0 else 0.0  # tyle już zagrała figura w Piwnicy
	_shot = _ghost["plate"]
	_mark.visible = false
	_wait = whole - seen
	playing = self
	visible = true
	_root.modulate.a = 1.0
	var hud := get_parent() as Control
	_stage.size = hud.get_global_rect().size if hud != null else _root.size  # panel zostaje nad bossem
	var body := Control.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(body)
	var at: Transform2D = _ghost["at"]
	body.position = at.origin
	body.scale = Vector2(at.x.x, at.y.y)  # x ujemne – boss patrzył w lewo
	var sprite := TextureRect.new()
	sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprite.texture = UiAssets.texture(_ghost["art"])
	sprite.texture_filter = UiAssets.texture_filter(_ghost["art"])
	var mat := BossFigure.LOOK.material(true, UiAssets.entry(_ghost["art"]).get("look", {}))
	BossFigure.LOOK.no_outline(mat)
	sprite.material = mat
	var rest: Rect2 = _ghost["rest"]
	sprite.position = rest.position
	sprite.size = rest.size
	body.add_child(sprite)
	_ghost["tape"] = TAPE.new()
	_ghost["tape"].setup(sprite, _ghost["art"])
	_ghost["tape"].play(&"die", 0, true)
	_ghost["tape"].step(seen, false)
	_ghost["body"] = body
	_drain_bar()
	_root.queue_redraw()


## Pasek życia nad martwym bossem: krew spływa do zera i tak zostaje.
func _drain_bar() -> void:
	var hud := get_parent() as PhaseHud
	if hud == null or hud.boss._max <= 0:
		return
	var bar := PhaseBossBar.new()
	_stage.add_child(bar)
	bar.position = hud.boss.position
	bar._max = hud.boss._max
	bar._ticks = hud.boss._ticks
	bar._medal = hud.boss._medal
	bar._shown = hud.boss._shown
	bar.visible = true


func _screen() -> Texture2D:
	if DisplayServer.get_name() == "headless":
		return null
	return ImageTexture.create_from_image(get_viewport().get_texture().get_image())


func _process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		if _ghost.has("tape"):
			_ghost["tape"].step(delta, false)
			(_ghost["body"] as Control).visible = not _ghost["tape"].done
		if _wait <= 0.0:
			play()
		return
	if _t < 0.0:
		return
	_t += delta
	if _t >= FALL_S + HOLD_S + OUT_S:
		_end()
		return
	_apply()


func _end() -> void:
	clear()
	_mark.visible = true
	finished.emit()


func _apply() -> void:
	var calm := Settings.reduce_motion
	var k := 1.0 if calm else clampf(_t / FALL_S, 0.0, 1.0)
	_mark.scale = Vector2.ONE * lerpf(FALL_FROM, 1.0, k * k)
	_mark.modulate.a = clampf(k * 1.6, 0.0, 1.0)
	var shift := Vector2.ZERO
	if ScreenFX.enabled() and not calm:
		shift = SummarySheet._shake(_t - FALL_S) * 2.0
	_mark.position = (_mid() - _mark.size * 0.5).round() + shift
	var out := clampf((_t - FALL_S - HOLD_S) / OUT_S, 0.0, 1.0)
	_root.modulate.a = 1.0 - (out if calm else floorf(out * OUT_STEPS) / OUT_STEPS)
	_root.queue_redraw()


## Środek pola gry (prawy panel odsłonięty).
func _mid() -> Vector2:
	var hud := get_parent() as Control
	var field := hud.get_global_rect() if hud != null else _root.get_viewport_rect()
	return field.position + field.size * Vector2(0.5, MID_Y)


func _draw_back() -> void:
	var hud := get_parent() as Control
	var r := Rect2(Vector2.ZERO, _root.size)
	if _shot != null:
		_root.draw_texture_rect(_shot, r, false)
	elif _over:
		_root.draw_rect(r, Pal.VOID_DEEP)
	if _mark.visible:  # panel zostaje jasny
		var field := hud.get_global_rect() if hud != null else r
		_root.draw_rect(field, Color(Pal.VOID_DEEP, DIM_A * clampf(_t / FALL_S, 0.0, 1.0)))


func _on_input(e: InputEvent) -> void:
	var b := e as InputEventMouseButton
	if _over and b != null and b.pressed:
		_root.accept_event()
		_end()
