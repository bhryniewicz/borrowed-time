extends GutTest
# Alembik (M6 §12): 10 000 losowan × 3 rodzaje przez SurvivorSystem (strumien alembic) → czestosc wyniku ±1 pp od
# tabeli data/alembic_table.json (ta sama liczba w UI – snapshot alembic.tables, preview survivor_alembic.table).

const N := 10000
const TOL := 0.01


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 66})


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func test_alembic_table_10000() -> void:
	var sv := Run.survivors
	var m: MachineSystem.MachineInst = Run.machines.instances[0]
	for kind: StringName in [&"common", &"special", &"innocent"]:
		var weights := DB.alembic_weights(kind)
		var counts := {}
		var s := sv.on_survivor(m, Run.victims.make_victim(&"medium", &"greed", &"plain"))
		sv.cards.erase(s)
		s.kind = kind
		for i in N:
			sv.cauldrons[0].survivor = s
			sv.cauldrons[0].ready = false
			sv._alembic_finish(0)
			var r := String(sv.cauldrons[0].result)
			counts[r] = int(counts.get(r, 0)) + 1
		var total := 0.0
		for r2: Variant in weights:
			total += float(weights[r2])
		for r3: Variant in weights:
			assert_almost_eq(float(counts.get(r3, 0)) / N, float(weights[r3]) / total, TOL,
				"%s %s" % [kind, r3])
