# Najprostszy widok umiejętności bossa (02.01.2027, ROBOCZE), dopóki Grafik nie narysuje efektów: zdanie zapowiedzi
# z biegnącym odliczaniem, kreskowany obrys zasięgu na posadzce i znaki na trafianych Maszynach. Boss wskazuje pole
# stanu z promieniem (`reach`) i ikonę. Liczby z run.phase.boss.ability.state; nic nie zmienia w grze.
extends Control

const DASHES := 40
const DASH := 0.6
const RIM_W := 4.0
const MARK := Vector2(48, 45)  # środek znaku w układzie MachineView (jak MachineStateTag)
const ICON := 34.0
const PAD := 7.0

var reach := &""  # pole stanu: promień zasięgu w px; "" = bez obrysu
var icon := &"icon_state_off"
var always := false  # obrys przez całą walkę, nie tylko w zapowiedzi

var _hub: Control
var _s: Dictionary = {}
var _told: Dictionary = {}
var _feet := Vector2.INF
var _ground := Control.new()


func _init() -> void:
	for c: Control in [self, _ground]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiAssets.linear(c)
	_ground.draw.connect(_draw_rim)


func setup(layer: Control) -> void:
	_hub = layer
	for c: Control in [self, _ground]:
		c.size = TrapFx.AREA
	_hub.under.add_child(_ground)


func _exit_tree() -> void:
	_ground.queue_free()


func update(snap: Dictionary) -> void:
	var boss: Dictionary = (snap.get("phase", {}) as Dictionary).get("boss", {})
	var ability: Dictionary = boss.get("ability", {})
	var fig: BossFigure = _hub.boss()
	var alive := bool(ability.get("active", false)) and fig != null and fig.active() and fig.on_road \
		and float(boss.get("hp", 0)) > 0.0
	_s = ability.get("state", {}) if alive else {}
	_told = ability.get("announced", {}) if alive else {}
	_feet = fig.position if alive else Vector2.INF
	if not _told.is_empty():
		_hub.told.say(warn_text(_told), Pal.GOLD, icon)
	queue_redraw()
	_ground.queue_redraw()


## Zdanie zapowiedzi z tym, co zostało (testy).
static func warn_text(told: Dictionary) -> String:
	var left := {"lead": maxi(1, ceili(float(told["left_s"])))}
	var args: Dictionary = (told["args"] as Dictionary).merged(left, true)
	for k: String in args:
		if args[k] is float and is_equal_approx(args[k], roundf(args[k])):
			args[k] = int(args[k])
	return TranslationServer.translate(str(told["text_key"])).format(args)


func _draw_rim() -> void:
	var r := float(_s.get(String(reach), 0.0))
	if r <= 0.0 or not _feet.is_finite() or not (always or not _told.is_empty()):
		return
	var tint := Pal.GOLD if not _told.is_empty() else Color(Pal.BONE_SHADE, 0.45)
	for i in DASHES:
		var a := TAU * i / DASHES
		var p := _feet + Vector2.from_angle(a) * r
		var q := _feet + Vector2.from_angle(a + TAU / DASHES * DASH) * r
		_ground.draw_line(p + Vector2(0, 3), q + Vector2(0, 3), Color(Pal.VOID, 0.5), RIM_W + 2.0, true)
		_ground.draw_line(p, q, tint, RIM_W, true)


func _draw() -> void:
	for id: int in _s.get("targets", []):
		var v: MachineView = _hub.floor_view.view(id)
		if v == null or _told.is_empty():
			continue
		var side := ICON + PAD * 2.0
		var box := Rect2((v.position + MARK - Vector2(side, side) * 0.5).round(), Vector2(side, side))
		draw_rect(box, Pal.VOID)
		draw_rect(box.grow(-1.0), Pal.GOLD)
		draw_rect(box.grow(-3.0), Pal.VOID_2)
		draw_texture_rect(UiAssets.texture(icon), box.grow(-PAD), false)
