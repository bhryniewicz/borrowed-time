# ReelBigShot – panel automatu w chwili wejścia w bonus (spin z `bonus_triggered`, ReelPlay.bonus_entry). Na polu
# gry gra wtedy stempel (BonusStampEntry, reżyseria ReelBonus); stąd idzie tylko prawy panel:
# trafione pola zamierają na jedną
# klatkę w kości, a w chwili uderzenia (IMPACT_AT od big_s) – wybuch okna, po snopie z obu iglic, błysk ramy i wstrząs
# całej Piwnicy.
# Taśmy: assets/anim/reels_bigshot/reels_bigshot.tres (wpisy `reel_bigshot_*`: anchor, place, display_scale,
# hit_frame). Wczytywane w tle od pociągnięcia (wynik jest w payloadzie), zwalniane po pokazie.
# Dawny pełnoekranowy pokaz WIELKI STRZAŁ (reels_bigshot2, tabliczka, krople krwi) usunięty 30.12.2026.
# „Ogranicz ruch” – nic nie gra. UI tylko czyta (payload reels_spun przez ReelGrid.play()).
class_name ReelBigShot
extends Node

## uderzenie stempla (s od big_s) – koniec skróconego pokazu wygranej
const IMPACT_AT := 1.0667
const FREEZE_S := 1.0 / 30.0
const LINGER_MAX_S := 3.0  # po końcu pociągnięcia – najdłużej tyle trwa dogasanie
const ENTRY_TAIL_S := 1.2  # dogasanie panelu po uderzeniu
const SHAKE := [6.0, 0.50]  # [px, czas]
const GLOW_A := 1.0
const GLOW_TAU := 0.16
const WINDOW_C := Vector2(258.5, 405)  # środek okna bębnów (px panelu)
const ID := {"window": &"reel_bigshot_window_burst", "spire": &"reel_bigshot_spire_sheaf",
	"glow": &"reel_bigshot_frame_glow"}

var grid: ReelGrid
## panel (rodzic) – wstrząs dostaje jego rodzic (Piwnica)
var panel: Control
## maszyna bonusowa w tym samym panelu
var bonus: ReelBonus

var _pfx: Control
var _pglow: Control
var _frames := ReelBonusFrames.new()
var _play: ReelPlay
var _active := false
var _t := 0.0
var _linger := 0.0
var _shake_host: Control
var _shake_base := Vector2.ZERO
var _shaking := false


func _init() -> void:
	name = "ReelBigShot"


func _ready() -> void:
	if panel == null:
		panel = get_parent() as Control
	_pglow = _layer("BigShotGlow", _draw_pglow)
	_pfx = _layer("BigShotFx", _draw_pfx)
	EventBus.reels_spun.connect(_on_spun)
	EventBus.life_started.connect(func(_p: Dictionary) -> void: _stop())
	_attach_host.call_deferred()


func _attach_host() -> void:
	_shake_host = panel.get_parent() as Control


func _layer(n: String, f: Callable) -> Control:
	var l := Control.new()
	l.name = n
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size = ReelGrid.LAYER_SIZE
	l.visible = false
	l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	l.draw.connect(f)
	panel.add_child(l)
	return l


## Spin, który wyzwala bonus (poza trybem bonusowym) – wejście ze stemplem.
static func _wants(p: Dictionary) -> bool:
	return str(p.get("mode", "normal")) != "bonus" and bool(p.get("bonus_triggered", false))


# --- taśmy ---

## Wczytanie w tle od chwili pociągnięcia (wynik jest już w payloadzie).
func _on_spun(p: Dictionary) -> void:
	if not _wants(p):
		return
	_stop()
	_request()


func _request() -> void:
	_frames.request([] if Settings.reduce_motion else ID.values())


func _anchor(id: StringName) -> Vector2:
	var a: Array = UiAssets.entry(id).get("anchor", [0, 0])
	return Vector2(float(a[0]), float(a[1])) if a.size() == 2 else Vector2.ZERO


## Chwila startu taśmy, której `hit_frame` ma wypaść w `hit`.
func _start_for_hit(key: String, hit: float) -> float:
	var e := UiAssets.entry(ID[key])
	var hf: Variant = e.get("hit_frame", 0)
	return hit - (float(hf) if hf != null else 0.0) / maxf(1.0, float(e.get("fps", 30)))


## Miejsce z manifestu (`place.pos`; lista – i-ty punkt).
func _place(key: String, i := 0) -> Vector2:
	var pos: Variant = (UiAssets.entry(ID[key]).get("place", {}) as Dictionary).get("pos", [0, 0])
	var a: Array = pos if pos is Array else [0, 0]
	if not a.is_empty() and a[0] is Array:
		a = a[mini(i, a.size() - 1)]
	return Vector2(float(a[0]), float(a[1]))


# --- start / koniec ---

func _process(delta: float) -> void:
	var p := grid.play() if grid != null else null
	if _active and p != _play:
		if p == null and _linger <= LINGER_MAX_S and _t < IMPACT_AT + ENTRY_TAIL_S:  # po pociągnięciu: dogasa
			_t += delta
			_linger += delta
			_tick()
			return
		_stop()
	if p == null or not p.bonus_entry:
		return
	var t := grid.play_time() - p.big_s
	if not _active:
		if t < 0.0:
			return
		_begin(p)
	_t = t
	_tick()


func _tick() -> void:
	_apply_shake()
	_pfx.queue_redraw()
	_pglow.queue_redraw()


func _begin(p: ReelPlay) -> void:
	_play = p
	_active = true
	_t = 0.0
	_linger = 0.0
	_request()  # bez wczytania od pociągnięcia (np. wczytanie w trakcie) – dociąga synchronicznie
	if not Settings.reduce_motion:
		for id: StringName in ID.values():
			_frames.get_sf(id)
	_pfx.visible = true
	_pglow.visible = true


func _stop() -> void:
	_active = false
	_play = null
	_frames.release(ID.values())  # odbiera też wątki w toku
	if _shaking:
		_shake_host.position = _shake_base
		_shaking = false
	_pfx.visible = false
	_pglow.visible = false


## Uderzenie stempla (s od big_s).
func _hit() -> float:
	return _play.tw0 - _play.big_s


# --- wstrząs (cała Piwnica) ---

func _apply_shake() -> void:
	if _shake_host == null:
		return
	var off := Vector2.ZERO
	var a := _t - _hit()
	if Settings.screen_shake and not Settings.reduce_motion and a >= 0.0 and a < float(SHAKE[1]):
		var ang := ReelBigShotParts.hash01(int(_t * 30.0), int(_hit() * 100.0)) * TAU
		off = (Vector2(cos(ang), sin(ang)) * float(SHAKE[0]) * (1.0 - a / float(SHAKE[1]))).round()
	if off != Vector2.ZERO and not _shaking:
		_shaking = true
		_shake_base = _shake_host.position
	if _shaking:
		_shake_host.position = _shake_base + off
		if off == Vector2.ZERO:
			_shaking = false


# --- rysowanie ---

func _blit(ci: CanvasItem, key: String, tex: Texture2D, at: Vector2, flip := false, alpha := 1.0) -> void:
	if tex == null or alpha <= 0.0:
		return
	var id: StringName = ID[key]
	var sc := UiAssets.display_scale(id)
	var anc := _anchor(id) * sc
	var sz := tex.get_size() * sc
	if flip:
		ci.draw_texture_rect(tex, Rect2((at + Vector2(anc.x - sz.x, -anc.y)).round(), Vector2(-sz.x, sz.y)), false,
			Color(Color.WHITE, alpha))
	else:
		ci.draw_texture_rect(tex, Rect2((at - anc).round(), sz), false, Color(Color.WHITE, alpha))


## Klatka taśmy `key`, której `hit_frame` pada w uderzeniu; null przed startem / po końcu.
func _frame(key: String) -> Texture2D:
	var a := _t - _start_for_hit(key, _hit())
	return _frames.frame(ID[key], a, false, true) if a >= 0.0 else null


## Jeden błysk ramy w uderzeniu.
func _draw_pglow() -> void:
	if not _active or Settings.reduce_motion or _t < _hit():
		return
	var tex := _frames.frame_n(ID["glow"], 0)
	if tex != null:
		_pglow.texture_filter = UiAssets.texture_filter(ID["glow"])
		_blit(_pglow, "glow", tex, _place("glow"), false, minf(1.0, GLOW_A * exp(-(_t - _hit()) / GLOW_TAU)))


func _draw_pfx() -> void:
	if not _active or Settings.reduce_motion:
		return
	if _t < FREEZE_S:  # zamarcie: trafione pola 1 klatkę w kości
		for sh in _play.shows:
			for c: Variant in sh["cells"]:
				ReelCellShape.draw(_pfx, int(c), ReelCellShape.Part.FILL, Pal.BONE)
	_blit(_pfx, "window", _frame("window"), _place("window"))
	for side in 2:
		_blit(_pfx, "spire", _frame("spire"), _place("spire", side), side == 1)
