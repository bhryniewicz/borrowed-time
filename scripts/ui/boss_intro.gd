# BossIntro – zapowiedź bossa u góry pola gry (pętla piętra; uwagi autora 24.12.2026: „wstęp do tego, kto to jest”,
# tylko na chwilę, mniejsze pismo i czaszki niż w makiecie). Po `boss_spawned` od razu jest na ekranie: malowany
# sztandar gry (BannerCloth) z nazwą gotykiem i dwiema czaszkami z bębna; po HOLD_S chowa się za górną krawędź
# i zostaje sam pasek życia bossa. Dopóki wisi, zastępuje pasek fal i pasek bossa (PhaseHud). Zegar nie staje.
# Nazwa: `UI_BOSS_<ID>_NAME` (gdy logika poda własne id bossa), zapasowo `UI_BOSS_MINI_NAME` / `UI_BOSS_MAIN_NAME`
# – ROBOCZE. Dźwięk: data/audio.json → triggers.boss_spawned. „Ogranicz ruch”: pojawia się i znika bez ruchu.
class_name BossIntro
extends Control

const SC := 1.4  # px ekranu na px grafiki tkaniny
const TOP := 4.0
const PX := 46
const MIN_PX := 30
const SKULL := &"reel_sym_skull"
const SKULL_PX := 44.0
const SKULL_GAP := 14.0
const PAD := 16.0  # od czaszek do strzępów
const HOLD_S := 1.9
const STEP_S := 0.03
const IN_Y: Array[float] = [-40, -16, 5, 0]  # pojawia się od razu, tylko dosiada
const OUT_Y: Array[float] = [4, -14, -44, -84, -130]
const SHADOW := Vector2(0, 6)
const NAME_FMT := "UI_BOSS_%s_NAME"

var hud: PhaseHud
var title := ""

var _px := PX
var _t := -1.0


## Podpina zapowiedź, stempel pokonania i figurę bossa do HUD-u faz.
static func attach(phase_hud: PhaseHud) -> BossIntro:
	var i := BossIntro.new()
	i.hud = phase_hud
	phase_hud.add_child(i)
	var s := BossEndStamp.new()
	s.hold = phase_hud.hold
	phase_hud.add_child(s)
	return i


## Imię bossa padło już na planszy przed salą (BossCard; przełącznik phase.boss_card.hides_intro) – bez sztandaru.
static func skipped(boss: Dictionary) -> bool:
	var p := Run.phase
	return p != null and p.plan.size() > 1 and p.is_last_entry() \
		and bool(DB.balance.get_value("phase.boss_card.hides_intro", false)) \
		and PhaseSystem.BossCard.shows(StringName(str(boss.get("kind", ""))))


## Po ilu sekundach od `boss_spawned` wchodzi figura bossa.
static func wait_s(boss: Dictionary) -> float:
	return 0.0 if skipped(boss) else total_s()


static func total_s() -> float:
	return HOLD_S + (0.0 if Settings.reduce_motion else STEP_S * OUT_Y.size())


## Nazwa bossa z payloadu `boss_spawned`.
static func name_of(boss: Dictionary) -> String:
	for k: String in ["id", "kind"]:
		var key := NAME_FMT % str(boss.get(k, "")).to_upper()
		var text := TranslationServer.translate(key)
		if String(text) != key:
			return ScreenBanner.title_case(text)
	return ""


func _init() -> void:
	name = "BossIntro"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visible = false


func _ready() -> void:
	EventBus.boss_spawned.connect(show_for)
	for s: Signal in [EventBus.life_started, EventBus.life_ended, EventBus.run_loaded, EventBus.boss_killed]:
		s.connect(func(_p: Dictionary) -> void: clear())


func busy() -> bool:
	return _t >= 0.0


func show_for(boss: Dictionary) -> void:
	var fig := get_tree().get_first_node_in_group(BossFigure.GROUP) as BossFigure
	if fig != null:
		fig.hold = hud.hold
	if skipped(boss):
		clear()
		return
	title = name_of(boss)
	_px = PX
	var room := (BannerCloth.MID_MAX - PAD * 2.0) * SC - (SKULL_PX + SKULL_GAP) * 2.0
	while _px > MIN_PX and _text_w() > room:
		_px -= 2
	var mid := _text_w() + (SKULL_PX + SKULL_GAP + PAD) * 2.0
	size = Vector2(ceilf(mid / SC) + BannerCloth.TAIL * 2.0, BannerCloth.HEIGHT) * SC
	_t = 0.0
	queue_redraw()
	_place()


func clear() -> void:
	if not busy():
		return
	_t = -1.0
	visible = false  # pasek fal i pasek bossa włącza PhaseHud


func _process(delta: float) -> void:
	if not busy():
		return
	_t += delta
	if _t >= total_s():
		clear()
		return
	_place()


func _place() -> void:
	visible = true
	hud.plaque.visible = false
	hud.boss.visible = false  # PhaseHud włącza go co klatkę wcześniej
	var dy := 0.0
	if not Settings.reduce_motion:
		dy = IN_Y[mini(int(_t / STEP_S), IN_Y.size() - 1)]
		if _t >= HOLD_S:
			dy = OUT_Y[mini(int((_t - HOLD_S) / STEP_S), OUT_Y.size() - 1)]
	position = Vector2(roundf((hud.size.x - size.x) * 0.5), TOP + hud.route_keep() + dy)


func _text_w() -> float:
	return FloorSignBanner.line_font().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, _px).x


func _draw() -> void:
	var len_px := size.x / SC
	for shade: bool in [true, false]:
		var off := SHADOW if shade else Vector2.ZERO
		var col := Color(Pal.INK, ScreenBanner.SHADOW_A) if shade else Color.WHITE
		BannerCloth.draw(self, len_px, SC, off, col, BannerCloth.TAIL)
		BannerCloth.draw_left(self, SC, off, col, not shade)
	var f := FloorSignBanner.line_font()
	var w := _text_w()
	var at := Vector2(roundf((size.x - w) * 0.5), ScreenBanner.baseline(size.y, _px))
	var edge := roundi(_px * 0.18)
	draw_string_outline(f, at + Vector2(0, 3), title, HORIZONTAL_ALIGNMENT_LEFT, -1, _px, edge, Pal.INK)
	draw_string_outline(f, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, _px, edge, Pal.VOID_DEEP)
	draw_string(f, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, _px, Pal.BONE)
	var tex := UiAssets.texture(SKULL)
	var y := roundf((size.y - SKULL_PX) * 0.5)
	for x: float in [at.x - SKULL_GAP - SKULL_PX, at.x + w + SKULL_GAP]:
		draw_texture_rect(tex, Rect2(roundf(x), y, SKULL_PX, SKULL_PX), false)
