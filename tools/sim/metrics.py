"""Rejestr metryk Analityka – liczone wyłącznie z dziennika zdarzeń (JSONL) i summary runnera.

Żadnego modelu zasad gry: metryka tylko czyta to, co gra zapisała.
Python 3.9 (bez `match`, bez `X | Y` w typach).

Format linii dziennika (docs/mechaniki/symulacja.md §3):
    {"t": tick, "sand": sand_ticks, "life": n, "seed": s, "e": nazwa, "p": payload}

Nowa metryka = funkcja + wpis w LIFE_METRICS / SESSION_METRICS + wiersz w skillu `symulacja`
(tabela „Metryki”) + kontrola w sim/KATALOG.md. Nazwy po angielsku, stałe od M0 do M13.
"""

import json
import statistics
from typing import Callable, Dict, List, Optional


# ---------------------------------------------------------------- dziennik

def read_log(path: str) -> List[dict]:
    """Czyta JSONL; pusta linia = pomijana, zła linia = wyjątek (dziennik musi być poprawny)."""
    events = []
    with open(path, "r", encoding="utf-8") as fh:
        for n, line in enumerate(fh, 1):
            line = line.strip()
            if not line:
                continue
            try:
                events.append(json.loads(line))
            except ValueError as exc:
                raise ValueError("%s:%d – zła linia JSONL (%s)" % (path, n, exc))
    return events


def split_by_life(events: List[dict]) -> Dict[int, List[dict]]:
    """Grupuje zdarzenia po polu `life` (numer życia z Run.life_index)."""
    out = {}  # type: Dict[int, List[dict]]
    for ev in events:
        out.setdefault(int(ev.get("life", 0)), []).append(ev)
    return out


def _settled(life_events: List[dict]) -> Optional[dict]:
    for ev in life_events:
        if ev.get("e") == "life_settled":
            return ev.get("p", {})
    return None


# ---------------------------------------------------------------- metryki na życie
# sygnatura: f(life_events, life_summary) -> float | None   (None = brak danych)

def life_length_ticks(life_events: List[dict], life_summary: dict) -> Optional[float]:
    """Długość życia w tickach – z `life_settled.ticks` (dziennik), awaryjnie z summary."""
    p = _settled(life_events)
    if p is not None and "ticks" in p:
        return float(p["ticks"])
    if "ticks" in life_summary:
        return float(life_summary["ticks"])
    return None


def life_length_s(life_events: List[dict], life_summary: dict) -> Optional[float]:
    """Długość życia w sekundach gry (`life_settled.seconds`). Znacząca od M1 (Klepsydra)."""
    p = _settled(life_events)
    if p is not None and "seconds" in p:
        return float(p["seconds"])
    if "seconds" in life_summary:
        return float(life_summary["seconds"])
    return None


def events_total(life_events: List[dict], life_summary: dict) -> Optional[float]:
    """Liczba zdarzeń w dzienniku dla tego życia."""
    return float(len(life_events))


def actions_rejected(life_events: List[dict], life_summary: dict) -> Optional[float]:
    """Odrzucone decyzje bota (`action.ok == false`). Wymaganie 5: ma być 0."""
    return float(sum(1 for ev in life_events
                     if ev.get("e") == "action" and not ev.get("p", {}).get("ok", True)))


# ---------------------------------------------------------------- M1: Klepsydra
# Zdarzenia: docs/mechaniki/API.md §3 (life_started.start_sand_s, life_ended.life_time_s, sand_changed,
# sand_added/removed, pause_changed, alarm_started/ended, sand_out). Czas gry: tick × tick_seconds
# z `life_started.p.tick_seconds`.

def _tick_s(life_events: List[dict]) -> float:
    for ev in life_events:
        if ev.get("e") == "life_started":
            return float(ev.get("p", {}).get("tick_seconds", 0.05))
    return 0.05


def _end_tick(life_events: List[dict]) -> int:
    for ev in life_events:
        if ev.get("e") in ("life_ended", "life_settled"):
            return int(ev.get("t", 0))
    return int(life_events[-1].get("t", 0)) if life_events else 0


def _intervals(life_events: List[dict], on_name: str, off_name: str, flag=None) -> List[tuple]:
    """Przedziały [t_on, t_off) w tickach; niezamknięty kończy się na końcu życia.
    `flag` – nazwa pola bool w payloadzie jednego zdarzenia (pause_changed.paused)."""
    out, start = [], None
    for ev in life_events:
        name, p = ev.get("e"), ev.get("p", {})
        if flag is not None:
            if name != on_name:
                continue
            on = bool(p.get(flag))
        elif name == on_name:
            on = True
        elif name == off_name:
            on = False
        else:
            continue
        t = int(ev.get("t", 0))
        if on and start is None:
            start = t
        elif not on and start is not None:
            out.append((start, t))
            start = None
    if start is not None:
        out.append((start, _end_tick(life_events)))
    return out


def life_time_s(life_events: List[dict], life_summary: dict) -> Optional[float]:
    """Czas życia bez pauz (`life_ended.life_time_s`, M1)."""
    for ev in life_events:
        if ev.get("e") == "life_ended" and "life_time_s" in ev.get("p", {}):
            return float(ev["p"]["life_time_s"])
    v = life_summary.get("life_time_s")
    return None if v is None else float(v)


def start_sand_s(life_events: List[dict], life_summary: dict) -> Optional[float]:
    """Piasek startowy po statach i nadpisaniach (`life_started.start_sand_s`)."""
    for ev in life_events:
        if ev.get("e") == "life_started" and "start_sand_s" in ev.get("p", {}):
            return float(ev["p"]["start_sand_s"])
    return None


def life_vs_start_sand_s(life_events: List[dict], life_summary: dict) -> Optional[float]:
    """life_time_s − start_sand_s. Bot, który nie rusza piasku: 0 ± 1 tick (próg M1: ± 1 s)."""
    a, b = life_time_s(life_events, life_summary), start_sand_s(life_events, life_summary)
    return None if a is None or b is None else round(a - b, 3)


def pause_total_s(life_events: List[dict], life_summary: dict) -> Optional[float]:
    """Suma pauz (`pause_changed.paused` true → false) w sekundach gry."""
    ts = _tick_s(life_events)
    return round(sum(b - a for a, b in _intervals(life_events, "pause_changed", "", flag="paused")) * ts, 3)


def alarm_count(life_events: List[dict], life_summary: dict) -> Optional[float]:
    """Liczba wejść w alarm (`alarm_started`)."""
    return float(sum(1 for ev in life_events if ev.get("e") == "alarm_started"))


def alarm_time_s(life_events: List[dict], life_summary: dict) -> Optional[float]:
    """Czas w alarmie: `alarm_started` → `alarm_ended` albo koniec życia (sekundy gry, z pauzami)."""
    ts = _tick_s(life_events)
    return round(sum(b - a for a, b in _intervals(life_events, "alarm_started", "alarm_ended")) * ts, 3)


def alarm_before_sand_out(life_events: List[dict], life_summary: dict) -> Optional[float]:
    """1 – przed pierwszym `sand_out` był `alarm_started`; 0 – nie było; None – życie bez `sand_out`."""
    seen = False
    for ev in life_events:
        if ev.get("e") == "alarm_started":
            seen = True
        elif ev.get("e") == "sand_out":
            return 1.0 if seen else 0.0
    return None


def sand_changed_per_s(life_events: List[dict], life_summary: dict) -> Optional[float]:
    """`sand_changed {reason: flow}` na sekundę płynącego piasku (cel: `tick_display_hz` = 4)."""
    n = sum(1 for ev in life_events
            if ev.get("e") == "sand_changed" and ev.get("p", {}).get("reason") == "flow")
    lt = life_time_s(life_events, life_summary)
    return round(n / lt, 3) if lt else None


def _by_source(life_events: List[dict], name: str) -> Dict[str, float]:
    out = {"total": 0.0}  # type: Dict[str, float]
    for ev in life_events:
        if ev.get("e") != name:
            continue
        p = ev.get("p", {})
        src = str(p.get("source", "?"))
        amt = float(p.get("amount_s", 0.0))
        out[src] = round(out.get(src, 0.0) + amt, 3)
        out["total"] = round(out["total"] + amt, 3)
    return out


def sand_added_by_source(life_events: List[dict], life_summary: dict) -> Dict[str, float]:
    """Piasek dodany wg źródła (`sand_added.source`, `amount_s`) + `total`. Metryka słownikowa
    → kolumny `sand_added_by_source.<źródło>`."""
    return _by_source(life_events, "sand_added")


def sand_removed_by_source(life_events: List[dict], life_summary: dict) -> Dict[str, float]:
    """Piasek zabrany wg źródła (`sand_removed.source`, faktycznie zabrane `amount_s`) + `total`."""
    return _by_source(life_events, "sand_removed")


RESCUE_SOURCES = ("perk:borrowed_minute", "last_chance")


# M4: jednorazowe zakupy czasu (Upust, Kaplica) – osobna metryka bez nich (dochód „w tempie” vs zakup paczki czasu)
PURCHASE_SOURCES = ("counter:discount", "sacrifice")


def sand_net_rate_60s_flow(life_events: List[dict], life_summary: dict) -> Optional[float]:
    """Jak `sand_net_rate_60s`, ale bez zakupów jednorazowych (Upust, Kaplica): dochód piasku w tempie (zabójstwa,
    perki, Kwarc, Okup) vs odpływ. ≥ 0 = alarm „nieskończone życie” bez Lady; paczki czasu z Lady mierzy stres
    Upustu (`m4/m4_upust_stres`: życie do `max_ticks`)."""
    return sand_net_rate_60s(life_events, life_summary, RESCUE_SOURCES + PURCHASE_SOURCES)


def sand_net_rate_60s(life_events: List[dict], life_summary: dict, skip=RESCUE_SOURCES) -> Optional[float]:
    """Najwyższa zmiana piasku w oknie 60 s gry bez pauzy, w s/s: (piasek(t+60) − piasek(t)) / 60.
    Sam odpływ = −rate (−1,0). ≥ 0 = dochód piasku ≥ odpływ przez 60 s → alarm „nieskończone życie”.
    None – życie krótsze niż 60 s albo każde okno zawiera pauzę."""
    ts = _tick_s(life_events)
    w = int(round(60.0 / ts))
    # próbki od `life_started` – wcześniejsze (`effect_added` perków przy t = 0) mają jeszcze piasek 0 (M3)
    # Ratunki jednorazowe (Borrowed Minute, od M9 Ostatnia Szansa) odjęte od piasku – to nie jest dochód w tempie.
    k0 = next((i for i, ev in enumerate(life_events) if ev.get("e") == "life_started"), 0)
    samples, rescued = [], 0
    for ev in life_events[k0:]:
        if ev.get("e") == "sand_added" and str(ev.get("p", {}).get("source", "")) in skip:
            rescued += int(round(float(ev["p"].get("amount_s", 0.0)) / ts))
        if "sand" in ev:
            samples.append((int(ev.get("t", 0)), int(ev.get("sand", 0)) - rescued))
    if not samples:
        return None
    pauses = _intervals(life_events, "pause_changed", "", flag="paused")
    best = None
    j = 0
    for i, (t0, s0) in enumerate(samples):
        while j < len(samples) and samples[j][0] < t0 + w:
            j += 1
        if j >= len(samples):
            break
        t1, s1 = samples[j]
        if t1 - t0 > w + int(round(1.0 / ts)):  # brak próbki blisko końca okna
            continue
        if any(a < t1 and b > t0 for a, b in pauses):
            continue
        rate = (s1 - s0) * ts / ((t1 - t0) * ts)
        best = rate if best is None else max(best, rate)
    return None if best is None else round(best, 3)


# ---------------------------------------------------------------- M2: Posadzka, Maszyny, Zsyp
# Zdarzenia: API.md §3 (machine_*, victim_*, trial_resolved, wave_fell, chute_full/drained, streak_changed,
# currency_changed, survivor_appeared). Summary życia (life_settled): kills, spared, blood_total, souls_total,
# machines_built, streak_max, survivors, trophies, scales.

def _summary_num(key):
    def f(life_events, life_summary):
        p = _settled(life_events) or {}
        v = p.get(key, life_summary.get(key))
        return None if v is None else float(v)
    f.__doc__ = "Pole `%s` z `life_settled` (summary runnera)." % key
    return f


def _outcomes(life_events):
    return [ev.get("p", {}) for ev in life_events if ev.get("e") in ("victim_died", "victim_spared")]


def _per_min(value, life_events, life_summary):
    lt = life_time_s(life_events, life_summary)
    return None if value is None or not lt else round(float(value) * 60.0 / lt, 3)


def blood_share(life_events, life_summary):
    """Krew / (Krew + Dusze) zarobione w życiu (Waga; krwawy ≥ 0,65, duszny ≤ 0,35). None – nic nie zarobił."""
    b, s = _summary_num("blood_total")(life_events, life_summary), _summary_num("souls_total")(life_events, life_summary)
    if b is None or s is None or b + s == 0:
        return None
    return round(b / (b + s), 3)


def blood_per_min(life_events, life_summary):
    return _per_min(_summary_num("blood_total")(life_events, life_summary), life_events, life_summary)


def souls_per_min(life_events, life_summary):
    return _per_min(_summary_num("souls_total")(life_events, life_summary), life_events, life_summary)


def loot_total(life_events, life_summary):
    """Krew + Dusze zarobione w życiu (mianownik puli udziału Krwi)."""
    b, s = _summary_num("blood_total")(life_events, life_summary), _summary_num("souls_total")(life_events, life_summary)
    return None if b is None or s is None else b + s


def loot_per_min(life_events, life_summary):
    """(Krew + Dusze) na minutę – łączny łup bez wag walut (do M4 nie ma przelicznika)."""
    b, s = _summary_num("blood_total")(life_events, life_summary), _summary_num("souls_total")(life_events, life_summary)
    return None if b is None or s is None else _per_min(b + s, life_events, life_summary)


def currency_by_source(life_events, life_summary):
    """Przychód walut wg `currency.source` (`currency_changed.delta > 0`), np. `blood.machine`, `souls.choir`."""
    out = {}
    for ev in life_events:
        if ev.get("e") != "currency_changed":
            continue
        p = ev.get("p", {})
        if float(p.get("delta", 0)) <= 0:
            continue
        k = "%s.%s" % (p.get("currency", "?"), p.get("source", "?"))
        out[k] = out.get(k, 0.0) + float(p["delta"])
    return out


def loot_by_family(life_events, life_summary):
    """Łup (Krew + Dusze wypłacone w `victim_died.blood` / `victim_spared.souls`) wg rodziny Maszyny + udziały
    `share_<rodzina>` (alarm rodziny > 60% u bota zestrojonego – od M13; M2: punkt odniesienia)."""
    fam = {}
    for p in _outcomes(life_events):
        v = float(p.get("blood", 0) or 0) + float(p.get("souls", 0) or 0)
        f = str(p.get("family", "?"))
        fam[f] = fam.get(f, 0.0) + v
    tot = sum(fam.values())
    out = dict(fam)
    for f, v in fam.items():
        out["share_" + f] = round(v / tot, 3) if tot else 0.0
    return out


def victims_processed(life_events, life_summary):
    """Ofiary położone na Maszynach (`victim_placed`)."""
    return float(sum(1 for ev in life_events if ev.get("e") == "victim_placed"))


def victims_per_min(life_events, life_summary):
    return _per_min(victims_processed(life_events, life_summary), life_events, life_summary)


def victims_arrived(life_events, life_summary):
    """Ofiary, które stanęły przy pierścieniu (`victim_arrived`) – podaż Zsypu."""
    return float(sum(1 for ev in life_events if ev.get("e") == "victim_arrived"))


def wrong_currency_count(life_events, life_summary):
    """Rozstrzygnięcia „nic” (`reason: wrong_currency`: Zatwardziały ocalony, Skruszony zabity)."""
    return float(sum(1 for p in _outcomes(life_events) if p.get("reason") == "wrong_currency"))


def wrong_currency_share(life_events, life_summary):
    """wrong_currency_count / wszystkie rozstrzygnięcia (próg krwawego: > 0,10 = bot źle gra; `nothing_rate`)."""
    out = _outcomes(life_events)
    return round(wrong_currency_count(life_events, life_summary) / len(out), 3) if out else None


def trial_count(life_events, life_summary):
    return float(sum(1 for ev in life_events if ev.get("e") == "trial_resolved"))


def trial_survived(life_events, life_summary):
    return float(sum(1 for ev in life_events if ev.get("e") == "trial_resolved" and ev.get("p", {}).get("survived")))


def trial_p_sum(life_events, life_summary):
    """Σ `trial_resolved.p_survive` – do puli: częstość vs szansa z kodu (= preview w UI, F9)."""
    return round(sum(float(ev.get("p", {}).get("p_survive", 0)) for ev in life_events
                     if ev.get("e") == "trial_resolved"), 4)


def trial_survive_rate(life_events, life_summary):
    n = trial_count(life_events, life_summary)
    return round(trial_survived(life_events, life_summary) / n, 3) if n else None


def trial_p_mean(life_events, life_summary):
    n = trial_count(life_events, life_summary)
    return round(trial_p_sum(life_events, life_summary) / n, 4) if n else None


def sin_match_rate(life_events, life_summary):
    """Udział położeń z dopasowanym Grzechem (`victim_placed.sin_match`). Alarm 05 §7: < 10% lub > 60%."""
    pl = [ev.get("p", {}) for ev in life_events if ev.get("e") == "victim_placed"]
    return round(sum(1 for p in pl if p.get("sin_match")) / len(pl), 3) if pl else None


def weight_count(life_events, life_summary):
    """Ciężary przybyłych ofiar (`victim_arrived.weight`) – do puli: rozkład vs `weight_share` ± 2 pp."""
    out = {}
    for ev in life_events:
        if ev.get("e") == "victim_arrived":
            w = str(ev.get("p", {}).get("weight", "?"))
            out[w] = out.get(w, 0.0) + 1.0
    return out


def machines_built_by_def(life_events, life_summary):
    """Zbudowane Maszyny wg definicji (`machine_built`, bez startowej `free`)."""
    out = {}
    for ev in life_events:
        p = ev.get("p", {})
        if ev.get("e") == "machine_built" and not p.get("free"):
            d = str(p.get("def", "?"))
            out[d] = out.get(d, 0.0) + 1.0
    return out


def _machine_states(life_events):
    """{id instancji: (def, [(tick_od, tick_do, stan)])} – od `machine_built` (stan idle) do rozbiórki/końca."""
    end = _end_tick(life_events)
    cur, out = {}, {}
    for ev in life_events:
        name, p, t = ev.get("e"), ev.get("p", {}), int(ev.get("t", 0))
        if name == "machine_built":
            cur[p["machine"]] = (t, "idle", str(p.get("def", "?")))
            out.setdefault(p["machine"], (str(p.get("def", "?")), []))
        elif name == "machine_state_changed" and p.get("machine") in cur:
            t0, st, d = cur[p["machine"]]
            out[p["machine"]][1].append((t0, t, st))
            cur[p["machine"]] = (t, str(p.get("state")), d)
        elif name == "machine_dismantled" and p.get("machine") in cur:
            t0, st, d = cur.pop(p["machine"])
            out[p["machine"]][1].append((t0, t, st))
    for mid, (t0, st, d) in cur.items():
        out[mid][1].append((t0, end, st))
    return out


def idle_share(life_events, life_summary):
    """Czas Maszyn w stanie `idle` / czas istnienia Maszyn (wszystkie instancje). Alarm 03 §7: > 0,50."""
    tot = idle = 0
    for _d, spans in _machine_states(life_events).values():
        for a, b, st in spans:
            tot += b - a
            if st == "idle":
                idle += b - a
    return round(idle / tot, 3) if tot else None


def income_per_machine_min(life_events, life_summary):
    """Łup (Krew + Dusze) na minutę istnienia Maszyny wg definicji – `income_per_slot_per_min` (tier I: 1 Gniazdo)."""
    ts = _tick_s(life_events)
    alive = {}
    for _mid, (d, spans) in _machine_states(life_events).items():
        alive[d] = alive.get(d, 0) + sum(b - a for a, b, _s in spans)
    loot = {}
    for p in _outcomes(life_events):
        d = str(p.get("def", "?"))
        loot[d] = loot.get(d, 0.0) + float(p.get("blood", 0) or 0) + float(p.get("souls", 0) or 0)
    return {d: round(loot.get(d, 0.0) * 60.0 / (t * ts), 2) for d, t in alive.items() if t > 0}


def chute_full_s(life_events, life_summary):
    """Czas z pełną posadzką (rynna niepusta): Σ `chute_drained.waited_s` + otwarty `chute_full` do końca życia."""
    ts = _tick_s(life_events)
    tot, open_t = 0.0, None
    for ev in life_events:
        if ev.get("e") == "chute_full":
            if open_t is None:
                open_t = int(ev.get("t", 0))
        elif ev.get("e") == "chute_drained":
            tot += float(ev.get("p", {}).get("waited_s", 0.0))
            open_t = None
    if open_t is not None:
        tot += (_end_tick(life_events) - open_t) * ts
    return round(tot, 3)


def chute_full_share(life_events, life_summary):
    """chute_full_s / długość życia. Alarm (M2 §11): > 0,25."""
    lt = life_length_s(life_events, life_summary)
    return round(chute_full_s(life_events, life_summary) / lt, 3) if lt else None


def waves_fallen(life_events, life_summary):
    return float(sum(1 for ev in life_events if ev.get("e") == "wave_fell" and not ev.get("p", {}).get("start")))


def victim_wait_s_mean(life_events, life_summary):
    """Średni czas ofiary przy pierścieniu przed położeniem (`victim_placed.waited_s`)."""
    w = [float(ev.get("p", {}).get("waited_s", 0)) for ev in life_events if ev.get("e") == "victim_placed"]
    return round(sum(w) / len(w), 2) if w else None


def streak_time_share(life_events, life_summary):
    """Udział czasu życia z Passą ≥ 2 (stopień `streak_changed.level`). 02 §7: Passa > 15 przez > 50% = snowball."""
    ts, end = _tick_s(life_events), _end_tick(life_events)
    lvl, t0, on = 0, 0, 0
    for ev in life_events:
        if ev.get("e") == "streak_changed":
            t = int(ev.get("t", 0))
            if lvl >= 2:
                on += t - t0
            lvl, t0 = int(ev.get("p", {}).get("level", 0)), t
    if lvl >= 2:
        on += end - t0
    lt = life_length_s(life_events, life_summary)
    return round(on * ts / lt, 3) if lt else None


def _streak_levels_time(life_events):
    """[(stopień, ticki)] – czas życia na każdym stopniu Passy (z `streak_changed.level`)."""
    end = _end_tick(life_events)
    lvl, t0, out = 0, 0, {}
    for ev in life_events:
        if ev.get("e") == "streak_changed":
            t = int(ev.get("t", 0))
            out[lvl] = out.get(lvl, 0) + t - t0
            lvl, t0 = int(ev.get("p", {}).get("level", 0)), t
    out[lvl] = out.get(lvl, 0) + max(0, end - t0)
    return out


def streak_cap_share(life_events, life_summary):
    """Udział czasu życia z Passą na maksimum (`streak_changed.mult` ≥ 2,0 = ×2,0). Snowball (polecenie
    autora 2026-11-02): > 0,30. Maksimum z `mult`, nie z `level` – niezależne od `streak.max_level`."""
    ts, end = _tick_s(life_events), _end_tick(life_events)
    mult, t0, on = 1.0, 0, 0
    for ev in life_events:
        if ev.get("e") == "streak_changed":
            t = int(ev.get("t", 0))
            if mult >= 1.999:
                on += t - t0
            mult, t0 = float(ev.get("p", {}).get("mult", 1.0)), t
    if mult >= 1.999:
        on += end - t0
    lt = life_length_s(life_events, life_summary)
    return round(on * ts / lt, 3) if lt else None


def streak_level_mean_kill(life_events, life_summary):
    """Średni stopień Passy przy zabójstwie z Krwią (`victim_died.streak_level`, blood > 0)."""
    lv = [int(ev.get("p", {}).get("streak_level", 0)) for ev in life_events
          if ev.get("e") == "victim_died" and int(ev.get("p", {}).get("blood", 0) or 0) > 0]
    return round(sum(lv) / len(lv), 2) if lv else None


def streak_kill_ge2_share(life_events, life_summary):
    """Udział zabójstw z Krwią przy Passie ≥ 2 (premia ≥ +10%) – „Passa żyje” w typowej grze."""
    lv = [int(ev.get("p", {}).get("streak_level", 0)) for ev in life_events
          if ev.get("e") == "victim_died" and int(ev.get("p", {}).get("blood", 0) or 0) > 0]
    return round(sum(1 for x in lv if x >= 2) / len(lv), 3) if lv else None


def streak_breaks(life_events, life_summary):
    """Liczba wygaśnięć Passy (`streak_changed.reason = expired`) – Passa żyje = rośnie i pęka."""
    return float(sum(1 for ev in life_events if ev.get("e") == "streak_changed"
                     and ev.get("p", {}).get("reason") == "expired"))


def kill_bonus_s(life_events, life_summary):
    """Piasek z zabójstw (Σ `victim_died.kill_bonus_s`); limit 15 s / 60 s."""
    return round(sum(float(ev.get("p", {}).get("kill_bonus_s", 0) or 0) for ev in life_events
                     if ev.get("e") == "victim_died"), 3)


def kill_bonus_capped(life_events, life_summary):
    return float(sum(1 for ev in life_events if ev.get("e") == "kill_bonus_capped"))


def build_sand_s(life_events, life_summary):
    """Piasek wydany na budowę (`sand_removed.source = build`)."""
    return _by_source(life_events, "sand_removed").get("build", 0.0)


# ---------------------------------------------------------------- M3: Blizny i Drzewo Blizn
# Źródło: summary życia (`life_settled` = API.md §4.5) + `lives[].perks_bought` / `scars_left` z runnera.

def _len_list(key):
    def f(life_events, life_summary):
        v = life_summary.get(key)
        return float(len(v)) if isinstance(v, list) else None
    f.__doc__ = "Długość listy `%s` z summary życia." % key
    return f


def perks_after(life_events, life_summary):
    """Perki wyryte po rozliczeniu tego życia = `perks` (na starcie życia) + `perks_bought` (po nim).
    Tempo `perki/01` §9: po 5 życiach ≥ 3, po 10 ≥ 7."""
    a, b = life_summary.get("perks"), life_summary.get("perks_bought")
    if not isinstance(a, list) or not isinstance(b, list):
        return None
    return float(len(a) + len(b))


def bonus_share(life_events, life_summary):
    """`scars_bonus / scars_total` – alarm `mechaniki/00` §7: > 0,50 (premie dominują nad czasem)."""
    tot = life_summary.get("scars_total")
    if not tot:
        return None
    return round(float(life_summary.get("scars_bonus", 0) or 0) / float(tot), 3)


def scars_per_min(life_events, life_summary):
    """Blizny za życie / minuty życia (`scars_total / minutes`)."""
    m = float(life_summary.get("minutes", 0) or 0)
    return round(float(life_summary.get("scars_total", 0) or 0) / m, 3) if m else None


def rescues_per_life(life_events, life_summary):
    """Borrowed Minute: liczba `borrowed_minute_used` w życiu (kontrola, że perk działa)."""
    return float(sum(1 for ev in life_events if ev.get("e") == "borrowed_minute_used"))


def effect_triggers(life_events, life_summary):
    """Hooki perków: `effect_triggered` wg `source` (np. `perk:turned_glass`) + `total`."""
    out = {}  # type: Dict[str, float]
    for ev in life_events:
        if ev.get("e") == "effect_triggered":
            s = str(ev.get("p", {}).get("source", "?")).replace("perk:", "")
            out[s] = out.get(s, 0.0) + 1.0
    out["total"] = sum(v for k, v in out.items())
    return out


def perk_sand_s(life_events, life_summary):
    """Piasek dodany przez perki (Σ `sand_added` ze źródłem `perk:*` – Clockwork Heart, Turned Glass,
    Borrowed Minute)."""
    return round(sum(v for k, v in _by_source(life_events, "sand_added").items() if k.startswith("perk:")), 3)


def bonus_by_id(life_events, life_summary):
    """Premie `first_bonuses` przyznane w życiu wg id (Blizny)."""
    out = {}
    for b in life_summary.get("first_bonuses") or []:
        if isinstance(b, dict):
            out[str(b.get("id"))] = float(b.get("scars", 0) or 0)
    return out


# ---------------------------------------------------------------- M4: Lada, Zaplecze, kryształy, Kaplica
# Zdarzenia: API.md §3 (counter_bought, sand_rate_changed, room_built/produced/opened, key_used, crystal_*,
# body_part_sacrificed, effect_added); summary życia §4.5 (counter_spent, counter_uses, ransom_level, sand_bought_s,
# scrapyard_built_at_s, keys_used, sacrificed, crystals_unused, crystals_inserted, rooms_open).

def _evs(life_events, name):
    return [ev.get("p", {}) for ev in life_events if ev.get("e") == name]


def counter_spend_by_item(life_events, life_summary):
    """Waluta wydana na Ladzie wg pozycji (Σ `counter_bought.price`) + `total_blood`, `total_souls`."""
    out = {}
    for p in _evs(life_events, "counter_bought"):
        it = str(p.get("item", "?"))
        out[it] = out.get(it, 0.0) + float(p.get("price", 0) or 0)
        k = "total_" + str(p.get("currency", "?"))
        out[k] = out.get(k, 0.0) + float(p.get("price", 0) or 0)
    return out


def counter_uses_by_item(life_events, life_summary):
    """Liczba zakupów na Ladzie wg pozycji."""
    out = {}
    for p in _evs(life_events, "counter_bought"):
        it = str(p.get("item", "?"))
        out[it] = out.get(it, 0.0) + 1.0
    return out


def ransom_saved_s(life_events, life_summary):
    """Piasek zaoszczędzony spowolnieniem (Okup; Oko z Kaplicy osłabia): ∫ (tempo startowe − tempo) dt po
    `sand_rate_changed`. Tempo startowe = pierwsze `sand_rate_changed` po `life_started` (perki tempa wliczone)."""
    ts = _tick_s(life_events)
    k0 = next((i for i, ev in enumerate(life_events) if ev.get("e") == "life_started"), 0)
    base, cur, t_prev, saved = None, None, None, 0.0
    for ev in life_events[k0:]:
        if ev.get("e") != "sand_rate_changed":
            continue
        r, t = float(ev.get("p", {}).get("rate", 1.0)), int(ev.get("t", 0))
        if base is None:
            base, cur, t_prev = r, r, t
            continue
        saved += max(0.0, base - cur) * (t - t_prev) * ts
        cur, t_prev = r, t
    if base is None:
        return 0.0
    saved += max(0.0, base - cur) * max(0, _end_tick(life_events) - t_prev) * ts
    return round(saved, 2)


def sacrifice_sand_s(life_events, life_summary):
    """Piasek z Kaplicy (Σ `sand_added.source = sacrifice`)."""
    return _by_source(life_events, "sand_added").get("sacrifice", 0.0)


def time_bought_s(life_events, life_summary):
    """Czas kupiony w życiu: Upust (`sand_bought_s`) + Okup (`ransom_saved_s`) + Kaplica + Kwarc w Pokucie."""
    add = _by_source(life_events, "sand_added")
    return round(float(life_summary.get("sand_bought_s", 0) or 0) + ransom_saved_s(life_events, life_summary)
                 + add.get("sacrifice", 0.0) + add.get("crystal:quartz", 0.0), 2)


def time_bought_share(life_events, life_summary):
    """Czas kupiony / długość życia (ile życia „z Lady i Zaplecza”)."""
    lt = life_time_s(life_events, life_summary)
    return round(time_bought_s(life_events, life_summary) / lt, 3) if lt else None


def blood_spent(life_events, life_summary):
    """Krew wydana: Lada + Zaplecze (`room_built.cost.blood`) + budowy (`machine_built.cost.blood`)."""
    b = sum(float(p.get("price", 0) or 0) for p in _evs(life_events, "counter_bought") if p.get("currency") == "blood")
    b += sum(float((p.get("cost") or {}).get("blood", 0) or 0) for p in _evs(life_events, "room_built"))
    b += sum(float((p.get("cost") or {}).get("blood", 0) or 0) for p in _evs(life_events, "machine_built"))
    return b


def blood_time_share(life_events, life_summary):
    """Udział Krwi wydanej na czas (Upust) w całej wydanej Krwi – > 0,80 = „Krew kupuje tylko czas” (M4 §11).
    None – nic nie wydał."""
    tot = blood_spent(life_events, life_summary)
    up = sum(float(p.get("price", 0) or 0) for p in _evs(life_events, "counter_bought") if p.get("item") == "discount")
    return round(up / tot, 3) if tot else None


def blood_unspent_share(life_events, life_summary):
    """Krew niewydana przy śmierci / zarobiona."""
    b = _summary_num("blood_total")(life_events, life_summary)
    return round(1.0 - blood_spent(life_events, life_summary) / b, 3) if b else None


def souls_unspent_share(life_events, life_summary):
    """Dusze niewydane przy śmierci / zarobione (Lada + Zaplecze + budowy)."""
    s = _summary_num("souls_total")(life_events, life_summary)
    if not s:
        return None
    sp = sum(float(p.get("price", 0) or 0) for p in _evs(life_events, "counter_bought") if p.get("currency") == "souls")
    sp += sum(float((p.get("cost") or {}).get("souls", 0) or 0) for p in _evs(life_events, "room_built"))
    sp += sum(float((p.get("cost") or {}).get("souls", 0) or 0) for p in _evs(life_events, "machine_built"))
    return round(1.0 - sp / s, 3)


def scrapyard_built_at_s(life_events, life_summary):
    """Sekunda życia, gdy stanęło Złomowisko (summary; −1 / brak = nie zbudowane → None)."""
    v = life_summary.get("scrapyard_built_at_s")
    return None if v is None or float(v) < 0 else float(v)


def scrap_produced(life_events, life_summary):
    """Złom ze Złomowiska (Σ `room_produced.amount`)."""
    return float(sum(int(p.get("amount", 0) or 0) for p in _evs(life_events, "room_produced")))


def scrap_spent(life_events, life_summary):
    """Złom wydany na budowy (`machine_built.cost.scrap`) – w M4 tier I nie kosztuje Złomu (D14)."""
    return float(sum(int((p.get("cost") or {}).get("scrap", 0) or 0) for p in _evs(life_events, "machine_built")))


def crystals_gained(life_events, life_summary):
    """Kryształy zdobyte w życiu (Σ `crystal_gained.count`) wg źródła + `total`."""
    out = {"total": 0.0}
    for p in _evs(life_events, "crystal_gained"):
        src = str(p.get("source", "?")).split(":")[0]
        out[src] = out.get(src, 0.0) + float(p.get("count", 1) or 1)
        out["total"] += float(p.get("count", 1) or 1)
    return out


def crystals_inserted_by_kind(life_events, life_summary):
    """Kryształy włożone do Maszyn wg rodzaju (`crystal_inserted`)."""
    out = {}
    for p in _evs(life_events, "crystal_inserted"):
        c = str(p.get("crystal", "?"))
        out[c] = out.get(c, 0.0) + 1.0
    return out


def crystals_unused_share(life_events, life_summary):
    """Kryształy niewykorzystane przy śmierci / zdobyte (> 0,50 = martwe kryształy, M4 §11). None – brak kryształów."""
    g = crystals_gained(life_events, life_summary)["total"]
    return round(float(life_summary.get("crystals_unused", 0) or 0) / g, 3) if g else None


def sacrifices_used(life_events, life_summary):
    """Części ciała oddane w Kaplicy (`sacrificed`)."""
    v = life_summary.get("sacrificed")
    return float(len(v)) if isinstance(v, list) else None


def keys_used_n(life_events, life_summary):
    v = life_summary.get("keys_used")
    return float(len(v)) if isinstance(v, list) else None


def key_target_share(life_events, life_summary):
    """Udział celów Klucza (`key_used.target`: workshop / chapel / slot / year) – alarm: jedno > 0,80 albo
    `year` > 0,10 (na puli, M4 §11)."""
    out = {}
    tg = [str(p.get("target", "?")) for p in _evs(life_events, "key_used")]
    for t in tg:
        out[t] = out.get(t, 0.0) + 1.0
    return {k: round(v / len(tg), 3) for k, v in out.items()} if tg else {}


def workshop_sand_saved_s(life_events, life_summary):
    """Piasek zaoszczędzony przez Warsztat (D14b): Σ budów po otwarciu, koszt / bieżący `build_sand_mult` ×
    (1 − mnożnik Warsztatu). Mnożnik i stat z `effect_added` (source `room:workshop`)."""
    ws, cur, saved = None, 1.0, 0.0
    for ev in life_events:
        e, p = ev.get("e"), ev.get("p", {})
        if e == "effect_added" and p.get("stat") == "build_sand_mult":
            cur = float(p.get("stat_value", cur) or cur)
            if p.get("source") == "room:workshop":
                ws = float(p.get("value", 1.0))
        elif e == "machine_built" and ws is not None and cur > 0:
            c = float((p.get("cost") or {}).get("sand_s", 0) or 0)
            saved += c / cur * (1.0 - ws)
    return round(saved, 2)


def boosts_started(life_events, life_summary):
    """Boosty na czas wg rodzaju (`boost_started.boost` – Szał, Łaska)."""
    out = {}
    for p in _evs(life_events, "boost_started"):
        b = str(p.get("boost", p.get("id", "?")))
        out[b] = out.get(b, 0.0) + 1.0
    return out


LIFE_METRICS = {
    "life_length_ticks": life_length_ticks,
    "life_length_s": life_length_s,
    "events_total": events_total,
    "actions_rejected": actions_rejected,
    # M1
    "life_time_s": life_time_s,
    "start_sand_s": start_sand_s,
    "life_vs_start_sand_s": life_vs_start_sand_s,
    "pause_total_s": pause_total_s,
    "pause_time_s": pause_total_s,  # alias nazwy ze skilla `symulacja` (tabela „Metryki”)
    "alarm_count": alarm_count,
    "alarm_time_s": alarm_time_s,
    "alarm_before_sand_out": alarm_before_sand_out,
    "sand_changed_per_s": sand_changed_per_s,
    "sand_added_by_source": sand_added_by_source,
    "sand_removed_by_source": sand_removed_by_source,
    "sand_net_rate_60s": sand_net_rate_60s,
    # M2
    "kills": _summary_num("kills"),
    "spared": _summary_num("spared"),
    "blood_total": _summary_num("blood_total"),
    "souls_total": _summary_num("souls_total"),
    "machines_built": _summary_num("machines_built"),
    "streak_max": _summary_num("streak_max"),
    "survivors": _summary_num("survivors"),
    "trophies": _summary_num("trophies"),
    "loot_total": loot_total,
    "blood_share": blood_share,
    "blood_per_min": blood_per_min,
    "souls_per_min": souls_per_min,
    "loot_per_min": loot_per_min,
    "currency_by_source": currency_by_source,
    "loot_by_family": loot_by_family,
    "victims_arrived": victims_arrived,
    "victims_processed": victims_processed,
    "victims_per_min": victims_per_min,
    "victim_wait_s_mean": victim_wait_s_mean,
    "wrong_currency_count": wrong_currency_count,
    "wrong_currency_share": wrong_currency_share,
    "nothing_rate": wrong_currency_share,  # alias nazwy z mechaniki/02 §7
    "trial_count": trial_count,
    "trial_survived": trial_survived,
    "trial_p_sum": trial_p_sum,
    "trial_survive_rate": trial_survive_rate,
    "trial_p_mean": trial_p_mean,
    "sin_match_rate": sin_match_rate,
    "weight_count": weight_count,
    "machines_built_by_def": machines_built_by_def,
    "idle_share": idle_share,
    "machine_idle_share": idle_share,  # alias ze skilla `symulacja`
    "income_per_machine_min": income_per_machine_min,
    "chute_full_s": chute_full_s,
    "chute_full_share": chute_full_share,
    "waves_fallen": waves_fallen,
    "streak_time_share": streak_time_share,
    "streak_cap_share": streak_cap_share,
    "streak_level_mean_kill": streak_level_mean_kill,
    "streak_kill_ge2_share": streak_kill_ge2_share,
    "streak_breaks": streak_breaks,
    "kill_bonus_s": kill_bonus_s,
    "kill_bonus_capped": kill_bonus_capped,
    "build_sand_s": build_sand_s,
    # M3
    "scars_per_life": _summary_num("scars_total"),
    "scars_time": _summary_num("scars_time"),
    "scars_bonus": _summary_num("scars_bonus"),
    "scars_found": _summary_num("scars_found"),
    "scars_left": _summary_num("scars_left"),
    "scars_per_min": scars_per_min,
    "bonus_share": bonus_share,
    "bonus_by_id": bonus_by_id,
    "perks_owned_start": _len_list("perks"),
    "perks_bought_per_life": _len_list("perks_bought"),
    "perks_after": perks_after,
    "rescues_per_life": rescues_per_life,
    "effect_triggers": effect_triggers,
    "perk_sand_s": perk_sand_s,
    # M4
    "counter_spend_by_item": counter_spend_by_item,
    "counter_uses_by_item": counter_uses_by_item,
    "sand_bought_s": _summary_num("sand_bought_s"),
    "sand_net_rate_60s_flow": sand_net_rate_60s_flow,
    "ransom_level_at_death": _summary_num("ransom_level"),
    "ransom_saved_s": ransom_saved_s,
    "sacrifice_sand_s": sacrifice_sand_s,
    "time_bought_s": time_bought_s,
    "time_bought_share": time_bought_share,
    "blood_spent": blood_spent,
    "blood_time_share": blood_time_share,
    "blood_unspent_share": blood_unspent_share,
    "souls_unspent_share": souls_unspent_share,
    "scrapyard_built_at_s": scrapyard_built_at_s,
    "scrap_produced": scrap_produced,
    "scrap_spent": scrap_spent,
    "crystals_gained": crystals_gained,
    "crystals_inserted_by_kind": crystals_inserted_by_kind,
    "crystals_unused_at_death": _summary_num("crystals_unused"),
    "crystals_unused_share": crystals_unused_share,
    "sacrifices_used": sacrifices_used,
    "keys_used": keys_used_n,
    "key_target_share": key_target_share,
    "workshop_sand_saved_s": workshop_sand_saved_s,
    "boosts_started": boosts_started,
}  # type: Dict[str, Callable[[List[dict], dict], object]]


# ---------------------------------------------------------------- metryki na sesję
# sygnatura: f(events, summary, run_info) -> float | None
# run_info: {"exit_code": int, "lives_requested": int}

def lives_ok(events: List[dict], summary: dict, run_info: dict) -> Optional[float]:
    """1, gdy runner zakończył się kodem 0, summary ma `ok` i każde życie ma `life_settled`."""
    if run_info.get("exit_code") != 0 or not summary.get("ok"):
        return 0.0
    want = int(run_info.get("lives_requested", 1))
    settled = sum(1 for ev in events if ev.get("e") == "life_settled")
    started = sum(1 for ev in events if ev.get("e") == "life_started")
    lives = summary.get("lives", [])
    return 1.0 if settled == started == len(lives) == want else 0.0


def tutorial_flags_seen(events: List[dict], summary: dict, run_info: dict) -> Optional[float]:
    """Liczba różnych flag samouczka pokazanych w sesji (`tutorial_shown.flag`)."""
    return float(len({ev.get("p", {}).get("flag") for ev in events if ev.get("e") == "tutorial_shown"}))


def tutorial_repeats(events: List[dict], summary: dict, run_info: dict) -> Optional[float]:
    """Powtórzone flagi samouczka w sesji (raz na grę – ma być 0; M1 §10)."""
    flags = [ev.get("p", {}).get("flag") for ev in events if ev.get("e") == "tutorial_shown"]
    return float(len(flags) - len(set(flags)))


def _lives(summary):
    return [ls for ls in summary.get("lives", []) if isinstance(ls, dict)]


def lives_without_purchase(events: List[dict], summary: dict, run_info: dict) -> Optional[float]:
    """Najdłuższy ciąg żyć bez zakupu perka (`perks_bought` pusty) – D7: ≤ 2. Ostatnie życie liczy się
    (bot kupuje też po nim). Ciąg po wyczerpaniu listy `perk_priority` też się liczy – czytać z `perks_final`."""
    best = cur = 0
    for ls in _lives(summary):
        if ls.get("perks_bought"):
            cur = 0
        else:
            cur += 1
            best = max(best, cur)
    return float(best) if _lives(summary) else None


def power_jump(events: List[dict], summary: dict, run_info: dict) -> Optional[float]:
    """Największy stosunek długości życia i / i−1, gdy po życiu i−1 coś kupiono (D7: ≤ 1,8). Szum seedów
    wchodzi w wynik (każde życie ma inny seed) – dokładnie: A/B perka na tych samych seedach (`perki`)."""
    lv = _lives(summary)
    best = None
    for prev, cur in zip(lv, lv[1:]):
        if prev.get("perks_bought") and prev.get("seconds") and cur.get("seconds"):
            r = float(cur["seconds"]) / float(prev["seconds"])
            best = r if best is None else max(best, r)
    return None if best is None else round(best, 3)


def perks_final(events: List[dict], summary: dict, run_info: dict) -> Optional[float]:
    """Perki wyryte na koniec sesji (`meta.perks_owned`)."""
    m = summary.get("meta") or {}
    return float(len(m.get("perks_owned", []))) if m else None


def first_purchase_life(events: List[dict], summary: dict, run_info: dict) -> Optional[float]:
    """Numer życia, po którym bot kupił pierwszy perk (None – nic)."""
    for ls in _lives(summary):
        if ls.get("perks_bought"):
            return float(ls.get("life", 0))
    return None


def scars_sum(events: List[dict], summary: dict, run_info: dict) -> Optional[float]:
    """Σ Blizn zarobionych w sesji (wszystkie życia)."""
    lv = _lives(summary)
    return float(sum(float(ls.get("scars_total", 0) or 0) for ls in lv)) if lv else None


SESSION_METRICS = {
    "lives_ok": lives_ok,
    "lives_without_purchase": lives_without_purchase,
    "power_jump": power_jump,
    "perks_final": perks_final,
    "first_purchase_life": first_purchase_life,
    "scars_sum": scars_sum,
    "tutorial_flags_seen": tutorial_flags_seen,
    "tutorial_repeats": tutorial_repeats,
}  # type: Dict[str, Callable[[List[dict], dict, dict], Optional[float]]]


def known(name: str) -> bool:
    return name in LIFE_METRICS or name in SESSION_METRICS


def expand(name: str, value) -> Dict[str, Optional[float]]:
    """Metryka liczbowa → {name: v}; słownikowa → {name.klucz: v} (kolumny w dane.csv)."""
    if isinstance(value, dict):
        return {"%s.%s" % (name, k): v for k, v in sorted(value.items())}
    return {name: value}


# ---------------------------------------------------------------- agregaty

def aggregate(values: List[float]) -> dict:
    """Mediana, IQR (Q1–Q3, metoda inclusive), min, max, n."""
    vals = sorted(v for v in values if v is not None)
    if not vals:
        return {"n": 0, "median": None, "q1": None, "q3": None, "iqr": None, "min": None, "max": None}
    if len(vals) == 1:
        q1 = q3 = vals[0]
    else:
        q1, _, q3 = statistics.quantiles(vals, n=4, method="inclusive")
    return {
        "n": len(vals),
        "median": statistics.median(vals),
        "q1": q1,
        "q3": q3,
        "iqr": q3 - q1,
        "min": vals[0],
        "max": vals[-1],
    }


def fmt_num(x) -> str:
    if x is None:
        return "–"
    if abs(x - round(x)) < 1e-9:
        return str(int(round(x)))
    return ("%.2f" % x).replace(".", ",")


def fmt_agg(a: dict) -> str:
    """`mediana ± IQR [min–max]` w stylu konsoli Analityka."""
    if not a or a.get("n", 0) == 0:
        return "–"
    return "%s ± %s [%s–%s]" % (fmt_num(a["median"]), fmt_num(a["iqr"]),
                                fmt_num(a["min"]), fmt_num(a["max"]))
