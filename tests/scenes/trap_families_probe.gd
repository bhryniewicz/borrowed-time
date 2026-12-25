# Zrzut kamieni rodzin pułapek (Grafik, 25.12.2026): prawdziwy rząd MachineFamilyStones, po jednym rzędzie na wybraną
# rodzinę; ostatni kamień – pieczęć zablokowana (przygaszony).
# Użycie: godot --path . res://tests/scenes/trap_families_probe.tscn --write-movie <out>.png --fixed-fps 5 \
#   --quit-after 5 [-- opcja]
# `-- --icons` – 16 miniatur `icon_machine_<id>` ×1 (ShopTarget) i ×3 oraz karty schematów `schem_card_<id>`;
# `-- --ink=<id>` – prawdziwy pokaz wygranej schematu (ReelBonusPrize) z rysunkiem tuszem, --quit-after 12.
extends Control

const FAMS: Array[StringName] = [&"mech", &"tesla", &"ecto", &"seal", &"seal_locked"]


func _ready() -> void:
	Save.enabled = false
	Settings.persist = false
	Settings.reduce_motion = true
	var bg := ColorRect.new()
	bg.color = Pal.VOID_2
	bg.size = Vector2(1920, 1080)
	add_child(bg)
	for a in OS.get_cmdline_user_args():
		if a == "--icons":
			_icons()
			return
		if a.begins_with("--ink="):
			_ink(a.get_slice("=", 1))
			return
	for i in 4:
		var row := MachineFamilyStones.new()
		row.setup(FAMS, i)
		add_child(row)
		row.scale = Vector2.ONE * 1.35
		row.position = Vector2(90 + (i % 2) * 940, 200 + floori(i / 2.0) * 440)
		row.tiles()[4].self_modulate = Color(0.62, 0.62, 0.62)


func _icons() -> void:
	var k := 0
	for f: StringName in MachineDef.FAMILIES:
		for d: MachineDef in DB.machines_by_family(f):
			var at := Vector2(20 + (k % 8) * 236, 20 + floori(k / 8.0) * 530)
			for it: Array in [[d.icon_id, Vector2(0, 0), 144.0], [d.icon_id, Vector2(156, 96), 48.0]]:
				var ic := UiAssets.boxed(it[0], Vector2.ONE * float(it[2]))
				ic.position = at + it[1]
				add_child(ic)
			var card := UiAssets.sprite(StringName("schem_card_%s" % d.id))
			card.position = at + Vector2(0, 190)
			add_child(card)
			var l := UiBits.label(tr(d.name_key), &"LabelLabel")
			l.position = at + Vector2(0, 158)
			add_child(l)
			k += 1


func _ink(id: String) -> void:
	Settings.reduce_motion = false
	var host := Control.new()
	add_child(host)
	var pan := Control.new()
	pan.position.x = ReelBonusPrize.SKETCH_PANEL_X
	host.add_child(pan)
	var pz := ReelBonusPrize.new()
	pz.panel = pan
	pan.add_child(pz)
	await get_tree().process_frame
	await get_tree().process_frame
	pz.prepare(ReelBonusPrize.pick({"sym": "schematic", "res": "schematic", "amount": 1, "ids": [id]}))
	var a := 0.0
	while is_inside_tree():
		await get_tree().process_frame
		a += get_process_delta_time()
		pz.update(a)
