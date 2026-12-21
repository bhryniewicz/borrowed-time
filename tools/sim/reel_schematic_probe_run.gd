# Cialo sondy tools/sim/reel_schematic_probe.gd (ladowane po starcie autoloadow).
extends RefCounted

const MARKS: Array[int] = [20, 40, 100]
const PTS_SCHEMATIC := 60.0  # jak metrics.py REEL_PTS_SCHEMATIC


func run(args: PackedStringArray) -> int:
	Save.enabled = false  # bez zapisu user://
	var seed0 := 1
	var lives := 1000
	for a: String in args:
		if a.begins_with("--seed="):
			seed0 = int(a.get_slice("=", 1))
		elif a.begins_with("--lives="):
			lives = int(a.get_slice("=", 1))
		elif a.begins_with("--override="):
			var kv := a.trim_prefix("--override=")
			var path := kv.get_slice("=", 0)
			var raw := kv.substr(path.length() + 1)
			var parsed: Variant = JSON.parse_string(raw)
			DB.balance.override(path, parsed if parsed != null else raw)
	var rows: Array = [[], [], []]
	for i in lives:
		GameAPI.start_life({"seed": seed0 * 1000000 + i, "character": "condemned", "circle": 1})
		var r: ReelSystem = Run.reels
		var surv := float(ReelSystem.survivor_souls_value())
		var acc := [0, 0, 0, 0.0, 0.0, 0.0]
		var n := 0
		while n < MARKS[-1]:
			Run.sand_ticks = DB.balance.s_to_ticks(1000.0)
			var p := r.spin()
			if str(p["mode"]) == ReelSystem.MODE_BONUS:
				var t: Dictionary = p["total"]
				acc[4] += float(t["blood"]) + float(t["souls"]) + float(t["sand"])
				acc[5] += float(t["sand"])
				for id: Variant in t["schematics"]:
					var tier := Run.schematics.def_of(StringName(str(id))).tier
					acc[0 if tier == 2 else 1] += 1
					acc[4] += PTS_SCHEMATIC
				continue
			var tt: Dictionary = p["total"]
			acc[4] += float(tt["blood"]) + float(tt["souls"]) + float(tt["sand"])
			acc[5] += float(tt["sand"])
			acc[3] += float((p["cost"] as Dictionary)["sand"])
			for w: Variant in p["wins"]:
				if str((w as Dictionary)["res"]) == ReelSystem.RES_SURVIVOR:
					acc[4] += float((w as Dictionary)["amount"]) * surv
			r.survivor_pending = 0
			n += 1
			if bool(p["bonus_triggered"]):
				acc[2] += 1
			var k := MARKS.find(n)
			# bonus z obrotu na granicy rozliczany przed zapisem
			if k >= 0 and r.mode != ReelSystem.MODE_BONUS:
				(rows[k] as Array).append(acc.duplicate())
			elif k >= 0:
				var b := r.spin()
				var bt: Dictionary = b["total"]
				acc[4] += float(bt["blood"]) + float(bt["souls"]) + float(bt["sand"])
				acc[5] += float(bt["sand"])
				for id: Variant in bt["schematics"]:
					acc[0 if Run.schematics.def_of(StringName(str(id))).tier == 2 else 1] += 1
					acc[4] += PTS_SCHEMATIC
				(rows[k] as Array).append(acc.duplicate())
	print(JSON.stringify({"ok": true, "seed": seed0, "lives": lives, "rows": rows}))
	return 0
