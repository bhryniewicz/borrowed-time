extends GutTest
# 10 000 zwyklych ofiar (M7 §12, O6): Naznaczeni z pity (M9 P-058 H: marked_base_pct 1% + 0,25 pp / ofiare
# bez) ok. 4,5% – oczekiwana czestosc liczona z rozkladu geometrycznego z pity (1 / E[odstep]) ± 1 pp;
# najdluzsza susza < limitu z rozkladu (P(susza >= L) × liczba cykli < 0,001; przy 1% + 0,25 pp L = 95,
# przy 2% + 1 pp bylo 47, przy 6% – 40); strumien "marked". Limit liczony z danych – --override dziala.

const N := 10000
## Tolerancja suszy: oczekiwana liczba susz >= limitu w N ofiarach.
const DROUGHT_P := 0.001


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	GameAPI.start_life({"seed": 102})


func after_each() -> void:
	GameAPI.end_life(&"test")


## Oczekiwana czestosc Naznaczonych: 1 / E[liczba ofiar do trafienia] przy p_k = (base + pity × k) / 100.
func _expected() -> float:
	var base := float(DB.balance.get_value("victims.marked_base_pct", 0)) / 100.0
	var pity := float(DB.balance.get_value("victims.marked_pity_pp", 0)) / 100.0
	var surv := 1.0
	var mean := 0.0
	for k in 1000:
		var p := clampf(base + pity * k, 0.0, 1.0)
		mean += float(k + 1) * surv * p
		surv *= 1.0 - p
		if surv <= 0.0:
			break
	return 1.0 / mean


## Najkrotsza susza L, ktorej oczekiwana liczba w N ofiarach (≈ N × czestosc cykli) jest < DROUGHT_P.
func _drought_limit() -> int:
	var base := float(DB.balance.get_value("victims.marked_base_pct", 0)) / 100.0
	var pity := float(DB.balance.get_value("victims.marked_pity_pp", 0)) / 100.0
	var cycles := N * _expected()
	var surv := 1.0
	for k in 1000:
		if surv * cycles < DROUGHT_P:
			return k
		surv *= 1.0 - clampf(base + pity * k, 0.0, 1.0)
	return 1000


func test_marked_rate_and_drought() -> void:
	Run.victims.marked_since = 0
	var hits := 0
	var since := 0
	var longest := 0
	for i in N:
		var v := Run.victims.make_victim(&"medium", &"greed", &"plain")
		Run.victims.roll_marked(v)
		if v.marked:
			hits += 1
			since = 0
		else:
			since += 1
			longest = maxi(longest, since)
	var rate := float(hits) / N
	gut.p("Naznaczeni: %.4f (oczekiwane %.4f), najdluzsza susza %d" % [rate, _expected(), longest])
	assert_almost_eq(rate, _expected(), 0.01)
	assert_lt(longest, _drought_limit(), "susza (limit z rozkladu pity: %d)" % _drought_limit())
