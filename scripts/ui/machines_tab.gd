# Zakładka MACHINES prawego panelu (makieta ScreenCellar `.bt-mlist-head` + MachineListItem): Maszyny do zbudowania
# pogrupowane nagłówkami rodzin (kwadracik w kolorze rodziny, nazwa, `n BUILT`). Klik pozycji → `open_build {machine}`
# (ekran Budowy z pauzą). M5: na górze `DRAFTING TABLE` (`open_drafting`, pauza) + `n READY · m GOAL MET!`
# (stany węzłów `snapshot.run.schematics.nodes`); lista pokazuje tylko Maszyny z kupionym schematem.
# Dane: akcje `build_machine` z available_actions + snapshot `machines`. Nic nie liczy.
class_name MachinesTab
extends VBoxContainer

const ROW := preload("res://scenes/ui/components/machine_row.tscn")
const FAMILIES: Array[StringName] = [&"verdict", &"penance", &"trial"]
const DOT := Vector2(12, 12)

var _dirty := true


func _ready() -> void:
	add_theme_constant_override(&"separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for s: Signal in [EventBus.life_started, EventBus.machine_built, EventBus.machine_dismantled,
			EventBus.sand_changed, EventBus.currency_changed, EventBus.screen_closed, EventBus.schematic_bought,
			EventBus.schematic_goal_met]:
		s.connect(func(_p: Dictionary) -> void: _dirty = true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_dirty = true


func _process(_delta: float) -> void:
	if _dirty and is_visible_in_tree():
		_dirty = false
		refresh()


func refresh() -> void:
	UiBits.clear(self)
	if not Run.is_alive:
		return
	add_child(_drafting_row())
	var built := {}
	for m: Dictionary in Run.snapshot().get("machines", []):
		built[m["def"]] = int(built.get(m["def"], 0)) + 1
	var acts: Array = []
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"build_machine":
			acts.append(a)
	for fam in FAMILIES:
		var rows: Array = acts.filter(func(a: Dictionary) -> bool:
			return str((a.get("preview", {}) as Dictionary).get("family", "")) == String(fam))
		if rows.is_empty():
			continue
		var n := 0
		for a: Dictionary in rows:
			n += int(built.get(str(a["params"]["machine"]), 0))
		add_child(_head(fam, n))
		for a: Dictionary in rows:
			var r := ROW.instantiate() as MachineRow
			add_child(r)
			r.setup(a, int(built.get(str(a["params"]["machine"]), 0)))
			r.pressed.connect(_on_row.bind(str(a["params"]["machine"])))


func _head(fam: StringName, n: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dot := ColorRect.new()
	dot.custom_minimum_size = DOT
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.color = Pal.FAMILY_FRAME.get(fam, Pal.PANEL)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(dot)
	var l := UiBits.label(tr("UI_FAMILY_%s" % String(fam).to_upper()))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	row.add_child(UiBits.label(tr("UI_BUILT_FMT").format({"n": n}), &"LabelMuted"))
	return row


## `DRAFTING TABLE` + licznik węzłów do kupienia i spełnionych celów.
func _drafting_row() -> Control:
	var col := UiBits.vbox(6)
	var ready := 0
	var met := 0
	for n: Dictionary in (Run.snapshot().get("schematics", {}) as Dictionary).get("nodes", []):
		if str(n.get("state", "")) == "available":
			ready += 1
			if int(n.get("tier", 1)) > 1:
				met += 1
	var b := Button.new()
	b.theme_type_variation = &"ButtonSecondary"
	b.focus_mode = Control.FOCUS_NONE
	b.text = tr("ACTION_OPEN_DRAFTING")
	b.pressed.connect(func() -> void: GameAPI.decide({"id": "open_drafting"}))
	col.add_child(b)
	col.add_child(UiBits.label(tr("UI_DRAFT_TAB_FMT").format({"ready": ready, "met": met}), &"LabelMuted"))
	return col


func _on_row(machine: String) -> void:
	GameAPI.decide({"id": "open_build", "params": {"machine": machine}})
