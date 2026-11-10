# ResourceRowJ4 (Piwnica J4, prawy panel – pakiet J4-P, 09.11.2026): zasoby między separatorami z rombem.
# Wzorzec: assets/UI/resources-blood-scales-souls.png i zrzut Screens/cellar-j4/cellar.webp (x 1572…1896, y 330…420).
# Wiersz 1 (środek y 22): ikona Krwi, liczba Krwi (Silkscreen 32), pasek Wagi (102×14: ramka panel 2, ink 2, udział Krwi
# blood od lewej, reszta ash-light, znacznik 50/50 bone), liczba Dusz, ikona Dusz. Wiersz 2 (środek y 66): Gniazda
# `used/total` i Złom (Silkscreen 24). Liczby usunięte z panelu J4 (Passa, Chór, strefa Wagi, Trofea, Szczególni) są
# w podpowiedziach po najechaniu (F9). UI tylko czyta (Run, snapshot) – nic nie liczy.
class_name ResourceRowJ4
extends Control

const W := 324
const H := 90
const BAR := Rect2(110, 13, 102, 18)

var _blood_icon: TextureRect
var _blood: Label
var _souls: Label
var _souls_icon: TextureRect
var _bar: Control
var _slots: Label
var _slots_icon: TextureRect
var _scrap: Label
var _scrap_icon: TextureRect
var _share := 0.5
var _dirty := true


func _init() -> void:
	custom_minimum_size = Vector2(W, H)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blood_icon = _hot(UiAssets.sprite(&"icon_blood"))
	_blood = _hot(UiBits.label("0", &"LabelPlaque", Pal.BONE))
	_souls = _hot(UiBits.label("0", &"LabelPlaque", Pal.BONE))
	_souls.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_souls_icon = _hot(UiAssets.sprite(&"icon_soul"))
	_bar = Control.new()
	_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	_bar.position = BAR.position
	_bar.size = BAR.size
	_bar.draw.connect(_draw_bar)
	add_child(_bar)
	_slots_icon = _hot(UiAssets.sprite(&"icon_slot"))
	_slots = _hot(UiBits.label("0/0", &"LabelTitle", Pal.BONE))
	_scrap_icon = _hot(UiAssets.sprite(&"icon_scrap"))
	_scrap = _hot(UiBits.label("0", &"LabelTitle", Pal.BONE))


func _hot(c: Control) -> Control:
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(c)
	return c


func _ready() -> void:
	for s: Signal in [EventBus.life_started, EventBus.currency_changed, EventBus.streak_changed,
			EventBus.scales_changed, EventBus.machine_built, EventBus.machine_dismantled, EventBus.choir_joined,
			EventBus.choir_left, EventBus.choir_seat_bought, EventBus.trophy_hung, EventBus.trophy_burnt]:
		s.connect(func(_p: Dictionary) -> void: _dirty = true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_dirty = true


func _process(_delta: float) -> void:
	if _dirty and is_visible_in_tree():
		_dirty = false
		refresh()


func refresh() -> void:
	var snap := Run.snapshot() if Run.is_alive else {}
	_blood.text = str(Run.blood)
	_souls.text = str(Run.souls)
	_slots.text = "%d/%d" % [Run.slots_used, Run.slots_total]
	_scrap.text = str(Run.scrap)
	_place()
	# Passa → podpowiedź Krwi (Q-037: mnożnik ze snapshotu)
	var streak: Dictionary = snap.get("streak", {})
	var bt := "%s %d" % [tr("HUD_BLOOD"), Run.blood]
	if int(streak.get("level", 0)) > 0:
		bt += "\n" + tr("HUD_STREAK_FMT").format({"m": "%.2f" % float(streak.get("mult", 1.0))})
		bt += " · %s" % Hourglass.format_seconds(ceili(float(streak.get("left_s", 0.0))))
	_blood.tooltip_text = bt
	_blood_icon.tooltip_text = bt
	# Chór → podpowiedź Dusz (M6 `choir`)
	var ch: Dictionary = snap.get("choir", {})
	var st := "%s %d\n%s · %s" % [tr("HUD_SOULS"), Run.souls,
		tr("HUD_CHOIR_SEATS_FMT").format({"n": int(ch.get("count", ch.get("choir_count", 0))),
			"seats": int(ch.get("seats", ch.get("choir_slots", 0))), "sp": int(ch.get("special_seats", 0))}),
		tr("HUD_CHOIR_FMT").format({"n": int(ch.get("income", 0)), "s": int(ch.get("every_s", 0))})]
	_souls.tooltip_text = st
	_souls_icon.tooltip_text = st
	# Waga → pasek + strefa w podpowiedzi
	var prof: Dictionary = snap.get("profile", {})
	_share = clampf(float(prof.get("blood_share", 0.5)), 0.0, 1.0)
	var zone := str(prof.get("scales", "even"))
	var zt := tr("HUD_SCALES_EVEN")
	if zone == "bloody":
		zt = tr("HUD_SCALES_BLOODY").format({"pct": roundi(_share * 100.0)})
	elif zone == "soulful":
		zt = tr("HUD_SCALES_SOULFUL").format({"pct": roundi((1.0 - _share) * 100.0)})
	_bar.tooltip_text = "%s · %s" % [tr("HUD_SCALES"), zt]
	_bar.queue_redraw()
	# Gniazda + Trofea na Hakach i Szczególni (zasoby usunięte z panelu J4)
	var tro: Dictionary = snap.get("trophies", {})
	var sp_in := 0 if (ch.get("special_member", {}) as Dictionary).is_empty() else 1
	var slt := "%s %d/%d\n%s %d/%d\n%s %d/%d" % [tr("HUD_SLOTS"), Run.slots_used, Run.slots_total,
		tr("HUD_TROPHIES"), (tro.get("hung_list", []) as Array).size(), int(tro.get("hooks", 0)),
		tr("HUD_SPECIAL"), sp_in, int(ch.get("special_seats", 0))]
	_slots.tooltip_text = slt
	_slots_icon.tooltip_text = slt
	_scrap.tooltip_text = "%s %d" % [tr("HUD_SCRAP"), Run.scrap]
	_scrap_icon.tooltip_text = _scrap.tooltip_text


## Rozmieszczenie wg wzorca (px względem x 1572 ekranu): Krew od 4, Dusze do 324; wiersz 2 wyśrodkowany.
func _place() -> void:
	for l: Label in [_blood, _souls, _slots, _scrap]:
		l.reset_size()
	_at(_blood_icon, 4, 22)
	_at(_blood, 32, 22)
	_at(_souls_icon, W - _souls_icon.size.x, 22)
	_at(_souls, W - _souls_icon.size.x - 10 - _souls.size.x, 22)
	_at(_slots_icon, 64, 66)
	_at(_slots, 64 + _slots_icon.size.x + 12, 66)
	_at(_scrap_icon, 211, 66)
	_at(_scrap, 211 + _scrap_icon.size.x + 12, 66)


func _at(c: Control, x: float, cy: float) -> void:
	c.position = Vector2(roundf(x), roundf(cy - c.size.y / 2.0))


func _draw_bar() -> void:
	var r := Rect2(Vector2.ZERO, BAR.size)
	_bar.draw_rect(r, Pal.PANEL)
	_bar.draw_rect(r.grow(-2), Pal.INK)
	var inner := r.grow(-4)
	_bar.draw_rect(inner, Pal.ASH_LIGHT)
	_bar.draw_rect(Rect2(inner.position, Vector2(roundf(inner.size.x * _share), inner.size.y)), Pal.BLOOD)
	_bar.draw_rect(Rect2(inner.position, Vector2(roundf(inner.size.x * _share), 2)), Pal.ALARM)
	var mx := roundf(r.size.x / 2.0) - 1
	_bar.draw_rect(Rect2(mx - 1, 0, 4, r.size.y), Pal.INK)
	_bar.draw_rect(Rect2(mx, 1, 2, r.size.y - 2), Pal.BONE)
