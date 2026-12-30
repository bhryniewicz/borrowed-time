# Przycisk obok tabliczki czasu (autor 27.12.2026: przed każdą falą gracz sam klika start). Znak na klawiszu mówi, co
# będzie: PLAY – rusza fala, horda albo boss, strzałka – przejście do następnego przystanku (`next.kind` = room:
# opróżniona sala, Sklep). Strzałki nie ma, gdy gracz idzie dalej klikiem w pasek trasy
# (route/go_next.gd); PLAY jest zawsze.
# Dziecko górnej ramy panelu (`Frame`), więc skóra bojowa i bonusowa zakrywają go razem z ramą. Gdy jest co zacząć
# (`run.phase.play.action`), kamienna tabliczka czasu zwęża się (połówki zachodzą na siebie), a zza prawego filara
# wysuwa się przycisk; po starcie wracają i zostaje zwykła rama. Położenie: wpisy
# `side_panel_play_*` w data/assets.json, czasy: `ui.play_button`.
# Klik = `GameAPI.decide` z akcją z `play.action`; aktywność z `available_actions()`. Gdy gra czeka – łagodne żarzenie,
# przy „Ogranicz ruch” stoi bez żarzenia i bez jazdy.
extends Control

enum Cell { REST, HOVER, DOWN, OFF, LIT }

const BUTTON := &"side_panel_play_button"
const NEXT := &"side_panel_play_next"  # te same komórki ze strzałką
const KIND_ROOM := "room"
const PLATE := &"side_panel_play_plate"
const WALL := &"side_panel_play_wall"
const TIPS := {"wave": "UI_PLAY_WAVE", "horde": "UI_PLAY_HORDE", "boss": "UI_PLAY_BOSS", "room": "UI_PLAY_ROOM"}
const ROOMS := {"wave": "UI_ROUTE_BATTLE", "mini": "UI_ROUTE_MINI_BOSS", "main": "UI_ROUTE_BOSS",
	"shop": "UI_CHOICE_SHOP", "event": "UI_CHOICE_EVENT", "choice": "UI_ROUTE_CHOICE", "mystery": "UI_CHOICE_MYSTERY",
	"crystal": "UI_CHOICE_CRYSTAL", "gift": "UI_CHOICE_GIFT", "wager": "UI_CHOICE_WAGER"}
const GO_NEXT := preload("res://scripts/ui/route/go_next.gd")
const POLL_S := 0.2

var panel: SidePanelJ4
var niche: HourglassNiche
## 0 – zwykła rama, 1 – tabliczka zwężona, przycisk na miejscu.
var slide := 0.0

var _play := {}  # ostatni `run.phase.play`
var _enabled := false
var _hover := false
var _down := false
var _poll := 0.0
var _t := 0.0
var _seen := []  # co narysowane
var _face := BUTTON
var _hit := Control.new()  # sam przycisk: klik i dymek


func _init() -> void:
	name = "PlayButton"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = at(WALL)
	size = UiAssets.texture(WALL).get_size()
	clip_contents = true  # przycisk wyjeżdża zza filara
	UiAssets.apply_filter(self, BUTTON)
	_hit.name = "Hit"
	_hit.size = cell_size()
	add_child(_hit)


func _ready() -> void:
	_hit.gui_input.connect(_on_input)
	_hit.mouse_entered.connect(func() -> void:
		_hover = true
		if _enabled:
			AudioHub.play("ui_hover"))
	_hit.mouse_exited.connect(func() -> void: _hover = false)
	for s: Signal in [EventBus.play_wait_changed, EventBus.phase_changed, EventBus.run_loaded, EventBus.life_started,
			EventBus.life_ended, EventBus.pause_changed]:
		s.connect(func(_p: Dictionary) -> void: _poll = 0.0)
	_pose()


func _process(delta: float) -> void:
	_poll -= delta
	_t += delta
	if _poll <= 0.0:
		_poll = POLL_S
		read()
	var goal := 1.0 if shown() else 0.0
	if Settings.reduce_motion:
		slide = goal
	else:
		slide = move_toward(slide, goal, delta / maxf(0.01, _num("slide_seconds")))
	_pose()


## Stan z logiki: co wystartuje i czy teraz wolno.
func read() -> void:
	_play = Run.phase.play.to_json() if Run.is_alive else {}
	_enabled = false
	if action() == &"":
		return
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == action():
			_enabled = bool(a["enabled"])


func action() -> StringName:
	return StringName(str(_play.get("action", "")))


## Rysunek klawisza: strzałka przed przejściem do sali, inaczej PLAY.
func face() -> StringName:
	return NEXT if (_play.get("next", {}) as Dictionary).get("kind", "") == KIND_ROOM else BUTTON


## Jest co zacząć, a panel pokazuje zwykłą ramę.
func shown() -> bool:
	return action() != &"" and not (face() == NEXT and GO_NEXT.by_route()) and not niche.centered \
		and Run.reels.mode == ReelSystem.MODE_NORMAL \
		and not Hourglass.anim_running(Hourglass.PAUSE_REELS_BONUS_ANIM) and not _battle_skin()


func enabled() -> bool:
	return _enabled


## Klik działa dopiero, gdy przycisk stoi na miejscu.
func ready_to_press() -> bool:
	return _enabled and slide >= 1.0 and shown()


func press() -> void:
	if not ready_to_press() or not bool(GameAPI.decide({"id": action()}).get("ok", false)):
		AudioHub.play("ui_error")
	read()


## Komórka taśmy przycisku.
func cell() -> Cell:
	if not _enabled:
		return Cell.OFF
	if _down and _hover:
		return Cell.DOWN
	return Cell.HOVER if _hover else Cell.REST


## Siła żarzenia 0…1.
func glow() -> float:
	if Settings.reduce_motion or cell() != Cell.REST or not bool(_play.get("waiting", false)):
		return 0.0
	return _num("pulse_alpha") * (0.5 - 0.5 * cos(_t / maxf(0.1, _num("pulse_seconds")) * TAU))


## Co wystartuje – tekst dymku.
func tip() -> String:
	var next: Dictionary = _play.get("next", {})
	if next.is_empty():
		return ""
	var t := tr(str(TIPS[next["kind"]])).format({"n": next["wave"], "of": next["waves"], "count": next["count"],
		"what": tr(str(ROOMS.get(next["entry"], "")))})
	return t if _enabled else t + "\n" + tr("UI_PLAY_NOT_NOW")


## Przycisk w układzie tego węzła (samouczek, testy).
func button() -> Control:
	return _hit


func _battle_skin() -> bool:
	var skin := panel.get_node_or_null(^"BattleSkin") as BattleSkin
	return skin != null and skin.shown()


func _on_input(e: InputEvent) -> void:
	var b := e as InputEventMouseButton
	if b == null or b.button_index != MOUSE_BUTTON_LEFT:
		return
	_hit.accept_event()
	if b.pressed:
		_down = true
		if _enabled:
			AudioHub.play("stone_press")
	elif _down:
		_down = false
		if Rect2(Vector2.ZERO, _hit.size).has_point(b.position):
			press()


func _pose() -> void:
	var k := smoothstep(0.0, 1.0, slide)
	var off := (squeeze() * k).round()
	niche.fit(off.x, off.y)
	_hit.position = Vector2(roundf(lerpf(size.x, at(BUTTON).x - position.x, k)), at(BUTTON).y - position.y)
	_hit.visible = slide > 0.0
	if not _hit.visible:
		_hover = false
		_down = false
	_hit.tooltip_text = tip() if slide >= 1.0 else ""
	if action() != &"":  # chowany przycisk zostaje z ostatnim znakiem
		_face = face()
	var now := [off, _hit.position.x, cell(), snappedf(glow(), 0.02), _face]
	if now != _seen:
		_seen = now
		queue_redraw()


func _draw() -> void:
	if slide <= 0.0:
		return
	draw_texture(UiAssets.texture(WALL), Vector2.ZERO)
	paint_plate(self, _seen[0])
	paint_cell(self, _face, _hit.position, cell(), 1.0)
	if glow() > 0.0:
		paint_cell(self, _face, _hit.position, Cell.LIT, float(_seen[3]))


## Tabliczka czasu na murze (początek układu = mur), ściśnięta o `off`; zwraca jej miejsce.
static func paint_plate(ci: CanvasItem, off: Vector2) -> Rect2:
	var plate := UiAssets.texture(PLATE)
	var from := at(PLATE) - at(WALL)
	var half := Vector2(floorf(plate.get_width() * 0.5), plate.get_height())
	var gap := off.x - off.y  # o tyle połówki zachodzą na siebie
	for i in 2:
		var src := Rect2(Vector2((half.x + gap) * i, 0.0), half)
		src.size.x = plate.get_width() - src.position.x if i == 1 else half.x
		ci.draw_texture_rect_region(plate, Rect2(from + src.position + Vector2(off[i], 0.0), src.size), src)
	return Rect2(from + Vector2(off.x, 0.0), Vector2(plate.get_width() - gap, plate.get_height()))


static func paint_cell(ci: CanvasItem, id: StringName, to: Vector2, c: Cell, a: float) -> void:
	var s := cell_size()
	ci.draw_texture_rect_region(UiAssets.texture(id), Rect2(to, s), Rect2(Vector2(s.x * c, 0), s),
		Color(Color.WHITE, a))


static func _num(key: String) -> float:
	return float(DB.balance.get_value("ui.play_button." + key, 0.0))


## O ile zjeżdżają się połówki tabliczki, gdy obok stoi przycisk.
static func squeeze() -> Vector2:
	return _vec(UiAssets.entry(PLATE)["squeeze"])


static func cell_size() -> Vector2:
	return _vec(UiAssets.entry(BUTTON)["cell_size"])


static func at(id: StringName) -> Vector2:
	return _vec(UiAssets.entry(id)["at"])


static func _vec(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))
