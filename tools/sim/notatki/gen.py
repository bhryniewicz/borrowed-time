"""Generator scenariuszy „notatki autora 22.11” (Analityk). Emulacje bez kodu gry:
boon Skazańca (stat_mod) = zmiana podaży / sterowanie typem ofiary / awaria (cykl Maszyn), nadpisania .tres ofiar
(jeden typ), parametry bota (kryształy, paczka E2 z P-110). Wynik: sim/scenariusze/notatki/*.yaml."""
import json, os, sys, copy
import yaml
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
OUT = os.path.join(ROOT, "sim", "scenariusze", "notatki")
BOTS = ["krwawy", "duszny", "pol-na-pol"]
S6 = [8000, 9000, 10000, 11000, 12000, 13000]
S10 = S6 + [14000, 15000, 16000, 17000]
WIERSZE = ["life_length_s", "years_peak", "won", "scars_per_life", "blood_total", "souls_total", "blood_per_min",
           "souls_per_min", "victims_arrived_per_min", "victims_per_min", "wave_lost_share", "automation_share",
           "placed_by_player", "helper_placed_victims", "family_share", "currency_by_source", "sand_added_by_source",
           "crystals_gained", "crystals_inserted_by_kind", "crystals_unused_share", "rare_victims", "marked_total",
           "years_by_source", "machine_idle_share", "ring_max_used", "upgrades_bought", "trial_count",
           "kills", "spared", "loot_by_family", "actions_rejected"]
MET = ["life_length_s", "years_peak", "won", "blood_per_min", "souls_per_min", "wave_lost_share", "actions_rejected"]
KONTR = [{"nazwa": "ODRZUCONE AKCJE BOTA", "metryka": "actions_rejected", "zakres": [0, 0]}]

def sm(stat, op, v):
    return {"type": "stat_mod", "stat": stat, "op": op, "value": v}

def boon(lab, *mods):
    return {"_etykieta": lab, "characters/condemned.boon": list(mods)}

MONO = {}
for vid in ["contrite", "hardened", "heavy", "light"]:
    MONO["victims/%s.blood" % vid] = 10
    MONO["victims/%s.souls" % vid] = 10
for vid in ["contrite", "hardened"]:
    MONO["victims/%s.only" % vid] = ""

def bot_json(b):
    return json.load(open(os.path.join(ROOT, "sim", "boty", b + ".json")))

def e2(b):
    """Paczka E2 z P-110 (bez Kopert + czas z Lady + bez martwych), dosłownie z kombi_<bot>.yaml."""
    d = yaml.safe_load(open(os.path.join(ROOT, "sim", "scenariusze", "uproszczenie", "kombi_%s.yaml" % b)))
    for w in d["warianty"]:
        if w["_etykieta"].startswith("E2"):
            return {k: v for k, v in w.items() if k != "_etykieta"}
    raise SystemExit("brak E2 " + b)

STEER = {"krwawy": [sm("victim_weight_mult_hardened", "mult", 3.0)],
         "duszny": [sm("victim_weight_mult_contrite", "mult", 3.0)],
         "pol-na-pol": [sm("victim_weight_mult_hardened", "mult", 2.0), sm("victim_weight_mult_contrite", "mult", 2.0)]}

def sc(nazwa, hip, kry, warianty, boty, meta, seedy, max_ticks=144000, typ="ab"):
    return {"nazwa": nazwa, "hipoteza": hip, "kryterium": kry, "typ": typ, "warianty": warianty,
            "postacie": ["condemned"], "boty": boty, "meta": {"profil": meta}, "krag": 1, "tryb": "szybki",
            "seedy": seedy, "zycia_na_sesje": 1, "max_ticks": max_ticks, "metryki": MET, "wiersze": WIERSZE,
            "cele": ["life_length_s"], "kontrole": KONTR}

def write(name, d):
    p = os.path.join(OUT, name + ".yaml")
    with open(p, "w") as fh:
        fh.write("# Wygenerowane: tools/sim/notatki/gen.py (autor 22.11.2026 – notatki po playteście).\n")
        yaml.safe_dump(d, fh, allow_unicode=True, sort_keys=False, width=140)
    print(p)

def main():
    os.makedirs(OUT, exist_ok=True)
    # 1. podaż ofiar / kolejka
    w = [{"_etykieta": "baza"},
         boon("fale-x0.5", sm("wave_interval_mult", "mult", 0.5)),
         boon("fale-x0.75", sm("wave_interval_mult", "mult", 0.75)),
         boon("fale-x1.5", sm("wave_interval_mult", "mult", 1.5)),
         boon("fala+1", sm("wave_size", "add", 1)),
         boon("kolejka+4", sm("rings_start", "add", 4)),
         boon("pierscienie-2", sm("rings_start", "add", -2)),
         boon("fale-x0.5+kolejka+4", sm("wave_interval_mult", "mult", 0.5), sm("rings_start", "add", 4))]
    write("podaz", sc("notatki-podaz", "Więcej ofiar daje walutę, ale nie życie; kolejka ogranicza stratę fal bez zmiany rytmu",
                      "life_length_s ±10%, wave_lost_share, decyzje/min i przerwy > 20 s (luki.py)", w, BOTS,
                      "perki-cheapest-16", S6))
    # 2. losowość ofiar
    for b in BOTS:
        w = [{"_etykieta": "baza"}, dict({"_etykieta": "jeden-typ"}, **MONO), boon("sterowanie-pod-styl", *STEER[b])]
        write("ofiary_" + b, sc("notatki-ofiary-" + b, "Losowość typu ofiary daje 50/50 przewagę sortowania (~+40% łupu/ofiarę); jeden typ ją zdejmuje, sterowanie daje ją stylom czystym",
                                "łup/ofiarę i rozrzut (CV) życia/Lat między seedami", w, [b], "perki-cheapest-16", S10))
    # 4. kryształy (polityka bota: które wkłada)
    for b in BOTS:
        eco = bot_json(b)["economy"]
        w = [{"_etykieta": "baza"}]
        for lab, ins in [("bez-krysztalow", []), ("tylko-kwarc", ["quartz"]), ("tylko-granat", ["garnet"]),
                         ("tylko-onyks", ["onyx"]), ("tylko-opal", ["opal"])]:
            e = copy.deepcopy(eco); e["insert"] = ins
            w.append({"_etykieta": lab, "bot.economy": e})
        write("krysztaly_" + b, sc("notatki-krysztaly-" + b, "Jeden rodzaj kryształu daje ≥ 90% wartości czterech",
                                   "life_length_s i łup/min wariant/baza parami", w, [b], "perki-cheapest-16", S6))
    # 7. awarie = utrata przepustowości Maszyn
    w = [{"_etykieta": "baza"}, boon("cykl-x1.5", sm("machine_cycle_mult", "mult", 1.5)),
         boon("cykl-x2", sm("machine_cycle_mult", "mult", 2.0)), boon("cykl-x3", sm("machine_cycle_mult", "mult", 3.0))]
    write("awarie", sc("notatki-awarie", "Maszyny mają zapas przepustowości – utrata 33–50% cyklu nie zmienia życia (awaria = irytacja, nie decyzja)",
                       "life_length_s i łup/min parami; wave_lost_share", w, BOTS, "perki-cheapest-16", S6))
    # 10. paczka
    for b in BOTS:
        sn = {"victims.progress_mult": 1.1}
        w = [{"_etykieta": "baza"}, dict({"_etykieta": "sniezka-1.1"}, **sn),
             dict({"_etykieta": "paczka-jeden-typ"}, **sn, **MONO, **e2(b)),
             dict({"_etykieta": "paczka-sterowanie", "characters/condemned.boon": STEER[b]}, **sn, **e2(b))]
        write("paczka_" + b, sc("notatki-paczka-" + b, "Paczka uproszczeń + śnieżka 1,1 zostawia ≥ 2 style w ±20% Lat i życia, bez dominacji",
                                "years_peak, life_length_s, won per styl; wariancja 50/50", w, [b],
                                ["perki-cheapest-16", "konto-pelne"], S6, max_ticks=108000))

if __name__ == "__main__" and len(sys.argv) == 1:
    main()

def awarie2():
    """Awaria = utrata przepustowości bez limitu statu (machine_cycle_mult max 1,5): work_time_s ×k na każdej Maszynie."""
    import re, glob
    wt = {}
    for p in glob.glob(os.path.join(ROOT, "data", "machines", "*.tres")):
        m = re.search(r"^work_time_s = ([0-9.]+)", open(p).read(), re.M)
        if m: wt[os.path.basename(p)[:-5]] = float(m.group(1))
    w = [{"_etykieta": "baza"}]
    for k in (2, 3):
        w.append(dict({"_etykieta": "czas-pracy-x%d" % k}, **{"machines/%s.work_time_s" % i: v * k for i, v in sorted(wt.items())}))
    write("awarie2", sc("notatki-awarie2", "Maszyny mają zapas przepustowości – awaria ×2–3 czasu pracy kosztuje mniej niż 15% życia",
                        "life_length_s i łup/min parami; wave_lost_share", w, BOTS, "perki-cheapest-16", S6))

if __name__ == "__main__" and "--awarie2" in sys.argv:
    awarie2()

TRZY = {"victims/heavy.blood": 10, "victims/heavy.souls": 10, "victims/light.blood": 10, "victims/light.souls": 10}
SCHEM0 = {"schematics.cost.tier2.sand_s": 0, "schematics.cost.tier2_series.sand_s": 0, "schematics.cost.tier3.sand_s": 0}

def paczka2():
    """Paczka zweryfikowana po pierwszym przebiegu: E2 (P-110) z jednym kryształem (Kwarc), 3 typy ofiar
    (Krew-only, Dusze-only, mieszany 10/10 + Niewinny), schematy bez piasku (P-110), śnieżka 1,1 vs 1,25."""
    for b in BOTS:
        p = e2(b)
        p["bot.economy"] = dict(p["bot.economy"], insert=["quartz"])
        base = dict(TRZY, **SCHEM0, **p)
        w = [{"_etykieta": "baza"},
             dict({"_etykieta": "P2-sniezka-1.25"}, **base),
             dict({"_etykieta": "P2-sniezka-1.1", "victims.progress_mult": 1.1}, **base),
             dict({"_etykieta": "P2-sniezka-1.0", "victims.progress_mult": 1.0}, **base),
             dict({"_etykieta": "P2-sniezka-1.1-czas3+3", "victims.progress_mult": 1.1, "counter.hour_vial_limit": 3,
                   "counter.soul_wick_limit": 3}, **base)]
        write("paczka2_" + b, sc("notatki-paczka2-" + b, "Paczka P2 zostawia ≥ 2 style w ±25% Lat i życia; śnieżka 1,1 zbija rozrzut 50/50",
                                 "years_peak, life_length_s, won per styl; CV życia 50/50", w, [b],
                                 ["perki-cheapest-16", "konto-pelne"], S6, max_ticks=108000))

if __name__ == "__main__" and "--paczka2" in sys.argv:
    paczka2()

def paczka3():
    """Weryfikacja hamulca 50/50 w paczce P2c (P2 + śnieżka 1,1 + czas 3+3): jeden typ ofiary (bez sortowania)
    albo Naznaczeni o połowę rzadziej (Lata nie skalują się tak mocno z przepustowością)."""
    for b in BOTS:
        p = e2(b); p["bot.economy"] = dict(p["bot.economy"], insert=["quartz"])
        base = dict(TRZY, **SCHEM0, **p, **{"victims.progress_mult": 1.1, "counter.hour_vial_limit": 3, "counter.soul_wick_limit": 3})
        w = [{"_etykieta": "baza"}, dict({"_etykieta": "P2c"}, **base),
             dict({"_etykieta": "P3-jeden-typ"}, **dict(base, **MONO)),
             dict({"_etykieta": "P3-naznaczeni-pol", "victims.marked_base_pct": 0.5, "victims.marked_pity_pp": 0.125}, **base)]
        write("paczka3_" + b, sc("notatki-paczka3-" + b, "Hamulec 50/50 w P2c sprowadza Lata 50/50 do ≤ 1,25× stylu czystego bez straty krwawego/dusznego > 10%",
                                 "years_peak 50/50 / max(krwawy, duszny) ≤ 1,25", w, [b], ["perki-cheapest-16"], S6, max_ticks=108000))

if __name__ == "__main__" and "--paczka3" in sys.argv:
    paczka3()
