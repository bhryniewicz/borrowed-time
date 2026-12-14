#!/usr/bin/env python3
"""Uproszczenie (autor 22.11.2026): uzycie mechanik, rytm decyzji i przeplywy zasobow z dziennikow JSONL.

Wejscie: katalog `zdarzenia/` z przebiegu `sim_run.py --zachowaj-dzienniki` (scenariusz uproszczenie/uzycie_baza).
Zdarzenie `sim_avail` (wlaczone akcje co krok bota) jest tylko w kopii z latka BT_AVAIL – bez niego sekcja
dostepnosci jest pusta. Wyjscie: JSON (agregaty po bocie i fazie) na stdout albo do pliku `--out`.

Uzycie: python3 tools/sim/uproszczenie/analiza.py <katalog_zdarzen> [--out wynik.json]
"""
import argparse
import collections
import glob
import json
import os
import re

TICK_S = 0.05
EARLY_S = 600.0  # pierwsze 10 min
IDLE_S = 20.0    # „nie ma co robic”
BURST_WIN_S = 10.0
BURST_N = 5      # ≥ 5 decyzji w 10 s = „za duzo naraz”

# Akcje oczywiste / mechaniczne (nie licza sie jako decyzja): ofiara na Maszyne, ceremonia Koperty, ekrany.
OBVIOUS = {"place_victim", "reveal_all", "reveal_card", "tear_envelope", "take_envelope", "dismiss_speech",
           "close_screen", "helper_assign", "alembic_collect", "begin_life", "noop", "continue_scene",
           "continue_end", "continue_unlock", "continue_run", "resume", "tutorial_next", "skip_tutorial"}
# Decyzje zakupowe (wydatek waluty/piasku albo wybor oferty).
PURCHASE = {"buy_counter", "buy_envelope", "buy_upgrade", "buy_schematic", "build_machine", "build_room", "buy_hook",
            "choir_buy_seat", "alembic_buy_cauldron", "reroll_envelope", "reroll_offer", "sacrifice", "pay_tribute",
            "pick_offer", "trough_deepen"}
# Opcje zakupu w `sim_avail` zawsze wlaczone (nie oznaczaja „jest co kupic”): Lombard (6 czesci ciala) i Kredyt (0).
ALWAYS_ON = {"sacrifice", "buy_counter:credit_hour"}
# Opcje placone piaskiem albo Latami (zawsze „stac”, bo piasek = zycie) – poza „opcjami za walute”.
SAND_OR_YEARS = {"build_machine", "buy_envelope:black", "survivor_recruit", "choir_recruit", "buy_counter:seal",
                 "buy_counter:break_shackle", "buy_counter:last_chance", "reroll_offer", "use_last_chance"}
CURRENCY_BASE = {"alembic_buy_cauldron", "build_room", "buy_counter", "buy_envelope", "buy_hook", "buy_schematic",
                 "buy_upgrade", "choir_buy_seat", "pay_tribute"}


def is_currency_opt(k):
    if k in ALWAYS_ON or k in SAND_OR_YEARS or k.endswith(":free"):
        return False
    return k.split(":")[0] in CURRENCY_BASE


def akey(p):
    i = p.get("id", "")
    pr = p.get("params", {}) or {}
    if i == "buy_counter":
        return "buy_counter:" + str(pr.get("item", ""))
    if i == "buy_envelope":
        return "buy_envelope:" + str(pr.get("envelope", "")) + (":free" if pr.get("free") else "")
    if i == "pay_tribute":
        return "pay_tribute:" + str(pr.get("currency", "")) + (":overpay" if pr.get("overpay") else "")
    if i.startswith("survivor_"):
        return i + (":" + str(pr.get("class")) if pr.get("class") else "")
    return i


def src_norm(s):
    s = str(s or "")
    if s.startswith("counter:") or s.startswith("room:"):
        return s
    return s.split(":")[0]


def parse_name(path):
    b = os.path.basename(path)
    m = re.match(r"(.*)__condemned__(.+?)__s(\d+)", b)
    var = m.group(1) if m else b
    acc = re.search(r"meta=([A-Za-z0-9-]+)", var)
    return {"variant": var, "account": acc.group(1) if acc else var, "bot": m.group(2) if m else "?",
            "seed": int(m.group(3)) if m else 0}


def fifo_hold(flows):
    """flows: [(t_s, delta)] jednej waluty -> lista (czas trzymania s, ilosc) dla wydanych jednostek (FIFO)."""
    q = collections.deque()
    out = []
    for t, d in flows:
        if d > 0:
            q.append([t, d])
        elif d < 0:
            need = -d
            while need > 1e-9 and q:
                t0, a = q[0]
                take = min(a, need)
                out.append((t - t0, take))
                need -= take
                q[0][1] -= take
                if q[0][1] <= 1e-9:
                    q.popleft()
    return out


def wq(pairs, p):
    """Kwantyl wazony: pairs [(wartosc, waga)]."""
    pairs = sorted(pairs)
    tot = sum(w for _, w in pairs)
    if tot <= 0:
        return None
    acc = 0.0
    for v, w in pairs:
        acc += w
        if acc >= p * tot:
            return v
    return pairs[-1][0]


def life_stats(path):
    info = parse_name(path)
    ev = [json.loads(l) for l in open(path) if l.strip()]
    last = max(x.get("life", 0) for x in ev)
    ev = [e for e in ev if e.get("life", 0) == last]
    end_t = max(e["t"] for e in ev)
    life_s = end_t * TICK_S
    for e in ev:
        if e["e"] == "life_settled":
            life_s = float(e["p"].get("seconds", life_s))
    r = dict(info, life_s=life_s, end_s=end_t * TICK_S)
    acts = collections.Counter()
    acts_early = collections.Counter()
    dec_t = []      # czasy decyzji (nie oczywistych)
    pur_t = []      # czasy decyzji zakupowych
    kinds_at = []   # (t, system) do „za duzo naraz”
    spend = collections.defaultdict(collections.Counter)   # waluta -> zrodlo -> ilosc
    gain = collections.defaultdict(collections.Counter)
    flows = collections.defaultdict(list)
    sand_add = collections.Counter()
    sand_rem = collections.Counter()
    years_src = collections.Counter()
    prompts = collections.Counter()
    avail = []      # (t_s, set opcji zakupu)
    avail_ids = collections.Counter()
    other = collections.Counter()
    for e in ev:
        n, p, t = e["e"], e.get("p", {}), e["t"] * TICK_S
        if n == "action" and p.get("ok"):
            k = akey(p)
            acts[k] += 1
            if t < EARLY_S:
                acts_early[k] += 1
            if p.get("id") not in OBVIOUS:
                dec_t.append(t)
                kinds_at.append((t, p.get("id")))
            if p.get("id") in PURCHASE:
                pur_t.append(t)
        elif n == "currency_changed":
            d = float(p.get("delta", 0))
            c = str(p.get("currency"))
            s = src_norm(p.get("source"))
            (gain if d > 0 else spend)[c][s] += abs(d)
            flows[c].append((t, d))
        elif n == "sand_added":
            sand_add[src_norm(p.get("source"))] += float(p.get("amount_s", 0))
        elif n == "sand_removed":
            sand_rem[src_norm(p.get("source"))] += float(p.get("amount_s", 0))
        elif n == "years_changed":
            if float(p.get("delta", 0)) > 0:
                years_src[src_norm(p.get("source"))] += float(p["delta"])
        elif n == "sim_avail":
            opts = set()
            for k2 in p.get("n", {}):
                base = k2.split(":")[0]
                if base in PURCHASE or base in ("survivor_choir", "survivor_alembic", "survivor_recruit",
                                                "play_card", "insert_crystal", "use_key", "trophy_hang",
                                                "trophy_burn", "pick_shackle", "use_last_chance"):
                    opts.add(k2)
                    avail_ids[k2] += 1
            avail.append((t, opts))
        elif n in ("tribute_demanded", "survivor_appeared", "schematic_offer_shown", "fine_print_offered",
                   "demon_offer_shown", "trophy_added", "shackle_offered", "shackles_offered"):
            prompts[n] += 1
        elif n in ("crystal_gained", "crystal_spent", "crystal_inserted", "crystal_destroyed", "trophy_hung",
                   "trophy_burnt", "trophy_added", "card_revealed", "card_applied", "card_to_hand", "card_played",
                   "helper_hired", "helper_recruited", "choir_joined", "survivor_decided", "ring_forged",
                   "chute_upgraded", "machine_built", "upgrade_installed", "envelope_bought"):
            other[n] += 1
            if n == "crystal_gained":
                other["crystal_gained_src:" + src_norm(p.get("source"))] += int(p.get("count", 1))
            if n == "card_applied":
                other["card_kind:" + str(p.get("kind"))] += 1
    r["acts"] = dict(acts)
    r["acts_early"] = dict(acts_early)
    r["spend"] = {c: dict(v) for c, v in spend.items()}
    r["gain"] = {c: dict(v) for c, v in gain.items()}
    r["sand_add"] = dict(sand_add)
    r["sand_rem"] = dict(sand_rem)
    r["years_src"] = dict(years_src)
    r["prompts"] = dict(prompts)
    r["other"] = dict(other)
    r["avail_ids"] = {k: v / max(1, len(avail)) for k, v in avail_ids.items()}
    # trzymanie walut (FIFO)
    hold = {}
    for c, fl in flows.items():
        h = fifo_hold(fl)
        if h:
            hold[c] = {"med": wq(h, 0.5), "q25": wq(h, 0.25), "q75": wq(h, 0.75),
                       "share_le10": sum(a for d, a in h if d <= 10) / sum(a for _, a in h),
                       "gained": sum(d for _, d in fl if d > 0), "spent": -sum(d for _, d in fl if d < 0)}
    r["hold"] = hold

    # rytm
    def rhythm(lo, hi):
        hi = min(hi, r["end_s"])
        dur = max(1e-9, hi - lo)
        ds = [t for t in dec_t if lo <= t < hi]
        ps = sorted(set(t for t in pur_t if lo <= t < hi))
        moments = sorted(set(ds))
        gaps = []
        prev = lo
        for t in ps:
            gaps.append(t - prev)
            prev = t
        gaps.append(hi - prev)
        idle = sum(g for g in gaps if g > IDLE_S)
        # okna 10 s z ≥ BURST_N decyzji
        burst = 0
        wins = 0
        t0 = lo
        while t0 + BURST_WIN_S <= hi:
            k = sum(1 for t in ds if t0 <= t < t0 + BURST_WIN_S)
            wins += 1
            if k >= BURST_N:
                burst += 1
            t0 += BURST_WIN_S
        # dostepnosc: najdluzsze ciagi krokow bez zadnej opcji zakupu (bez ALWAYS_ON)
        av = [(t, {k for k in o if is_currency_opt(k)}) for t, o in avail if lo <= t < hi]
        no_opt = 0.0
        runs = []
        cur = 0.0
        last_t = None
        for t, o in av:
            step = (t - last_t) if last_t is not None else 1.0
            last_t = t
            if not o:
                cur += step
            else:
                if cur > 0:
                    runs.append(cur)
                cur = 0.0
        if cur > 0:
            runs.append(cur)
        no_opt = sum(runs)
        nopts = sorted(len(o) for _, o in av)
        return {"dur_s": dur, "dec_per_min": 60 * len(ds) / dur, "moments_per_min": 60 * len(moments) / dur,
                "purchases_per_min": 60 * sum(1 for t in pur_t if lo <= t < hi) / dur,
                "purchase_moments_per_min": 60 * len(ps) / dur,
                "gaps": gaps, "idle_share": idle / dur, "idle_gaps_n": sum(1 for g in gaps if g > IDLE_S),
                "burst_share": burst / wins if wins else None,
                "noopt_share": (no_opt / dur) if av else None,
                "noopt_runs_gt20": sum(1 for x in runs if x > IDLE_S) if av else None,
                "noopt_share_gt20": (sum(x for x in runs if x > IDLE_S) / dur) if av else None,
                "opts_med": nopts[len(nopts) // 2] if nopts else None}
    r["rh_early"] = rhythm(0.0, EARLY_S)
    r["rh_late"] = rhythm(EARLY_S, 1e9) if r["end_s"] > EARLY_S + 30 else None
    r["rh_all"] = rhythm(0.0, 1e9)
    return r


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("dir")
    ap.add_argument("--out")
    a = ap.parse_args()
    files = sorted(glob.glob(os.path.join(a.dir, "*.jsonl")))
    lives = [life_stats(f) for f in files]
    js = json.dumps(lives, ensure_ascii=False)
    if a.out:
        open(a.out, "w").write(js)
    else:
        print(js)


if __name__ == "__main__":
    main()
