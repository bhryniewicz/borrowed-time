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
PURCHASE_SOURCES = ("counter:discount", "sacrifice", "card:")
# M9 (2026-11-07): `card:` = prefiks – piasek z kart Kopert (Garść Piasku, Pożyczona Godzina…) to paczka kupiona jednorazowo,
# nie dochód w tempie (bot losowy z kartą +1:00 dawał okno 60 s > 0 w m2/m4). Wpis z „:” na końcu = prefiks źródła.


def sand_net_rate_60s_flow(life_events: List[dict], life_summary: dict) -> Optional[float]:
    """Jak `sand_net_rate_60s`, ale bez zakupów jednorazowych (Upust, Kaplica): dochód piasku w tempie (zabójstwa,
    perki, Kwarc, Okup) vs odpływ. ≥ 0 = alarm „nieskończone życie” bez Lady; paczki czasu z Lady mierzy stres
    Upustu (`m4/m4_upust_stres`: życie do `max_ticks`)."""
    return sand_net_rate_60s(life_events, life_summary, RESCUE_SOURCES + PURCHASE_SOURCES)


def sand_net_rate_180s_flow(life_events: List[dict], life_summary: dict) -> Optional[float]:
    """M7: jak `sand_net_rate_60s_flow`, okno 180 s – odróżnia trwały dochód ≥ odpływ od paczek (Piec +0:20 za Trofeum:
    3 spalenia w minucie dają okno 60 s > 0). ≥ 0 = 3 minuty bez straty piasku."""
    return sand_net_rate_60s(life_events, life_summary, RESCUE_SOURCES + PURCHASE_SOURCES, window_s=180.0)


def sand_net_rate_60s(life_events: List[dict], life_summary: dict, skip=RESCUE_SOURCES, window_s=60.0) -> Optional[float]:
    """Najwyższa zmiana piasku w oknie 60 s gry bez pauzy, w s/s: (piasek(t+60) − piasek(t)) / 60.
    Sam odpływ = −rate (−1,0). ≥ 0 = dochód piasku ≥ odpływ przez 60 s → alarm „nieskończone życie”.
    None – życie krótsze niż 60 s albo każde okno zawiera pauzę."""
    ts = _tick_s(life_events)
    w = int(round(window_s / ts))
    # próbki od `life_started` – wcześniejsze (`effect_added` perków przy t = 0) mają jeszcze piasek 0 (M3)
    # Ratunki jednorazowe (Borrowed Minute, od M9 Ostatnia Szansa) odjęte od piasku – to nie jest dochód w tempie.
    k0 = next((i for i, ev in enumerate(life_events) if ev.get("e") == "life_started"), 0)
    samples, rescued = [], 0
    for ev in life_events[k0:]:
        src = str(ev.get("p", {}).get("source", ""))
        if ev.get("e") == "sand_added" and (src in skip or any(k.endswith(":") and src.startswith(k) for k in skip)):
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


def sand_net_rate_active(life_events: List[dict], life_summary: dict, window_s=180.0, skip=None) -> Optional[float]:
    """M10 (Q-197 b): jak `sand_net_rate_*_flow`, ale okno liczone w czasie gry BEZ pauz (pauzy wycięte z osi czasu,
    nie odrzucają okna). Przy częstych pauzach (Kajdany, ekrany) okno 180 s bez pauzy często nie istnieje (`flow` = None),
    a to nie znaczy, że życie jest skończone. ≥ 0 = 180 s czasu biegnącej Klepsydry bez straty piasku."""
    if skip is None:
        skip = RESCUE_SOURCES + PURCHASE_SOURCES
    ts = _tick_s(life_events)
    w = int(round(window_s / ts))
    pauses = _intervals(life_events, "pause_changed", "", flag="paused")
    k0 = next((i for i, ev in enumerate(life_events) if ev.get("e") == "life_started"), 0)
    samples, rescued = [], 0
    for ev in life_events[k0:]:
        src = str(ev.get("p", {}).get("source", ""))
        if ev.get("e") == "sand_added" and (src in skip or any(k.endswith(":") and src.startswith(k) for k in skip)):
            rescued += int(round(float(ev["p"].get("amount_s", 0.0)) / ts))
        if "sand" in ev:
            t = int(ev.get("t", 0))
            paused = sum(max(0, min(b, t) - a) for a, b in pauses if a < t)
            samples.append((t - paused, int(ev.get("sand", 0)) - rescued))
    if not samples:
        return None
    best, j = None, 0
    for i, (a0, s0) in enumerate(samples):
        while j < len(samples) and samples[j][0] < a0 + w:
            j += 1
        if j >= len(samples):
            break
        a1, s1 = samples[j]
        if a1 - a0 > w + int(round(1.0 / ts)):
            continue
        rate = (s1 - s0) / float(a1 - a0)
        best = rate if best is None else max(best, rate)
    return None if best is None else round(best, 3)


def sand_net_rate_180s_active(life_events, life_summary):
    """Najwyższa zmiana piasku w oknie 180 s czasu bez pauz (s/s) – alarm nieskończonego życia (Q-197 b)."""
    return sand_net_rate_active(life_events, life_summary, 180.0)


def sand_net_rate_60s_active(life_events, life_summary):
    """Jak `sand_net_rate_180s_active`, okno 60 s."""
    return sand_net_rate_active(life_events, life_summary, 60.0)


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


# 2026-11-20 (autor: „duszny skalowalny – im dalej, tym więcej”): tempo przychodu w oknach czasu życia.
RATE_WINDOWS_MIN = ((0, 5), (5, 10), (10, 20), (20, 30), (30, 45), (45, 9999))


def rate_by_phase(life_events, life_summary):
    """Przychód na minutę w oknach czasu gry (tick × tick_seconds): `years|souls|blood|sand.<a>-<b>`.
    Tylko dodatnie delty (`years_changed`, `currency_changed`, `sand_added` bez ratunków). Okno, do którego życie
    nie doszło, NIE ma klucza (sim_run wpisze 0 – medianę licz z `wiersze`, warunkowo na `life_length_s`);
    okno niepełne liczone na czas faktycznie przeżyty w nim."""
    ts = _tick_s(life_events)
    end_s = _end_tick(life_events) * ts
    acc = {}
    for ev in life_events:
        n = ev.get("e")
        p = ev.get("p", {})
        if n == "years_changed":
            k, d = "years", float(p.get("delta", 0) or 0)
        elif n == "currency_changed":
            k, d = str(p.get("currency", "?")), float(p.get("delta", 0) or 0)
        elif n == "sand_added" and str(p.get("source", "")) not in RESCUE_SOURCES:
            k, d = "sand", float(p.get("amount_s", p.get("delta", 0)) or 0)
        else:
            continue
        if d <= 0:
            continue
        t_min = float(ev.get("t", 0)) * ts / 60.0
        for a, b in RATE_WINDOWS_MIN:
            if a <= t_min < b:
                acc[(k, a, b)] = acc.get((k, a, b), 0.0) + d
                break
    out = {}
    for a, b in RATE_WINDOWS_MIN:
        span = min(b * 60.0, end_s) - a * 60.0
        if span < 30.0:
            continue
        lab = "%d-%s" % (a, "" if b >= 9999 else b)
        for k in ("years", "souls", "blood", "sand"):
            out["%s.%s" % (k, lab)] = round(acc.get((k, a, b), 0.0) * 60.0 / span, 3)
    return out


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


# ---------------------------------------------------------------- M4: Lada, Zaplecze, kryształy, Lombard Ciała (D249)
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
    """Piasek zaoszczędzony spowolnieniem (Okup; Oko z Lombardu osłabia): ∫ (tempo startowe − tempo) dt po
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
    """Piasek z Lombardu Ciała (Σ `sand_added.source = sacrifice`; Głowa jako ostatnia – fatal – piasku nie daje)."""
    return _by_source(life_events, "sand_added").get("sacrifice", 0.0)


def time_bought_s(life_events, life_summary):
    """Czas kupiony w życiu: Upust (`sand_bought_s`) + Okup (`ransom_saved_s`) + Lombard Ciała + Kwarc w Pokucie."""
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


def blood_end(life_events, life_summary):
    """Krew niewydana przy śmierci (zarobiona − wydana: Lada + Zaplecze + budowy) – ujście Krwi (feedback 14.11)."""
    b = _summary_num("blood_total")(life_events, life_summary)
    return None if b is None else round(b - blood_spent(life_events, life_summary), 1)


def blood_end_per_min(life_events, life_summary):
    e = blood_end(life_events, life_summary)
    lt = life_time_s(life_events, life_summary)
    return None if e is None or not lt else round(e / (lt / 60.0), 1)


# ---------------------------------------------------------------- feedback 14.11 (Q-294/Q-295): ujścia Krwi na Ladzie
def _lada(life_events, item, key):
    ps = [p for p in _evs(life_events, "counter_bought") if p.get("item") == item]
    return float(len(ps)) if key == "n" else float(sum(float(p.get("price", 0) or 0) for p in ps))


def lada_floor_slot_n(life_events, life_summary):
    """Zakupy +1 SLOT w życiu (`counter_bought.item = floor_slot`)."""
    return _lada(life_events, "floor_slot", "n")


def lada_floor_slot_blood(life_events, life_summary):
    return _lada(life_events, "floor_slot", "blood")


def lada_bloodletting_n(life_events, life_summary):
    """Poziomy Upustu Krwi (`bloodletting`, max 5)."""
    return _lada(life_events, "bloodletting", "n")


def lada_bloodletting_blood(life_events, life_summary):
    return _lada(life_events, "bloodletting", "blood")


def lada_press_n(life_events, life_summary):
    return _lada(life_events, "press", "n")


def lada_press_blood(life_events, life_summary):
    return _lada(life_events, "press", "blood")


def lada_press_ratio(life_events, life_summary):
    """Krew za 1 Duszę w Prasie (Σ cena / (n × 50 Dusz)) – kurs w praktyce; None – bez Prasy."""
    ps = [float(p.get("price", 0) or 0) for p in _evs(life_events, "counter_bought") if p.get("item") == "press"]
    return round(sum(ps) / (len(ps) * 50.0), 2) if ps else None


def lada_temper_n(life_events, life_summary):
    return _lada(life_events, "temper", "n")


def lada_temper_blood(life_events, life_summary):
    return _lada(life_events, "temper", "blood")


def lada_other_blood(life_events, life_summary):
    """Krew na Ladzie poza czterema nowymi pozycjami (Upust stary `discount`, Tłum, Szał, najem…)."""
    new = {"floor_slot", "bloodletting", "press", "temper"}
    return float(sum(float(p.get("price", 0) or 0) for p in _evs(life_events, "counter_bought")
                     if p.get("currency") == "blood" and p.get("item") not in new))


def blood_builds(life_events, life_summary):
    """Krew na budowy Maszyn i Zaplecza (`machine_built.cost.blood`, `room_built.cost.blood`)."""
    b = sum(float((p.get("cost") or {}).get("blood", 0) or 0) for p in _evs(life_events, "room_built"))
    b += sum(float((p.get("cost") or {}).get("blood", 0) or 0) for p in _evs(life_events, "machine_built"))
    return b


def floor_slots_max(life_events, life_summary):
    """Największe `floor_slot_added.slots_total` (miejsca Posadzki); None – bez +1 SLOT."""
    xs = [int(p.get("slots_total", 0) or 0) for p in _evs(life_events, "floor_slot_added")]
    return float(max(xs)) if xs else None


def temper_levels_max(life_events, life_summary):
    xs = [int(p.get("level", 0) or 0) for p in _evs(life_events, "machine_tempered")]
    return float(max(xs)) if xs else None


def trial_death_souls_total(life_events, life_summary):
    """Dusze z premii za śmierć w Próbie (Σ `trial_death_souls.souls`)."""
    return float(sum(float(p.get("souls", 0) or 0) for p in _evs(life_events, "trial_death_souls")))


def life_tail_900(life_events, life_summary):
    """1, gdy życie > 900 s (ogon – „nieskończone życie”); średnia po sesjach = udział (przez `wiersze`)."""
    lt = life_time_s(life_events, life_summary)
    return None if lt is None else (1.0 if lt > 900 else 0.0)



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
    """Części ciała oddane w Lombardzie Ciała (`sacrificed`, sztuki; z Głową)."""
    v = life_summary.get("sacrificed")
    return float(len(v)) if isinstance(v, list) else None


# ---------------------------------------------------------------- D249: Lombard Ciała (sacrifice) i Danina (D248)
# Zdarzenia: `body_part_sacrificed {part, index, left, head, fatal, first, sand_s, life_time_s}`, `head_only_reached`,
# `life_ended {reason: body_gone}`, `tribute_demanded/paid/missed {n, sand_lost, sand_requested_s, streak}`.
# Rozkład dzienny (m:ss) zostaje w `sacrifice_at_s`; agregaty: mediana/IQR + średnia (0/1 = udział).

BODY_PARTS = ("finger", "ear", "eye", "hand", "leg", "head")


def body_part_share(life_events, life_summary):
    """Udział rodzajów części w sprzedanych sztukach (`body_part_sacrificed.part`; Σ = 1; brak sprzedaży → {})."""
    c = {}
    for p in _evs(life_events, "body_part_sacrificed"):
        k = str(p.get("part", "?"))
        c[k] = c.get(k, 0.0) + 1.0
    n = sum(c.values())
    return {k: round(v / n, 3) for k, v in c.items()} if n else {}


def body_part_sand_by_part(life_events, life_summary):
    """Piasek z Lombardu wg części (Σ `body_part_sacrificed.sand_s`; fatal = 0)."""
    out = {}
    for p in _evs(life_events, "body_part_sacrificed"):
        k = str(p.get("part", "?"))
        out[k] = out.get(k, 0.0) + float(p.get("sand_s", 0) or 0)
    return {k: round(v, 1) for k, v in out.items()}


def body_parts_sold_n(life_events, life_summary):
    return _count(life_events, "body_part_sacrificed")


def sacrifice_first_at_s(life_events, life_summary):
    """Czas życia (s) pierwszej sprzedanej części; None – nic nie sprzedano."""
    for p in _evs(life_events, "body_part_sacrificed"):
        return round(float(p.get("life_time_s", 0) or 0), 1)
    return None


def sacrifice_sand_share(life_events, life_summary):
    """Piasek z Lombardu / długość życia – ile życia „z części ciała”."""
    lt = life_time_s(life_events, life_summary)
    return round(sacrifice_sand_s(life_events, life_summary) / lt, 3) if lt else None


def head_given(life_events, life_summary):
    """1, gdy w życiu oddano Głowę (też fatal); 0 inaczej. Średnia = odsetek żyć z Głową."""
    return 1.0 if any(p.get("head") for p in _evs(life_events, "body_part_sacrificed")) else 0.0


def head_given_at_s(life_events, life_summary):
    for p in _evs(life_events, "body_part_sacrificed"):
        if p.get("head"):
            return round(float(p.get("life_time_s", 0) or 0), 1)
    return None


def head_only_rate(life_events, life_summary):
    """1, gdy w życiu padło `head_only_reached` (12 części oddane, została sama Głowa); średnia = odsetek żyć."""
    return 1.0 if _count(life_events, "head_only_reached") else 0.0


def body_gone_rate(life_events, life_summary):
    """1, gdy życie skończyło się `life_ended.reason = body_gone` (Głowa jako ostatnia); średnia = odsetek żyć."""
    return 1.0 if any(str(p.get("reason", "")) == "body_gone" for p in _evs(life_events, "life_ended")) else 0.0


def tribute_demanded_n(life_events, life_summary):
    return _count(life_events, "tribute_demanded")


def tribute_missed_n(life_events, life_summary):
    return _count(life_events, "tribute_missed")


def tribute_paid_n(life_events, life_summary):
    return _count(life_events, "tribute_paid")


def tribute_sand_lost_s(life_events, life_summary):
    """Piasek zabrany za niezapłacone Daniny (Σ `tribute_missed.sand_lost`)."""
    return round(sum(float(p.get("sand_lost", 0) or 0) for p in _evs(life_events, "tribute_missed")), 1)


def tribute_sand_lost_by_n(life_events, life_summary):
    """Piasek zabrany wg numeru Daniny (`tribute_missed.n` → sand_lost; klucz `n01`…); tylko numery z brakiem."""
    out = {}
    for p in _evs(life_events, "tribute_missed"):
        k = "n%02d" % int(p.get("n", 0) or 0)
        out[k] = out.get(k, 0.0) + float(p.get("sand_lost", 0) or 0)
    return {k: round(v, 1) for k, v in out.items()}


def tribute_requested_by_n(life_events, life_summary):
    """Kara żądana (przed progiem 0:05) wg numeru Daniny (`sand_requested_s`) – kształt D248 bez wpływu śmierci."""
    out = {}
    for p in _evs(life_events, "tribute_missed"):
        k = "n%02d" % int(p.get("n", 0) or 0)
        out[k] = float(p.get("sand_requested_s", 0) or 0)
    return out


def tribute_sand_lost_share(life_events, life_summary):
    """Piasek stracony za Daniny / długość życia."""
    lt = life_time_s(life_events, life_summary)
    return round(tribute_sand_lost_s(life_events, life_summary) / lt, 3) if lt else None


def tribute_death_by_miss(life_events, life_summary):
    """1, gdy życie skończyło się najwyżej 20 s po ostatnim niezapłaconym żądaniu z faktyczną karą (Danina dobiła życie)."""
    ms = [ev for ev in life_events if ev.get("e") == "tribute_missed" and float(ev.get("p", {}).get("sand_lost", 0) or 0) > 0]
    if not ms:
        return 0.0
    return 1.0 if (_end_tick(life_events) - int(ms[-1].get("t", 0))) * _tick_s(life_events) <= 20 else 0.0

def keys_used_n(life_events, life_summary):
    v = life_summary.get("keys_used")
    return float(len(v)) if isinstance(v, list) else None


def key_target_share(life_events, life_summary):
    """Udział celów Klucza (`key_used.target`: workshop / slot / year; Kaplica usunięta w D249) – alarm: jedno > 0,80 albo
    `year` > 0,10 (na puli, M4 §11)."""
    out = {}
    tg = [str(p.get("target", "?")) for p in _evs(life_events, "key_used")]
    for t in tg:
        out[t] = out.get(t, 0.0) + 1.0
    return {k: round(v / len(tg), 3) for k, v in out.items()} if tg else {}


def workshop_sand_saved_s(life_events, life_summary):
    """Piasek zaoszczędzony przez Warsztat (D14b + P-036): Σ budów po otwarciu, koszt / bieżący `build_sand_mult` ×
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
        elif e == "schematic_bought":
            saved += float(p.get("sand_saved_s", 0) or 0)   # P-036 (D83): Warsztat ×0,85 piasku schematów
    return round(saved, 2)


def workshop_schematic_saved_s(life_events, life_summary):
    """Część `workshop_sand_saved_s` ze schematów: Σ `schematic_bought.sand_saved_s` (P-036, D83)."""
    return round(sum(float(p.get("sand_saved_s", 0) or 0) for p in _evs(life_events, "schematic_bought")), 2)


def boosts_started(life_events, life_summary):
    """Boosty na czas wg rodzaju (`boost_started.boost` – Szał, Łaska)."""
    out = {}
    for p in _evs(life_events, "boost_started"):
        b = str(p.get("boost", p.get("id", "?")))
        out[b] = out.get(b, 0.0) + 1.0
    return out


# ---------------------------------------------------------------- M5: schematy, 12 Maszyn, Seria, reguły
# Zdarzenia: API.md §3 (schematic_bought, machine_backfired, machine_cycle_started z polami Serii,
# victim_died.series_bonus_pct); summary §4.5 (schematics_bought, tier2/3_first_at_s). M5 §11 p. 7, Q-094
# (scrap_wait_share), Q-106, Q-109. 21.12.2026: zakupu schematów, Stołu, celów i oferty demona nie ma – tier I od
# startu (`schematic_bought.source` start), tier II–III tylko z bonusu automatu (`source` reels, sekcja „Automat”).

def _neg_none(key):
    def f(life_events, life_summary):
        p = _settled(life_events) or {}
        v = p.get(key, life_summary.get(key))
        return None if v is None or float(v) < 0 else float(v)
    f.__doc__ = "Pole `%s` z summary; −1 (brak) → None (agregat tylko z żyć, w których nastąpiło)." % key
    return f


def _has_tier(tier, before_s=None, source=None):
    def f(life_events, life_summary):
        for p in _evs(life_events, "schematic_bought"):
            if int(p.get("tier", 0)) != tier or p.get("source") == "start":
                continue
            if source is not None and p.get("source") != source:
                continue
            if before_s is not None and float(p.get("life_time_s", 0)) >= before_s:
                continue
            return 1.0
        return 0.0
    f.__doc__ = "1 – w życiu kupiony schemat tier %d%s%s, inaczej 0 (udział żyć = średnia)." % (
        tier, "" if source is None else " (source %s)" % source, "" if before_s is None else " przed %d s" % before_s)
    return f


def schematics_bought_per_life(life_events, life_summary):
    """Schematy zdobyte w życiu poza startem (`schematic_bought`: bonus automatu, debug) – 21.12.2026 = z automatu."""
    return float(sum(1 for p in _evs(life_events, "schematic_bought") if p.get("source") != "start"))


def schematics_bought_by_id(life_events, life_summary):
    """Schematy zdobyte wg id (bez startowych) – z automatu."""
    out = {}
    for p in _evs(life_events, "schematic_bought"):
        if p.get("source") != "start":
            k = str(p.get("schematic", "?"))
            out[k] = out.get(k, 0.0) + 1.0
    return out


def tier23_sand_s(life_events, life_summary):
    """Piasek na budowę sztuk tier II/III (`machine_built.cost.sand_s`; schematy nic nie kosztują od 21.12.2026)."""
    return round(sum(float((p.get("cost") or {}).get("sand_s", 0) or 0) for p in _evs(life_events, "machine_built")
                     if int(p.get("tier", 0)) >= 2), 2)


def tier23_built_by_def(life_events, life_summary):
    """Zbudowane sztuki tier II/III wg definicji (`machine_built`, tier ≥ 2) + `total`."""
    out = {}
    for p in _evs(life_events, "machine_built"):
        if int(p.get("tier", 0)) >= 2:
            k = str(p.get("def", "?"))
            out[k] = out.get(k, 0.0) + 1.0
            out["total"] = out.get("total", 0.0) + 1.0
    return out


def tier2_built_at_s(life_events, life_summary):
    """Sekunda pierwszej zbudowanej sztuki tier II (schemat sam nic nie daje – D15)."""
    ts = _tick_s(life_events)
    t = [int(ev.get("t", 0)) for ev in life_events if ev.get("e") == "machine_built"
         and int(ev.get("p", {}).get("tier", 0)) == 2]
    return round(min(t) * ts, 2) if t else None


def tier2_built(life_events, life_summary):
    """1 – w życiu stanęła sztuka tier II."""
    return 1.0 if tier2_built_at_s(life_events, life_summary) is not None else 0.0


def tier3_built(life_events, life_summary):
    """1 – w życiu stanęła sztuka tier III."""
    return 1.0 if any(int(p.get("tier", 0)) == 3 for p in _evs(life_events, "machine_built")) else 0.0


def series_fill_rate(life_events, life_summary):
    """Serie (series_size > 1) ruszone z pełną grupą / wszystkie Serie (`machine_cycle_started.full`). Próg < 0,50."""
    s = [p for p in _evs(life_events, "machine_cycle_started") if int(p.get("series_size", 1)) > 1]
    return None if not s else round(sum(1 for p in s if p.get("full")) / len(s), 3)


def series_wait_avg_s(life_events, life_summary):
    """Średnie czekanie Serii na grupę (`machine_cycle_started.waited_s`, series_size > 1)."""
    s = [float(p.get("waited_s", 0) or 0) for p in _evs(life_events, "machine_cycle_started")
         if int(p.get("series_size", 1)) > 1]
    return None if not s else round(sum(s) / len(s), 2)


def series_size_avg(life_events, life_summary):
    """Średni rozmiar grupy Serii (`filled`, series_size > 1)."""
    s = [float(p.get("filled", 1) or 1) for p in _evs(life_events, "machine_cycle_started")
         if int(p.get("series_size", 1)) > 1]
    return None if not s else round(sum(s) / len(s), 2)


def jar_trials(life_events, life_summary):
    """Rozstrzygnięcia w Słoju Krwi (mianownik `backfire_rate`)."""
    return float(sum(1 for p in _evs(life_events, "trial_resolved") if p.get("def") == "blood_jar"))


def jar_backfires(life_events, life_summary):
    return float(sum(1 for p in _evs(life_events, "machine_backfired") if p.get("rule") == "jar_backfire"))


def backfire_rate(life_events, life_summary):
    """Odbicia Słoja / Próby w Słoju (cel `resolve.jar_backfire_pct` ± 1 pp na puli)."""
    n = jar_trials(life_events, life_summary)
    return None if not n else round(jar_backfires(life_events, life_summary) / n, 3)


def backfire_sand_s(life_events, life_summary):
    """Piasek zabrany przez odbicia Słoja (`machine_backfired.removed_s`)."""
    return round(sum(float(p.get("removed_s", 0) or 0) for p in _evs(life_events, "machine_backfired")), 2)


def series_bonus_kills(life_events, life_summary):
    """Zabójstwa z premią Kołowrotu (`victim_died.series_bonus_pct > 0`)."""
    return float(sum(1 for p in _evs(life_events, "victim_died") if float(p.get("series_bonus_pct", 0) or 0) > 0))


def rule_outcomes(life_events, life_summary):
    """Rozstrzygnięcia z regułą szczególną (`victim_*.rule`) wg reguły."""
    out = {}
    for p in _outcomes(life_events):
        r = str(p.get("rule", "") or "")
        if r:
            out[r] = out.get(r, 0.0) + 1.0
    return out


def cage_slow_count(life_events, life_summary):
    """Spowolnienia Klatki Wstydu (`effect_added` ze źródłem Klatki)."""
    return float(sum(1 for p in _evs(life_events, "effect_added") if "cage" in str(p.get("source", ""))))


def loot_by_def(life_events, life_summary):
    """Łup (Krew + Dusze) wg definicji Maszyny + udział `share_<def>` (dominacja Maszyn)."""
    out = {}
    for p in _outcomes(life_events):
        d = str(p.get("def", "?"))
        out[d] = out.get(d, 0.0) + float(p.get("blood", 0) or 0) + float(p.get("souls", 0) or 0)
    tot = sum(out.values())
    if tot > 0:
        for d in list(out):
            out["share_" + d] = round(out[d] / tot, 3)
    return out


def income_per_slot_min(life_events, life_summary):
    """`machine_income_per_slot_min`: łup na minutę istnienia / Gniazda (`machine_built.slot_size`) wg definicji."""
    inc = income_per_machine_min(life_events, life_summary)
    size = {}
    for p in _evs(life_events, "machine_built"):
        size[str(p.get("def", "?"))] = max(1, int(p.get("slot_size", 1) or 1))
    return {d: round(v / size.get(d, 1), 2) for d, v in inc.items()}


def tier23_loot_vs_cost(life_events, life_summary):
    """Łup z Maszyn tier II/III / waluta wydana na ich sztuki (≥ 1 = zwróciły się w walucie w tym życiu).
    None – brak wydatków tier II/III (schematy nic nie kosztują od 21.12.2026)."""
    cost = 0.0
    for p in _evs(life_events, "machine_built"):
        if int(p.get("tier", 0)) >= 2:
            c = p.get("cost") or {}
            cost += float(c.get("blood", 0) or 0) + float(c.get("souls", 0) or 0)
    if cost <= 0:
        return None
    loot = sum(float(p.get("blood", 0) or 0) + float(p.get("souls", 0) or 0) for p in _outcomes(life_events)
               if int(p.get("tier", 1) or 1) >= 2)
    return round(loot / cost, 3)


def _currency_timeline(life_events):
    """{waluta: [(tick, total)]} z `currency_changed.total` (stan po zmianie)."""
    out = {"blood": [(0, 0.0)], "souls": [(0, 0.0)], "scrap": [(0, 0.0)]}
    for ev in life_events:
        if ev.get("e") == "currency_changed":
            c = str(ev.get("p", {}).get("currency", ""))
            if c in out:
                out[c].append((int(ev.get("t", 0)), float(ev["p"].get("total", 0) or 0)))
    return out


def _at(tl, t):
    v = tl[0][1]
    for tt, x in tl:
        if tt > t:
            break
        v = x
    return v


def scrap_wait_s(life_events, life_summary):
    """Q-094 / D14d: czas czekania tylko na Złom. Dla każdej zbudowanej sztuki tier II/III: od chwili zdobycia schematu
    (`schematic_bought`, bonus automatu) do budowy – sekundy, w których Krew i Dusze już wystarczały, a Złomu brakowało
    (ceny z kosztu budowy). Liczone na siatce 1 s."""
    ts = _tick_s(life_events)
    per_s = max(1, int(round(1.0 / ts)))
    tl = _currency_timeline(life_events)
    ready = {}
    for ev in life_events:
        p = ev.get("p", {})
        if ev.get("e") == "schematic_bought" and p.get("source") != "start":
            ready.setdefault(str(p.get("machine", p.get("schematic"))), int(ev.get("t", 0)))
    waits = set()
    for ev in life_events:
        p = ev.get("p", {})
        if ev.get("e") != "machine_built" or int(p.get("tier", 0)) < 2 or p.get("free"):
            continue
        key = str(p.get("def"))
        c = p.get("cost") or {}
        need_s = float(c.get("scrap", 0) or 0)
        if need_s <= 0 or key not in ready:
            continue
        t1 = int(ev.get("t", 0))
        for t in range(ready[key], t1, per_s):
            if _at(tl["scrap"], t) < need_s and _at(tl["blood"], t) >= float(c.get("blood", 0) or 0) \
                    and _at(tl["souls"], t) >= float(c.get("souls", 0) or 0):
                waits.add(t // per_s)
    return float(len(waits))


def scrap_wait_share(life_events, life_summary):
    """scrap_wait_s / długość życia (KATALOG: > 0,25 = Złom blokuje)."""
    lt = life_time_s(life_events, life_summary)
    return None if not lt else round(scrap_wait_s(life_events, life_summary) / lt, 3)


# ---------------------------------------------------------------- M6: Ocaleni, Chór, Alembik, pomocnicy
# Źródło: summary życia (API.md §4.5 „M6 – pola podsumowania”) + zdarzenia §3 M6 (survivor_*, choir_*, alembic_*,
# helper_*, trial_resolved.helper_pts, victim_placed.by). Kamień M6 §11 p. 7.

SURVIVOR_CHOICES = ("choir", "alembic", "recruit", "auto_choir", "auto_alembic", "threshold")


def _choices(life_events, life_summary):
    p = _settled(life_events) or {}
    c = p.get("survivor_choices", life_summary.get("survivor_choices"))
    return c if isinstance(c, dict) else None


def survivor_choice_n(life_events, life_summary):
    """Liczba decyzji o Ocalonych wg opcji (`survivor_choices`; auto = brak decyzji 15 s)."""
    c = _choices(life_events, life_summary)
    if c is None:
        return None
    out = {k: float(c.get(k, 0) or 0) for k in SURVIVOR_CHOICES}
    out["total"] = sum(out.values())
    return out


def survivor_choice_share(life_events, life_summary):
    """Udział opcji Ocalonego (Chór/Alembik/Rekrutacja; auto_* osobno). Alarm M6 §11.7: jedna opcja > 80% u każdego bota."""
    c = survivor_choice_n(life_events, life_summary)
    if not c or not c["total"]:
        return None
    tot = c.pop("total")
    out = {k: round(v / tot, 3) for k, v in c.items()}
    out["choir_all"] = round((c["choir"] + c["auto_choir"]) / tot, 3)
    out["alembic_all"] = round((c["alembic"] + c["auto_alembic"]) / tot, 3)
    return out


def survivor_decided_share(life_events, life_summary):
    """Udział Ocalonych, o których zdecydował gracz/bot (nie auto, nie Próg)."""
    c = survivor_choice_n(life_events, life_summary)
    if not c or not c["total"]:
        return None
    return round((c["choir"] + c["alembic"] + c["recruit"]) / c["total"], 3)


def alembic_results_dist(life_events, life_summary):
    """Wyniki Alembiku (`alembic_ready.result`) – liczba na wynik; rozkład vs tabela > 1 pp = alarm (pula)."""
    out = {}
    for ev in life_events:
        if ev.get("e") == "alembic_ready":
            r = str(ev.get("p", {}).get("result", ""))
            out[r] = out.get(r, 0.0) + 1.0
    if not out:
        return None
    out["total"] = sum(out.values())
    return out


def _alembic_kind_dist(kind):
    def f(life_events, life_summary):
        out = {}
        for ev in life_events:
            if ev.get("e") == "alembic_ready" and str(ev.get("p", {}).get("kind", "")) == kind:
                r = str(ev.get("p", {}).get("result", ""))
                out[r] = out.get(r, 0.0) + 1.0
        if not out:
            return None
        out["total"] = sum(out.values())
        return out
    f.__doc__ = "Wyniki Alembiku dla rodzaju `%s` (pula vs data/alembic_table.json)." % kind
    return f


def alembic_started_n(life_events, life_summary):
    return float(sum(1 for ev in life_events if ev.get("e") == "alembic_started"))


def alembic_collected_souls(life_events, life_summary):
    return float(sum(float(ev.get("p", {}).get("souls", 0) or 0) for ev in life_events if ev.get("e") == "alembic_collected"))


def alembic_crystals(life_events, life_summary):
    return float(sum(1 for ev in life_events if ev.get("e") == "alembic_collected" and ev.get("p", {}).get("crystal")))


def alembic_idle_s(life_events, life_summary):
    """Czas pustych kotłów (s): Σ kotły × czas − Σ (start sączenia → odbiór/koniec życia). Kocioł kupiony liczy się od zakupu."""
    ts = _tick_s(life_events)
    end = _end_tick(life_events)
    owned = 0.0
    n_start = None
    busy = 0.0
    open_at = {}
    for ev in life_events:
        e, p, t = ev.get("e"), ev.get("p", {}), int(ev.get("t", 0))
        if e == "life_started":
            n_start = None
        elif e == "cauldron_bought":
            owned += (end - t) * ts
        elif e == "alembic_started":
            open_at[int(p.get("cauldron", 0))] = t
        elif e == "alembic_collected":
            c = int(p.get("cauldron", 0))
            if c in open_at:
                busy += (t - open_at.pop(c)) * ts
    for t in open_at.values():
        busy += (end - t) * ts
    lt = life_time_s(life_events, life_summary)
    if not lt:
        return None
    return round(max(0.0, lt + owned - busy), 2)


def choir_fill_s(life_events, life_summary):
    """Sekunda życia, gdy Chór pierwszy raz pełny (`choir_joined.members >= seats`); None = nigdy."""
    ts = _tick_s(life_events)
    for ev in life_events:
        if ev.get("e") == "choir_joined":
            p = ev.get("p", {})
            if int(p.get("members", 0)) >= int(p.get("seats", 99)):
                return round(int(ev.get("t", 0)) * ts, 2)
    return None


def choir_income_per_min(life_events, life_summary):
    return _per_min(_summary_num("choir_income_total")(life_events, life_summary), life_events, life_summary)


def choir_souls_share(life_events, life_summary):
    """Dochód Chóru / wszystkie Dusze życia."""
    c = _summary_num("choir_income_total")(life_events, life_summary)
    s = _summary_num("souls_total")(life_events, life_summary)
    return None if c is None or not s else round(c / s, 3)


def helper_waiting_share(life_events, life_summary):
    """`helper_waiting_s / helper_alive_s` (M6 §11.7: > 0,50 = pomocnik bezużyteczny). None – bez pomocników."""
    w = _summary_num("helper_waiting_s")(life_events, life_summary)
    a = _summary_num("helper_alive_s")(life_events, life_summary)
    return None if w is None or not a else round(w / a, 3)


def helpers_count_avg(life_events, life_summary):
    """Średnia liczba pomocników w życiu = helper_alive_s / czas życia."""
    a = _summary_num("helper_alive_s")(life_events, life_summary)
    lt = life_time_s(life_events, life_summary)
    return None if a is None or not lt else round(a / lt, 3)


def helper_fetch_failed(life_events, life_summary):
    """Drogi pomocnika bez położenia (gracz zabrał ofiarę / Maszyna zajęta) – `player_priority_hits`."""
    return float(sum(1 for ev in life_events if ev.get("e") == "helper_fetch_failed"))


def helper_has(life_events, life_summary):
    """1 – w życiu był choć jeden pomocnik."""
    m = _summary_num("helpers_max")(life_events, life_summary)
    return None if m is None else (1.0 if m > 0 else 0.0)


def recruit_first_s(life_events, life_summary):
    """Sekunda pierwszej rekrutacji (`helper_recruited`); None = brak (próg: duszny bez rekrutacji 10 min)."""
    ts = _tick_s(life_events)
    for ev in life_events:
        if ev.get("e") == "helper_recruited":
            return round(int(ev.get("t", 0)) * ts, 2)
    return None


def recruit_sand_s(life_events, life_summary):
    """Piasek wydany na rekrutację (`sand_removed {source: recruit}`)."""
    return round(sand_removed_by_source(life_events, life_summary).get("recruit", 0.0), 2)


def trial_points_helper_avg(life_events, life_summary):
    """Średnie `trial_resolved.helper_pts` (Spowiednik +, Kat −) po wszystkich Próbach."""
    pts = [float(ev.get("p", {}).get("helper_pts", 0) or 0) for ev in life_events if ev.get("e") == "trial_resolved"]
    return round(sum(pts) / len(pts), 3) if pts else None


def _trial_by_helper(cls):
    def f(life_events, life_summary):
        tr = [ev.get("p", {}) for ev in life_events if ev.get("e") == "trial_resolved"
              and str(ev.get("p", {}).get("helper_class", "")) == cls]
        return float(len(tr)) if tr else None
    return f


def _trial_rate_by_helper(cls):
    def f(life_events, life_summary):
        tr = [ev.get("p", {}) for ev in life_events if ev.get("e") == "trial_resolved"
              and str(ev.get("p", {}).get("helper_class", "")) == cls]
        return round(sum(1 for p in tr if p.get("survived")) / len(tr), 3) if tr else None
    return f


def _trial_sum_by_helper(cls, field):
    def f(life_events, life_summary):
        return round(sum(float((1 if ev["p"].get("survived") else 0) if field == "survived" else ev["p"].get(field, 0) or 0)
                         for ev in life_events if ev.get("e") == "trial_resolved"
                         and str(ev.get("p", {}).get("helper_class", "")) == cls), 4)
    return f


def placed_by_player(life_events, life_summary):
    return float(sum(1 for ev in life_events if ev.get("e") == "victim_placed"
                     and str(ev.get("p", {}).get("placed_by", ev.get("p", {}).get("by", "player"))) != "helper"))


def executioner_bonus_blood(life_events, life_summary):
    """Krew dzięki premii Kata (+15% do sumy premii): Σ łup × bonus/(1+suma premii) – przybliżenie z `helper_bonus_pct`."""
    tot = 0.0
    for ev in life_events:
        if ev.get("e") == "victim_died":
            p = ev.get("p", {})
            b = float(p.get("helper_bonus_pct", 0) or 0)
            if b > 0:
                blood = float(p.get("blood", 0) or 0)
                tot += blood * b / (1.0 + b)
    return round(tot, 1)


# ---------------------------------------------------------------- M7: Trofea, Haki, rzadcy, Naznaczeni, Tłum/Sito
# Zdarzenia: API.md §3 M7 (trophy_added/hung/burnt/auto_burnt, hook_bought, years_changed, years_stream_*,
# marked_resolved, chute_upgraded, rosary_*; victim_arrived/died/spared + rare_kind, marked, hooks_bonus_pct).
# Summary (§4.5): trophies_*, hooks_*, years_collected, years_by_source, years_lost_streams, crowd_level,
# sieve_level, victims_rolled, rare_victims {special, innocent}, marked_total, free_envelopes.

def _summary_dict(key):
    def f(life_events, life_summary):
        p = _settled(life_events) or {}
        v = p.get(key, life_summary.get(key))
        if not isinstance(v, dict):
            return None
        return {str(k): float(x) for k, x in v.items() if isinstance(x, (int, float))}
    f.__doc__ = "Pole słownikowe `%s` z `life_settled` (summary runnera)." % key
    return f


def _count(life_events, name, pred=None):
    return float(sum(1 for ev in life_events if ev.get("e") == name and (pred is None or pred(ev.get("p", {})))))


def trophy_choice_n(life_events, life_summary):
    """Los Trofeów: hang (`trophy_hung`), burn (`trophy_burnt` z tacy, auto false), unhang_burn (zdjęte z Haka i spalone –
    dodatkowo do hang), auto (`trophy_auto_burnt`), left (na tacy przy śmierci) + `total` (= `trophy_added`)."""
    added = _count(life_events, "trophy_added")
    if not added:
        return None
    hang = _count(life_events, "trophy_hung")
    auto = _count(life_events, "trophy_auto_burnt")
    burn = _count(life_events, "trophy_burnt", lambda p: not p.get("auto"))
    # zdjęte i spalone: od D83 pole `unhung` w `trophy_burnt` (Q-139 c); starsze dzienniki – Trofeum wcześniej na Haku
    hung_ids, unhang = set(), 0.0
    for ev in life_events:
        p = ev.get("p", {})
        if ev.get("e") == "trophy_hung":
            hung_ids.add(p.get("trophy"))
        elif ev.get("e") == "trophy_burnt" and (p.get("unhung") if "unhung" in p else p.get("trophy") in hung_ids):
            unhang += 1.0
    return {"hang": hang, "burn": burn - unhang, "unhang_burn": unhang, "auto": auto,
            "left": max(0.0, added - hang - (burn - unhang) - auto), "total": added}
    # udziały liczone od `total` (hang + burn + auto + left = total; unhang_burn to część hang)


def trophy_choice_share(life_events, life_summary):
    """Udziały `trophy_choice_n` (próg katalogu: hang lub burn > 80% u każdego bota = brak wyboru)."""
    c = trophy_choice_n(life_events, life_summary)
    if not c:
        return None
    tot = c.pop("total")
    return {k: round(v / tot, 3) for k, v in c.items()}


def trophy_auto_burnt_share(life_events, life_summary):
    """Auto-spalone / wszystkie Trofea (M7 §11.7: > 0,50 = gracz nie zagląda do Hakowni – UX)."""
    c = trophy_choice_n(life_events, life_summary)
    return None if not c else round(c["auto"] / c["total"], 3)


def trophy_sand_s(life_events, life_summary):
    """Piasek z Pieca (Σ `sand_added` ze źródłem `trophy:*` – zwykłe +0:20, Zegar +0:30, Różaniec fallback)."""
    return round(sum(float(ev["p"].get("amount_s", 0) or 0) for ev in life_events if ev.get("e") == "sand_added"
                     and str(ev.get("p", {}).get("source", "")).startswith("trophy:")), 2)


def _c3_group(src: str) -> str:
    """Źródło piasku w limicie C3 → grupa: kill / perk / trophy / crystal (P-050 A, Q-142)."""
    src = str(src)
    for g in ("perk", "trophy", "crystal"):
        if src.startswith(g + ":"):
            return g
    return src or "?"


def _burns_with_sand(life_events):
    return [ev.get("p", {}) for ev in life_events if ev.get("e") == "trophy_burnt"
            and float(ev.get("p", {}).get("sand_requested_s", 0) or 0) > 0]


def trophy_sand_requested_s(life_events, life_summary):
    """Piasek z Pieca przed limitem C3 (Σ `trophy_burnt.sand_requested_s`; P-050 A)."""
    b = _burns_with_sand(life_events)
    return round(sum(float(p.get("sand_requested_s", 0) or 0) for p in b), 2) if b else None


def trophy_sand_capped_s(life_events, life_summary):
    """Piasek z Pieca ucięty limitem C3 (Σ requested − `sand_s`; P-050 A)."""
    b = _burns_with_sand(life_events)
    if not b:
        return None
    return round(sum(max(0.0, float(p.get("sand_requested_s", 0) or 0) - float(p.get("sand_s", 0) or 0)) for p in b), 2)


def trophy_burn_capped_n(life_events, life_summary):
    """Spalenia z piaskiem: full (0 s – cały limit wyczerpany), partial (ucięte częściowo), ok (pełny piasek), n."""
    b = _burns_with_sand(life_events)
    if not b:
        return None
    full = sum(1 for p in b if p.get("sand_capped") and float(p.get("sand_s", 0) or 0) <= 0)
    part = sum(1 for p in b if p.get("sand_capped") and float(p.get("sand_s", 0) or 0) > 0)
    return {"full": float(full), "partial": float(part), "ok": float(len(b) - full - part), "n": float(len(b))}


def trophy_burn_capped_share(life_events, life_summary):
    """Udział spaleń z piaskiem uciętych limitem C3 (całkiem albo częściowo; `trophy_burnt.sand_capped`)."""
    b = _burns_with_sand(life_events)
    return round(sum(1 for p in b if p.get("sand_capped")) / len(b), 3) if b else None


def trophy_sand_capped_share(life_events, life_summary):
    """Sekundy z Pieca ucięte / sekundy żądane (ile Pieca zjada limit C3)."""
    r = trophy_sand_requested_s(life_events, life_summary)
    return round(trophy_sand_capped_s(life_events, life_summary) / r, 3) if r else None


def kill_bonus_capped_by_source(life_events, life_summary):
    """Zdarzenia `kill_bonus_capped` (limit wyczerpany do zera) po grupie źródła: kill / perk / trophy / crystal."""
    out = {}
    for ev in life_events:
        if ev.get("e") == "kill_bonus_capped":
            g = _c3_group(ev.get("p", {}).get("source", "?"))
            out[g] = out.get(g, 0.0) + 1.0
    return out or None


def kill_bonus_capped_s_by_source(life_events, life_summary):
    """Sekundy odrzucone w `kill_bonus_capped` (Σ `requested_s`) po grupie źródła."""
    out = {}
    for ev in life_events:
        if ev.get("e") == "kill_bonus_capped":
            p = ev.get("p", {})
            g = _c3_group(p.get("source", "?"))
            out[g] = round(out.get(g, 0.0) + float(p.get("requested_s", 0) or 0), 2)
    return out or None


def c3_sand_by_source(life_events, life_summary):
    """Piasek faktycznie dodany ze źródeł limitu C3 (`sand_added`: kill, trophy:*, crystal:quartz) po grupie. Bez `perk:*` –
    `sand_added` nie mówi, czy perk był w limicie (borrowed_minute / clockwork_heart są poza C3; perki na victim_died – w)."""
    out = {}
    for src, v in _by_source(life_events, "sand_added").items():
        if src == "kill" or src.startswith(("trophy:", "crystal:quartz")):
            g = _c3_group(src)
            out[g] = round(out.get(g, 0.0) + v, 2)
    return out or None


def quartz_sand_s(life_events, life_summary):
    """Piasek z Kwarcu w Pokucie (`sand_added.source = crystal:quartz`; Q-142)."""
    return _by_source(life_events, "sand_added").get("crystal:quartz", 0.0)


def hooks_bonus_avg(life_events, life_summary):
    """Średnia premia Haków przy zabójstwie z Krwią (`victim_died.hooks_bonus_pct`, blood > 0)."""
    v = [float(ev["p"].get("hooks_bonus_pct", 0) or 0) for ev in life_events if ev.get("e") == "victim_died"
         and float(ev.get("p", {}).get("blood", 0) or 0) > 0]
    return round(sum(v) / len(v), 4) if v else None


def hooks_blood_est(life_events, life_summary):
    """Krew dzięki Hakom (przybliżenie dolne): Σ blood × h / (1 + h + Kat + Seria) – reszta premii (Passa, Grzech,
    Granat) nieznana w payloadzie. Dokładnie: A/B `trophies.hook_bonus` na tych samych seedach."""
    tot = 0.0
    for ev in life_events:
        if ev.get("e") != "victim_died":
            continue
        p = ev.get("p", {})
        h = float(p.get("hooks_bonus_pct", 0) or 0)
        if h > 0:
            other = float(p.get("helper_bonus_pct", 0) or 0) + float(p.get("series_bonus_pct", 0) or 0)
            tot += float(p.get("blood", 0) or 0) * h / (1.0 + h + other)
    return round(tot, 1)


def hook_blood_spent(life_events, life_summary):
    """Krew wydana na Haki (Σ `hook_bought.price`)."""
    return float(sum(float(ev["p"].get("price", 0) or 0) for ev in life_events if ev.get("e") == "hook_bought"))


def rare_victims_total(life_events, life_summary):
    """Rzadcy w życiu (summary `rare_victims` special + innocent)."""
    d = _summary_dict("rare_victims")(life_events, life_summary)
    return None if d is None else float(sum(d.values()))


def _rare_arrived(kind):
    def f(life_events, life_summary):
        return _count(life_events, "victim_arrived", lambda p: str(p.get("rare_kind", "")) == kind)
    f.__doc__ = "Przybyli rzadcy rodzaju `%s` (`victim_arrived.rare_kind`)." % kind
    return f


def _rare_outcome(kind, name):
    def f(life_events, life_summary):
        return _count(life_events, name, lambda p: str(p.get("rare_kind", "")) == kind)
    f.__doc__ = "`%s` z `rare_kind = %s`." % (name, kind)
    return f


def _kill_share(kind):
    def f(life_events, life_summary):
        k = _count(life_events, "victim_died", lambda p: str(p.get("rare_kind", "")) == kind)
        s = _count(life_events, "victim_spared", lambda p: str(p.get("rare_kind", "")) == kind)
        return None if k + s == 0 else round(k / (k + s), 3)
    f.__doc__ = "Udział zabitych wśród rozstrzygniętych `%s` (próg katalogu: > 0,80 jedna strona)." % kind
    return f


def marked_regular(life_events, life_summary):
    """Mianownik szansy Naznaczonego: zwykli (nie rzadcy) = `victims_rolled` − rzadcy (rzadcy nie bywają Naznaczeni)."""
    n = _summary_num("victims_rolled")(life_events, life_summary)
    r = rare_victims_total(life_events, life_summary)
    return None if n is None else n - (r or 0.0)


def marked_outcome_n(life_events, life_summary):
    """`marked_resolved.outcome`: kill / spare / lost (Pokuta) + total."""
    out = {"kill": 0.0, "spare": 0.0, "lost": 0.0}
    for ev in life_events:
        if ev.get("e") == "marked_resolved":
            o = str(ev.get("p", {}).get("outcome", "?"))
            out[o] = out.get(o, 0.0) + 1.0
    out["total"] = sum(out.values())
    return out if out["total"] else None


def marked_kill_share(life_events, life_summary):
    c = marked_outcome_n(life_events, life_summary)
    return None if not c else round(c["kill"] / c["total"], 3)


def marked_gap_max(life_events, life_summary):
    """Najdłuższa susza: najwięcej zwykłych ofiar pod rząd bez Naznaczonego (`victim_arrived` source chute/start,
    rare_kind pusty). Test M7: < 40."""
    best = cur = 0
    for ev in life_events:
        if ev.get("e") != "victim_arrived":
            continue
        p = ev.get("p", {})
        if str(p.get("rare_kind", "")):
            continue
        if p.get("marked"):
            cur = 0
        else:
            cur += 1
            best = max(best, cur)
    return float(best)


def years_from_marked(life_events, life_summary):
    """Lata ze źródeł Naznaczonych (marked_kill, marked_spare, trophy:marked_hourglass) – w M7 = wszystkie Lata."""
    d = _summary_dict("years_by_source")(life_events, life_summary) or {}
    return float(sum(v for k, v in d.items() if k.startswith("marked") or k == "trophy:marked_hourglass"))


def years_per_min(life_events, life_summary):
    return _per_min(_summary_num("years_collected")(life_events, life_summary), life_events, life_summary)


def years_source_share(life_events, life_summary):
    """Udział źródeł Lat (`years_by_source` / `years_collected`). M9: jedno źródło ≤ 10% Progu."""
    d = _summary_dict("years_by_source")(life_events, life_summary)
    tot = _summary_num("years_collected")(life_events, life_summary)
    if not d or not tot:
        return None
    return {k: round(v / tot, 3) for k, v in d.items()}


def _upgrade_first_s(path):
    def f(life_events, life_summary):
        ts = _tick_s(life_events)
        for ev in life_events:
            if ev.get("e") == "chute_upgraded" and str(ev.get("p", {}).get("path", "")) == path:
                return round(int(ev.get("t", 0)) * ts, 2)
        return None
    f.__doc__ = "Sekunda pierwszego zakupu `%s` (`chute_upgraded`); None = brak." % path
    return f


def _chute_levels(life_events):
    """[(tick_od, crowd, sieve, value_mult)] od `life_started` – zmiany z `chute_upgraded`."""
    t0 = next((int(ev.get("t", 0)) for ev in life_events if ev.get("e") == "life_started"), 0)
    seq = [(t0, 0, 0, 1.0)]
    vm = {"crowd": 1.0, "sieve": 1.0}
    for ev in life_events:
        if ev.get("e") == "chute_upgraded":
            p = ev.get("p", {})
            vm[str(p.get("path", ""))] = float(p.get("value_mult", 1.0) or 1.0)
            seq.append((int(ev.get("t", 0)), int(p.get("crowd_level", 0)), int(p.get("sieve_level", 0)),
                        vm["crowd"] * vm["sieve"]))
    return seq


def value_mult_effective(life_events, life_summary):
    """Mnożnik wyceny Zsypu (Tłum × Sito) uśredniony po czasie życia."""
    seq = _chute_levels(life_events)
    end = _end_tick(life_events)
    tot = w = 0.0
    for i, (t, c, s, vm) in enumerate(seq):
        t1 = seq[i + 1][0] if i + 1 < len(seq) else end
        tot += vm * max(0, t1 - t)
        w += max(0, t1 - t)
    return round(tot / w, 3) if w else None


def victims_per_min_by_crowd(life_events, life_summary):
    """Przybyłe ofiary na minutę wg poziomu Tłumu (`victim_arrived` z Zsypu w czasie na poziomie)."""
    seq = _chute_levels(life_events)
    end = _end_tick(life_events)
    ts = _tick_s(life_events)
    out = {}
    for i, (t, c, s, vm) in enumerate(seq):
        t1 = seq[i + 1][0] if i + 1 < len(seq) else end
        n = sum(1 for ev in life_events if ev.get("e") == "victim_arrived" and t <= int(ev.get("t", 0)) < t1)
        dur = (t1 - t) * ts
        key = str(c)
        a = out.setdefault(key, [0.0, 0.0])
        a[0] += n
        a[1] += dur
    return {k: round(v[0] * 60.0 / v[1], 2) for k, v in out.items() if v[1] >= 30.0} or None


def choir_special_income(life_events, life_summary):
    """Dochód Szczególnych w Chórze wg źródła `choir:<special>`: piasek (s), Dusze, Złom (Kowal przez currency?)."""
    out = {}
    for ev in life_events:
        p = ev.get("p", {})
        src = str(p.get("source", ""))
        if not src.startswith("choir:"):
            continue
        if ev.get("e") == "sand_added":
            k = "%s.sand_s" % src[6:]
            out[k] = round(out.get(k, 0.0) + float(p.get("amount_s", 0) or 0), 2)
        elif ev.get("e") == "currency_changed" and float(p.get("delta", 0) or 0) > 0:
            k = "%s.%s" % (src[6:], p.get("currency", "?"))
            out[k] = out.get(k, 0.0) + float(p["delta"])
    return out or None


def usurer_cap_hits(life_events, life_summary):
    """Wypłaty Lichwiarza równe limitowi (25) / wszystkie wypłaty – czy cap gryzie (None = brak Lichwiarza)."""
    v = [float(ev["p"].get("delta", 0) or 0) for ev in life_events if ev.get("e") == "currency_changed"
         and str(ev.get("p", {}).get("source", "")) == "choir:usurer" and float(ev["p"].get("delta", 0) or 0) > 0]
    return None if not v else round(sum(1 for x in v if x >= 25) / len(v), 3)


def specials_in_choir(life_events, life_summary):
    """Szczególni, którzy usiedli w Chórze (`choir_joined.kind = special`)."""
    return _count(life_events, "choir_joined", lambda p: str(p.get("kind", "")) == "special")


def helper_took_rare(life_events, life_summary):
    """Ofiary rzadkie położone przez pomocnika (`victim_placed.placed_by = helper` × `victim_arrived.rare`). Ma być 0."""
    rare = {int(ev["p"].get("victim", ev["p"].get("id", -1))) for ev in life_events if ev.get("e") == "victim_arrived"
            and ev.get("p", {}).get("rare")}
    return float(sum(1 for ev in life_events if ev.get("e") == "victim_placed"
                     and str(ev.get("p", {}).get("placed_by", "")) == "helper"
                     and int(ev["p"].get("victim", -1)) in rare))


def rosary_used_n(life_events, life_summary):
    return _count(life_events, "rosary_used")


def trophy_special_scars(life_events, life_summary):
    """Blizny znalezione ze spalenia specjalnego Trofeum (`scar_found.source = trophy_special`)."""
    return float(sum(float(ev["p"].get("amount", 1) or 1) for ev in life_events if ev.get("e") == "scar_found"
                     and str(ev.get("p", {}).get("source", "")) == "trophy_special"))



# ---------------------------------------------------------------- M8: Koperty, Karty Losu, Ręka, Drobny Druk, demon
# Zdarzenia: docs/mechaniki/API.md §3 (envelope_bought/torn/rerolled/taken/closed, card_revealed/picked/burned/applied/
# fallback/shielded/to_hand/played, hand_full, fine_print_offered/signed/refused/expired, demon_offer_shown/expired,
# demon_comment, charge_used, machine_stalled/doomed, victim_summoned, rings_shuffled); summary §4.6.
# Zawartość Koperty (`envelope_torn.cards`, `envelope_rerolled.after`, pole `rolled`) jest TYLKO w dzienniku (E2/D106)
# – metryki z niej liczą rozkład vs wagi z danych; bot jej nie widzi (snapshot pokazuje zakryte karty).

ENVELOPE_KINDS = ("grey", "red", "ash", "black", "fine_print")
CURSE_WINDOW_S = 30.0  # kamień M8 §11.7: `curse_deaths` = śmierć ≤ 30 s po przekleństwie


def _env_draws(life_events):
    """Lista losowań kart: (rodzaj Koperty, karta-słownik z dziennika, źródło torn|reroll|offer). Drobny Druk:
    `fine_print_offered.cards` (oferta = losowanie; podpis tylko je przyjmuje)."""
    out = []
    for ev in life_events:
        n, p = ev.get("e"), ev.get("p", {})
        if n == "envelope_torn" and str(p.get("envelope")) != "fine_print":
            for c in p.get("cards") or []:
                out.append((str(p.get("envelope")), c, "torn"))
        elif n == "envelope_rerolled":
            for c in p.get("after") or []:
                out.append((str(p.get("envelope")), c, "reroll"))
        elif n == "fine_print_offered":
            for c in p.get("cards") or []:
                out.append(("fine_print", c, "offer"))
    return out


def life_n(life_events, life_summary):
    """1 na życie – mianownik pul „udział żyć” (np. `gamble_death / life_n`)."""
    return 1.0


def envelopes_bought_n(life_events, life_summary):
    """Kupione Koperty (z darmowymi z Talii) – `envelope_bought`."""
    return _count(life_events, "envelope_bought")


def envelopes_by_kind(life_events, life_summary):
    """Koperty wg rodzaju (`envelope_bought.envelope`, z darmowymi)."""
    out = {}
    for ev in life_events:
        if ev.get("e") == "envelope_bought":
            k = str(ev["p"].get("envelope"))
            out[k] = out.get(k, 0.0) + 1.0
    return out


def envelopes_free_n(life_events, life_summary):
    """Darmowe Koperty z Talii (`envelope_bought.free`)."""
    return _count(life_events, "envelope_bought", lambda p: bool(p.get("free")))


def envelope_spent(life_events, life_summary):
    """Wydatki na Koperty: {blood, souls, sand_s} z `envelope_bought.price` (bez darmowych)."""
    out = {"blood": 0.0, "souls": 0.0, "sand_s": 0.0}
    for ev in life_events:
        if ev.get("e") == "envelope_bought" and not ev["p"].get("free"):
            for k, v in (ev["p"].get("price") or {}).items():
                if isinstance(v, (int, float)):
                    out[k] = out.get(k, 0.0) + float(v)
    return out


def env_cards_n(life_events, life_summary):
    """Wylosowane karty wg Koperty (torn + reroll; Drobny Druk – oferty)."""
    out = {}
    for kind, c, _src in _env_draws(life_events):
        out[kind] = out.get(kind, 0.0) + 1.0
    return out


def env_rolled(life_events, life_summary):
    """Rozkład wylosowanej rzadkości (`rolled` – przed zejściem do sąsiedniego kubełka) wg Koperty i dobra/zła:
    klucz `<koperta>.g<r>` / `<koperta>.b<r>` – do pul „rozkład vs wagi” (EnvelopeDef.rarity_weights / bad_rarity_weights)."""
    out = {}
    for kind, c, _src in _env_draws(life_events):
        k = "%s.%s%d" % (kind, "b" if c.get("bad") else "g", int(c.get("rolled", c.get("rarity", 0)) or 0))
        out[k] = out.get(k, 0.0) + 1.0
    return out


def env_bad_n(life_events, life_summary):
    """Złe karty wg Koperty (losowania)."""
    out = {}
    for kind, c, _src in _env_draws(life_events):
        if c.get("bad"):
            out[kind] = out.get(kind, 0.0) + 1.0
    return out


def env_rarity_shift_n(life_events, life_summary):
    """Karty, których rzadkość ≠ `rolled` (pusty kubełek → sąsiedni) wg Koperty – reguła głębokości D107."""
    out = {}
    for kind, c, _src in _env_draws(life_events):
        if "rolled" in c and int(c.get("rolled") or 0) != int(c.get("rarity") or 0):
            out[kind] = out.get(kind, 0.0) + 1.0
    return out


def black_outcome(life_events, life_summary):
    """Czarna: {bad, good, r7} z pierwszego losowania (torn; reroll osobno w `env_rolled`)."""
    out = {"bad": 0.0, "good": 0.0, "r7": 0.0}
    for kind, c, src in _env_draws(life_events):
        if kind == "black" and src == "torn":
            if c.get("bad"):
                out["bad"] += 1
            elif int(c.get("rarity") or 0) >= 7:
                out["r7"] += 1
            else:
                out["good"] += 1
    return out


def cards_drawn(life_events, life_summary):
    """Licznik wylosowań każdej karty (id) – martwe karty (0 w 10 000 Kopert), dominujące; tylko scenariusze stresu
    z `sumy`."""
    out = {}
    for _kind, c, _src in _env_draws(life_events):
        k = str(c.get("card"))
        out[k] = out.get(k, 0.0) + 1.0
    return out


def _repeat_pairs(life_events):
    """(powtórki, karty) – karta w Kopercie, która była w poprzedniej Kopercie tego samego rodzaju (to samo życie;
    D107 `recent_exclusion`). Liczy tylko Koperty, które mają poprzednika."""
    last = {}
    rep = tot = 0
    for ev in life_events:
        n, p = ev.get("e"), ev.get("p", {})
        if n == "envelope_torn" and str(p.get("envelope")) != "fine_print":
            kind = str(p.get("envelope"))
            ids = [str(c.get("card")) for c in p.get("cards") or []]
            if kind in last:
                tot += len(ids)
                rep += sum(1 for i in ids if i in last[kind])
            last[kind] = set(ids)
    return rep, tot


def card_repeat_n(life_events, life_summary):
    """Powtórki karty z poprzedniej Koperty tego rodzaju (D107: > 40% kart = alarm)."""
    return float(_repeat_pairs(life_events)[0])


def card_repeat_base_n(life_events, life_summary):
    """Mianownik `card_repeat_rate`: karty w Kopertach, które mają poprzednika tego rodzaju."""
    return float(_repeat_pairs(life_events)[1])


def card_repeat_rate(life_events, life_summary):
    """Udział kart powtórzonych z poprzedniej Koperty tego rodzaju (None – brak drugiej Koperty)."""
    rep, tot = _repeat_pairs(life_events)
    return None if tot == 0 else rep / float(tot)


def _ledger(life_events):
    """Księga Kopert: wpływy bezpośrednie z kart wg rodzaju Koperty – piasek (s), Krew, Dusze, Złom, Lata.
    Źródło `card:<id>` → Koperta, z której karta przyszła (sesja otwarta albo ostatnia z tą kartą – Ręka, Pożyczka);
    `curse` → otwarta sesja albo ostatnia zła karta. Wzmocnienia (ładunki, mnożniki łupu) – pośrednio, tylko A/B życia."""
    cur = None
    card_env = {}
    last_bad_env = "other"
    out = {}

    def add(kind, cur_name, v):
        d = out.setdefault(kind, {})
        d[cur_name] = d.get(cur_name, 0.0) + v

    for ev in life_events:
        n, p = ev.get("e"), ev.get("p", {})
        if n == "envelope_torn":
            cur = str(p.get("envelope"))
            for c in p.get("cards") or []:
                card_env[str(c.get("card"))] = cur
        elif n == "envelope_rerolled":
            for c in p.get("after") or []:
                card_env[str(c.get("card"))] = str(p.get("envelope"))
        elif n == "fine_print_offered":
            for c in p.get("cards") or []:
                card_env[str(c.get("card"))] = "fine_print"
        elif n == "envelope_closed":
            cur = None
        elif n == "card_applied" and p.get("is_bad"):
            last_bad_env = card_env.get(str(p.get("card")), cur or "other")
        elif n in ("sand_added", "sand_removed", "currency_changed", "years_changed"):
            src = str(p.get("source", ""))
            if src.startswith("card:"):
                kind = card_env.get(src[5:], cur or "other")
            elif src == "curse":
                kind = cur or last_bad_env
            else:
                continue
            if n == "sand_added":
                add(kind, "sand_s", float(p.get("amount_s", 0) or 0))
            elif n == "sand_removed":
                add(kind, "sand_s", -float(p.get("amount_s", 0) or 0))
            elif n == "years_changed":
                add(kind, "years", float(p.get("delta", 0) or 0))
            else:
                add(kind, str(p.get("currency")), float(p.get("delta", 0) or 0))
    return out


def _ledger_metric(field):
    def f(life_events, life_summary):
        return {k: v.get(field, 0.0) for k, v in _ledger(life_events).items()}
    f.__doc__ = "Wpływ bezpośredni kart (`%s`) wg rodzaju Koperty (księga `_ledger`)." % field
    return f


def card_sand_s(life_events, life_summary):
    """Netto piasek z kart (s, wszystkie Koperty) – `sand_added/removed` ze źródłem `card:*` i `curse`."""
    return sum(v.get("sand_s", 0.0) for v in _ledger(life_events).values())


def gamble_sand_share(life_events, life_summary):
    """Udział piasku z kart (netto, ≥ 0) w długości życia – „udział hazardu w czasie” (cel < 30%)."""
    L = life_length_s(life_events, life_summary)
    if not L:
        return None
    return max(0.0, card_sand_s(life_events, life_summary)) / L


def _bad_applied_times(life_events):
    ts = _tick_s(life_events)
    return [int(ev.get("t", 0)) * ts for ev in life_events
            if ev.get("e") == "card_applied" and ev.get("p", {}).get("is_bad") and ev.get("p", {}).get("ok", True)]


def curses_applied_n(life_events, life_summary):
    """Złe karty, które zadziałały (`card_applied.is_bad`, `ok`; bez zatrzymanych Lakiem/Wax Seal)."""
    return float(len(_bad_applied_times(life_events)))


def cards_shielded_n(life_events, life_summary):
    """Złe karty zatrzymane tarczą (Lak D109, Wax Seal) – `card_shielded`."""
    return _count(life_events, "card_shielded")


def curse_near_death(life_events, life_summary):
    """1 = zła karta zadziałała ≤ 30 s przed końcem życia (zbieżność w czasie – przy ~5 klątwach na życie ~25% żyć
    nawet bez wpływu; tylko obserwacja, porównuj z `curse_death`)."""
    if not life_events:
        return None
    end = _end_tick(life_events) * _tick_s(life_events)
    return 1.0 if any(0 <= end - x <= CURSE_WINDOW_S for x in _bad_applied_times(life_events)) else 0.0


def _curse_sand_events(life_events):
    """(czas s, utracony piasek) – piasek zabrany wprost przez przekleństwo: `sand_removed.source` = `curse` albo
    `card:<zła karta>` (Pożyczka, Głód Demona, Sypki Piasek…)."""
    ts = _tick_s(life_events)
    bad_ids = set()
    for ev in life_events:
        if ev.get("e") in ("envelope_torn", "fine_print_offered"):
            for c in ev.get("p", {}).get("cards") or []:
                if c.get("bad"):
                    bad_ids.add(str(c.get("card")))
        elif ev.get("e") == "envelope_rerolled":
            for c in ev.get("p", {}).get("after") or []:
                if c.get("bad"):
                    bad_ids.add(str(c.get("card")))
    out = []
    for ev in life_events:
        if ev.get("e") != "sand_removed":
            continue
        src = str(ev.get("p", {}).get("source", ""))
        if src == "curse" or (src.startswith("card:") and src[5:] in bad_ids):
            out.append((int(ev.get("t", 0)) * ts, float(ev["p"].get("amount_s", 0) or 0)))
    return out


def curse_death(life_events, life_summary):
    """1 = przekleństwo zabrało piasek ≤ 30 s przed końcem życia i ta strata ≥ czas, który został do końca – bez niej
    życie trwałoby dłużej niż okno (kamień §11.7 `curse_deaths`; próg alarmu 5% żyć). Klątwy pośrednie (wolniejsze
    Maszyny, mniej łupu) – tylko A/B życia."""
    if not life_events:
        return None
    end = _end_tick(life_events) * _tick_s(life_events)
    for t, amt in _curse_sand_events(life_events):
        if 0 <= end - t <= CURSE_WINDOW_S and amt >= end - t:
            return 1.0
    return 0.0


def curse_sand_lost_s(life_events, life_summary):
    """Piasek zabrany wprost przez przekleństwa (`curse` i `card:<zła karta>`)."""
    return float(sum(a for _t, a in _curse_sand_events(life_events)))


def gamble_death(life_events, life_summary):
    """1 = hazard zabrał piasek ≤ 30 s przed końcem i ta strata ≥ czas do końca (bez niej życie trwałoby dłużej):
    cena Czarnej w piasku albo przekleństwo (`curse_death`, w tym zła karta Drobnego Druku) – `lives_ended_by_gamble`,
    cel D7: < 30% żyć hazardzisty."""
    if not life_events:
        return None
    ts = _tick_s(life_events)
    end = _end_tick(life_events) * ts
    for ev in life_events:
        n, p = ev.get("e"), ev.get("p", {})
        if n == "envelope_bought" and str(p.get("envelope")) == "black" and not p.get("free"):
            # Czarna: cena w piasku zabrana ≤ 30 s przed końcem i ≥ pozostały czas (bez zakupu życie trwałoby dłużej)
            t = int(ev.get("t", 0)) * ts
            if 0 <= end - t <= CURSE_WINDOW_S and float((p.get("price") or {}).get("sand_s", 0)) >= end - t:
                return 1.0
    return curse_death(life_events, life_summary) or 0.0


def hand_added_n(life_events, life_summary):
    """Karty na Rękę (`card_to_hand`)."""
    return _count(life_events, "card_to_hand")


def hand_played_n(life_events, life_summary):
    """Zagrane karty z Ręki (`card_played`)."""
    return _count(life_events, "card_played")


def hand_burnt_n(life_events, life_summary):
    """Karty spalone przy pełnej Ręce (`card_burned.reason = hand_full`)."""
    return _count(life_events, "card_burned", lambda p: str(p.get("reason")) == "hand_full")


def card_play_rate(life_events, life_summary):
    """Zagrane / dodane na Rękę (None – nic nie trafiło na Rękę)."""
    a = hand_added_n(life_events, life_summary)
    return None if not a else hand_played_n(life_events, life_summary) / a


def hand_full_n(life_events, life_summary):
    """TAKE przy pełnej Ręce (`hand_full`)."""
    return _count(life_events, "hand_full")


def fine_print_n(life_events, life_summary):
    """Drobny Druk: {offered, signed, refused, expired} z dziennika."""
    return {k: _count(life_events, "fine_print_" + k) for k in ("offered", "signed", "refused", "expired")}


def fine_print_sign_rate(life_events, life_summary):
    """Podpisane / oferowane (None – brak oferty). 0% albo 100% u wszystkich = decyzja nieciekawa (kamień §11.7)."""
    o = _count(life_events, "fine_print_offered")
    return None if not o else _count(life_events, "fine_print_signed") / o


def fine_print_seals(life_events, life_summary):
    """Rozkład pieczęci ofert Drobnego Druku: {s1, s2, s3}."""
    out = {"s1": 0.0, "s2": 0.0, "s3": 0.0}
    for ev in life_events:
        if ev.get("e") == "fine_print_offered":
            k = "s%d" % int(ev["p"].get("seals", 0) or 0)
            out[k] = out.get(k, 0.0) + 1.0
    return out


def rerolls_n(life_events, life_summary):
    """REROLL wg kontekstu (D110): {before_reveal, after_reveal}."""
    out = {"before_reveal": 0.0, "after_reveal": 0.0}
    for ev in life_events:
        if ev.get("e") == "envelope_rerolled":
            k = str(ev["p"].get("reroll_context"))
            out[k] = out.get(k, 0.0) + 1.0
    return out


def reroll_bad_avoided(life_events, life_summary):
    """Σ (złe karty przed − po) przy REROLL – ile przekleństw zdjął Free Reroll (D110)."""
    v = 0.0
    for ev in life_events:
        if ev.get("e") == "envelope_rerolled":
            b = sum(1 for c in ev["p"].get("before") or [] if c.get("bad"))
            a = sum(1 for c in ev["p"].get("after") or [] if c.get("bad"))
            v += b - a
    return v


def demon_offers_n(life_events, life_summary):
    """Oferty demona wg typu (`demon_offer_shown`; od 21.12.2026 tylko `fine_print` – oferta schematu usunięta)."""
    out = {"fine_print": 0.0}
    for ev in life_events:
        if ev.get("e") == "demon_offer_shown":
            k = str(ev["p"].get("type"))
            out[k] = out.get(k, 0.0) + 1.0
    return out


def charges_used(life_events, life_summary):
    """Zużyte ładunki kart wg `on` (`charge_used`)."""
    out = {}
    for ev in life_events:
        if ev.get("e") == "charge_used":
            k = str(ev["p"].get("on"))
            out[k] = out.get(k, 0.0) + 1.0
    return out


def m8_events_n(life_events, life_summary):
    """Zdarzenia efektów kart: {machine_stalled, machine_doomed, victim_summoned, rings_shuffled, card_fallback,
    key_from_card}."""
    out = {k: _count(life_events, k) for k in ("machine_stalled", "machine_doomed", "victim_summoned",
                                               "rings_shuffled", "card_fallback")}
    out["key_from_card"] = _count(life_events, "key_gained", lambda p: str(p.get("source", "")).startswith("card:"))
    return out


def ash_pick(life_events, life_summary):
    """Popielata: {picks, clause, top_rarity} – wybór z klauzulą i wybór najwyższej rzadkości (`card_picked`)."""
    out = {"picks": 0.0, "clause": 0.0}
    for ev in life_events:
        if ev.get("e") == "card_picked":
            out["picks"] += 1
            if ev["p"].get("clause"):
                out["clause"] += 1
    return out


def blessings_by_id(life_events, life_summary):
    """Łaski wzięte w życiu (summary `blessings`)."""
    p = _settled(life_events) or {}
    v = p.get("blessings", life_summary.get("blessings"))
    return {str(k): float(x) for k, x in (v or {}).items()} if isinstance(v, dict) else None



# ---------------------------------------------------------------- M9: Lata, Niepokój, Kajdany, Scena, wygrana
# Zdarzenia API.md §3.x M9, summary §4.7. Źródła lat (`years_changed.source`): time, marked_kill, marked_spare,
# counter:tribute, tribute (Z24), blood_hour, key, card:<id>, trophy:marked_hourglass, shackle:year_thief (−),
# demon_scene (−), wydatki (counter:seal/break_shackle/last_chance, reroll_offer – w summary jako `spent`).

_YEARS_GROUPS = (
    ("time", lambda s: s == "time"),
    ("marked", lambda s: s.startswith("marked") or s == "trophy:marked_hourglass"),
    ("tribute", lambda s: s in ("tribute", "counter:tribute")),
    ("blood_hour", lambda s: s == "blood_hour"),
    ("cards", lambda s: s.startswith("card:")),
        ("key", lambda s: s == "key"),
)


def _years_gain_by_source(life_events, life_summary):
    """Lata ZDOBYTE per źródło (tylko dodatnie `years_changed.delta`, bez wydatków, kart ujemnych i Sceny)."""
    out = {}
    seen = False
    for ev in life_events:
        if ev.get("e") != "years_changed":
            continue
        seen = True
        p = ev.get("p", {})
        d = float(p.get("delta", 0) or 0)
        if d > 0:
            src = str(p.get("source", ""))
            out[src] = out.get(src, 0.0) + d
    if seen:
        return out
    d = _summary_dict("years_by_source")(life_events, life_summary)  # awaryjnie (bez dziennika)
    return None if d is None else {k: v for k, v in d.items() if v > 0 and k != "spent"}


def years_gained(life_events, life_summary):
    """Σ lat zdobytych w życiu (dodatnie zmiany; bez wydatków i odjęć) – mianownik udziału źródeł."""
    d = _years_gain_by_source(life_events, life_summary)
    return None if d is None else round(sum(d.values()), 2)


def years_gain_by_group(life_events, life_summary):
    """Lata zdobyte w grupach: time / marked (zabicie, ocalenie, Klepsydra) / tribute / blood_hour / cards /
    key / other – docelowy podział (mechaniki/11 §2: krwawy czas ~40, Naznaczeni ~30, Danina+KG ~20, hazard ~10)."""
    d = _years_gain_by_source(life_events, life_summary)
    if d is None:
        return None
    out = {g: 0.0 for g, _ in _YEARS_GROUPS}
    out["other"] = 0.0
    for src, v in d.items():
        for g, pred in _YEARS_GROUPS:
            if pred(src):
                out[g] += v
                break
        else:
            out["other"] += v
    return {k: round(v, 2) for k, v in out.items()}


def years_gain_share(life_events, life_summary):
    """Udział grup źródeł w latach zdobytych (`years_gain_by_group` / `years_gained`)."""
    d = years_gain_by_group(life_events, life_summary)
    if not d:
        return None
    tot = sum(d.values())
    return {k: round(v / tot, 3) for k, v in d.items()} if tot > 0 else None


def years_marked_per_min(life_events, life_summary):
    """Lata z Naznaczonych na minutę życia (P-045: cel ok. 0,6–0,75/min; ~30 lat na run 40–50 min)."""
    d = years_gain_by_group(life_events, life_summary)
    return None if d is None else _per_min(d["marked"], life_events, life_summary)


def years_time_per_min(life_events, life_summary):
    d = years_gain_by_group(life_events, life_summary)
    return None if d is None else _per_min(d["time"], life_events, life_summary)


def years_gained_per_min(life_events, life_summary):
    return _per_min(years_gained(life_events, life_summary), life_events, life_summary)


def years_over_cap_n(life_events, life_summary):
    """L2: zmiany lat spoza czasu z `over_cap` (naraz > years.source_cap_pct × Próg) – ma być 0."""
    return _count(life_events, "years_changed", lambda p: bool(p.get("over_cap", False)))


def years_max_single_pct(life_events, life_summary):
    """Największy jednorazowy przyrost lat spoza czasu jako % Progu (L2: ≤ 10)."""
    best = None
    for ev in life_events:
        if ev.get("e") != "years_changed":
            continue
        p = ev.get("p", {})
        if str(p.get("source", "")) == "time":
            continue
        d, thr = float(p.get("delta", 0) or 0), float(p.get("threshold", 0) or 0)
        if d > 0 and thr > 0:
            v = 100.0 * d / thr
            best = v if best is None else max(best, v)
    return None if best is None else round(best, 2)


def years_spent_by_what(life_events, life_summary):
    """Lata wydane (`years_spent.n` per `what`: seal, break_shackle, last_chance, reroll…)."""
    out = {}
    for ev in life_events:
        if ev.get("e") == "years_spent":
            p = ev.get("p", {})
            k = str(p.get("what", ""))
            out[k] = out.get(k, 0.0) + float(p.get("n", 0) or 0)
    return out


def _first_t_s(life_events, name, pred=None, field="life_time_s"):
    for ev in life_events:
        if ev.get("e") == name and (pred is None or pred(ev.get("p", {}))):
            p = ev.get("p", {})
            if field in p:
                return round(float(p[field]), 1)
            return round(int(ev.get("t", 0)) * _tick_s(life_events), 1)
    return None


def stage_first_s(life_events, life_summary):
    """Sekunda życia (bez pauz) zaliczenia etapów Niepokoju 1–4 (`unrest_stage`)."""
    out = {}
    for ev in life_events:
        if ev.get("e") == "unrest_stage":
            p = ev.get("p", {})
            k = str(int(p.get("stage", 0)))
            if k not in out:
                out[k] = round(float(p.get("life_time_s", 0) or 0), 1)
    return out


def scene_at_s(life_events, life_summary):
    """Sekunda pierwszego Progu (Scena Demona) – `demon_scene_started.life_time_s`; None = nie doszedł."""
    return _first_t_s(life_events, "demon_scene_started")


def win_at_s(life_events, life_summary):
    """Sekunda wygranej (`game_won.time_s`); None = bez wygranej."""
    return _first_t_s(life_events, "game_won", field="time_s")


def shackle_offers_n(life_events, life_summary):
    return _count(life_events, "shackle_offer")


def shackles_picked_n(life_events, life_summary):
    return _count(life_events, "shackle_picked")


def shackles_skipped_n(life_events, life_summary):
    return _count(life_events, "shackle_skipped")


def shackles_by_id(life_events, life_summary):
    """Wybrane Kajdany per id (`shackle_picked.shackle`)."""
    out = {}
    for ev in life_events:
        if ev.get("e") == "shackle_picked":
            k = str(ev.get("p", {}).get("shackle", ""))
            out[k] = out.get(k, 0.0) + 1.0
    return out


def shackles_offered_by_id(life_events, life_summary):
    """Karty Kajdan pokazane w ofertach per id (`shackle_offer.cards`) – mianownik udziału wyborów."""
    out = {}
    for ev in life_events:
        if ev.get("e") == "shackle_offer":
            for c in ev.get("p", {}).get("cards", []) or []:
                k = str(c.get("shackle", c.get("id", "")) if isinstance(c, dict) else c)
                out[k] = out.get(k, 0.0) + 1.0
    return out


def shackles_by_tag(life_events, life_summary):
    out = {}
    for ev in life_events:
        if ev.get("e") == "shackle_picked":
            k = str(ev.get("p", {}).get("tag", ""))
            out[k] = out.get(k, 0.0) + 1.0
    return out


def shackle_in_style_share(life_events, life_summary):
    """Udział wybranych Kajdan z tagu stylu gracza (`shackle_picked.in_style`) – „kara trafia w styl”."""
    ps = [ev.get("p", {}) for ev in life_events if ev.get("e") == "shackle_picked"]
    return None if not ps else round(sum(1 for p in ps if p.get("in_style")) / len(ps), 3)


def shackle_offer_style_share(life_events, life_summary):
    """Udział kart w ofertach z tagiem = top_tag profilu (oferta skrojona pod styl: 2 z 3 → ≈ 0,67 gdy 1 styl)."""
    n = hit = 0
    for ev in life_events:
        if ev.get("e") != "shackle_offer":
            continue
        p = ev.get("p", {})
        prof = p.get("profile") or {}
        top = max(prof, key=lambda k: prof[k]) if prof else ""
        for t in p.get("tags", []) or []:
            n += 1
            hit += 1 if str(t) == top else 0
    return None if not n else round(hit / n, 3)


def shackle_pick_times(life_events, life_summary):
    """Sekundy życia kolejnych wyborów Kajdan (pierwszy, drugi…) – koszt Kajdan = czas życia po wyborze."""
    out = {}
    i = 0
    for ev in life_events:
        if ev.get("e") == "shackle_picked":
            i += 1
            out[str(i)] = round(float(ev.get("p", {}).get("life_time_s", 0) or 0), 1)
    return out


def life_after_first_shackle_s(life_events, life_summary):
    """Czas życia po pierwszych Kajdanach (koniec − pierwszy wybór); None = bez Kajdan."""
    t = _first_t_s(life_events, "shackle_picked")
    lt = life_time_s(life_events, life_summary)
    return None if t is None or lt is None else round(lt - t, 1)


def seals_bought_n(life_events, life_summary):
    return _count(life_events, "seal_armed")


def stages_sealed_n(life_events, life_summary):
    return _count(life_events, "stage_sealed")


def breaks_bought_n(life_events, life_summary):
    return _count(life_events, "shackle_broken")


def last_chance_armed_n(life_events, life_summary):
    return _count(life_events, "last_chance_armed")


def last_chance_used_n(life_events, life_summary):
    return _count(life_events, "last_chance_used")


def bloody_hour_n(life_events, life_summary):
    return _count(life_events, "bloody_hour")


def tribute_n(life_events, life_summary):
    """Spłacone Daniny (Z24: `tribute_paid`; dawniej `years_changed.source == counter:tribute`)."""
    n = _count(life_events, "tribute_paid")
    return n if n else _count(life_events, "years_changed", lambda p: str(p.get("source", "")) == "counter:tribute")


# ---------------------------------------------------------------- Z24: Danina (mechaniki/17 §7)
def tribute_demanded_n(life_events, life_summary):
    return _count(life_events, "tribute_demanded")


def tribute_missed_n(life_events, life_summary):
    return _count(life_events, "tribute_missed")


def tribute_paid_share(life_events, life_summary):
    """`tribute_paid` / `tribute_demanded` (alarm < 0,5). None – żadnego żądania."""
    d = _count(life_events, "tribute_demanded")
    return round(_count(life_events, "tribute_paid") / d, 3) if d else None


def tribute_quote_vs_income(life_events, life_summary):
    """Mediana `tribute_demanded.blood` / (`income_per_s` × 60) – kwota jako część dochodu na minutę (alarm > 0,6).
    Pomija żądania przy zerowym dochodzie."""
    xs = sorted(float(p.get("blood", 0)) / (float(p["income_per_s"]) * 60.0)
                for p in _evs(life_events, "tribute_demanded") if float(p.get("income_per_s", 0) or 0) > 0)
    return round(xs[len(xs) // 2], 3) if xs else None


def tribute_min_quote_share(life_events, life_summary):
    """Udział żądań z kwotą na minimum (`blood` = tribute.min_blood) – Danina „próg” zamiast % dochodu."""
    evs = _evs(life_events, "tribute_demanded")
    if not evs:
        return None
    mn = min(float(p.get("blood", 0)) for p in evs)
    return round(sum(1 for p in evs if float(p.get("blood", 0)) <= 25) / len(evs), 3)


def tribute_blood_currency_share(life_events, life_summary):
    """Udział spłat Krwią (F8 – alarm, gdy jedna waluta > 0,8)."""
    evs = _evs(life_events, "tribute_paid")
    return round(sum(1 for p in evs if p.get("currency") == "blood") / len(evs), 3) if evs else None


def tribute_paid_eq_blood(life_events, life_summary):
    """Σ zapłaconej Daniny w ekw. Krwi (Dusze / 0,6)."""
    t = 0.0
    for p in _evs(life_events, "tribute_paid"):
        a = float(p.get("amount", 0) or 0)
        t += a if p.get("currency") == "blood" else a / 0.6
    return round(t, 1)


def tribute_income_share(life_events, life_summary):
    """Zapłacona Danina (ekw. Krwi) / dochód życia (Krew + Dusze/0,6) – ile dochodu zjada Danina."""
    b, s = _summary_num("blood_total")(life_events, life_summary), _summary_num("souls_total")(life_events, life_summary)
    if b is None or s is None or b + s / 0.6 <= 0:
        return None
    return round(tribute_paid_eq_blood(life_events, life_summary) / (b + s / 0.6), 3)


def tribute_sand_lost_s(life_events, life_summary):
    return round(sum(float(p.get("sand_lost", 0) or 0) for p in _evs(life_events, "tribute_missed")), 1)


def tribute_sand_lost_share(life_events, life_summary):
    """Piasek zabrany za brak spłaty / długość życia (alarm > 0,1)."""
    lt = life_time_s(life_events, life_summary)
    return round(tribute_sand_lost_s(life_events, life_summary) / lt, 3) if lt else None


def tribute_years(life_events, life_summary):
    return round(sum(float(p.get("delta", 0) or 0) for p in _evs(life_events, "years_changed")
                     if p.get("source") == "tribute" and float(p.get("delta", 0) or 0) > 0), 1)


def tribute_years_share(life_events, life_summary):
    """Lata z Daniny / wszystkie zdobyte Lata (D227: Danina = główne źródło)."""
    g = years_gained(life_events, life_summary)
    return round(tribute_years(life_events, life_summary) / g, 3) if g else None


def tribute_first_demand_s(life_events, life_summary):
    for ev in life_events:
        if ev.get("e") == "tribute_demanded":
            return round(float(ev.get("t", 0)) * _tick_s(life_events), 1)
    return None


def final_shackle_dist(life_events, life_summary):
    """Ostatnie Kajdany ze Sceny (`demon_scene_ended.finals`) per id."""
    out = {}
    for ev in life_events:
        if ev.get("e") == "demon_scene_ended":
            for f in ev.get("p", {}).get("finals", []) or []:
                k = str(f.get("shackle", f.get("id", "")) if isinstance(f, dict) else f)
                out[k] = out.get(k, 0.0) + 1.0
    return out


def scene_top_tag(life_events, life_summary):
    """top_tag profilu na Scenie (krok 3 `demon_scene_step.top_tags`) – zgodność Ostatnich ze stylem."""
    for ev in life_events:
        if ev.get("e") == "demon_scene_step" and "top_tags" in ev.get("p", {}):
            tt = ev["p"]["top_tags"] or []
            return {str(tt[0]): 1.0} if tt else {}
    return None


def life_after_scene_s(life_events, life_summary):
    t = scene_at_s(life_events, life_summary)
    lt = life_time_s(life_events, life_summary)
    return None if t is None or lt is None else round(lt - t, 1)


def m9_events_n(life_events, life_summary):
    names = ("years_spent", "unrest_stage", "shackle_offer", "shackle_picked", "shackle_skipped", "seal_armed",
             "stage_sealed", "shackle_broken", "demon_scene_started", "demon_scene_step", "demon_scene_ended",
             "game_won", "bloody_hour", "last_chance_armed", "last_chance_used",
             "circle_changed")
    out = {n: 0.0 for n in names}
    for ev in life_events:
        if ev.get("e") in out:
            out[ev["e"]] += 1.0
    return out


def life_won(life_events, life_summary):
    """1 = życie zakończone wygraną (`game_won`), 0 – nie."""
    return 1.0 if any(ev.get("e") == "game_won" for ev in life_events) else (
        1.0 if life_summary.get("won") else 0.0)


def life_scene(life_events, life_summary):
    return 1.0 if any(ev.get("e") == "demon_scene_started" for ev in life_events) else (
        1.0 if life_summary.get("scene_reached") else 0.0)



def _circle_thresholds():
    """Próg per Krąg z data/circles.json (dziedziczenie n−1 → n) – tylko do porównania summary z danymi."""
    import os
    path = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "data", "circles.json")
    try:
        with open(path, encoding="utf-8") as fh:
            cs = json.load(fh).get("circles", [])
    except (OSError, ValueError):
        return {}
    out, cur = {}, None
    for c in cs:
        cur = float(c.get("threshold", cur))
        out[int(c["id"])] = cur
    return out


def threshold_matches_circle(life_events, life_summary):
    """1 = Próg życia (`summary.threshold`) = Próg Kręgu z data/circles.json (Krąg II po wygranej → 125), 0 – nie."""
    c, thr = life_summary.get("circle"), life_summary.get("threshold")
    exp = _circle_thresholds().get(int(c)) if c is not None else None
    if exp is None or thr is None:
        return None
    return 1.0 if abs(float(thr) - exp) < 1e-6 else 0.0



def _years_src_per_min(*srcs):
    def f(life_events, life_summary):
        d = _years_gain_by_source(life_events, life_summary)
        return None if d is None else _per_min(sum(v for k, v in d.items() if k in srcs), life_events, life_summary)
    f.__doc__ = "Lata/min ze źródeł %s (dodatnie `years_changed`)." % ", ".join(srcs)
    return f


# ---------------------------------------------------------------- M10: drzewko Maszyny (mechaniki/03 §12.4, kamień §11.7)
# Zdarzenia: upgrade_installed {id, cost, stat, value, total, kind, branch, lane, ring, spent_s, sand_s, life_time_s},
# upgrade_tree_reset, cycle_doubled {chance, blood, souls}, rings_changed; summary: upgrades_bought, upgrade_sand_spent_s,
# upgrades_installed, upgrade_totals, upgrade_keystones, upgrade_by_branch, upgrade_first_at_s.
# Lista id węzłów = nazwy plików data/upgrade_nodes/*.tres (tylko lista kolumn 0/1 – bez treści węzłów, bez modelu zasad).

import os as _os
_NODE_IDS = None
D145_NODES = ("hook_dr_3",)  # D269 (21.11): ŁAŃCUCH OKUPU = hook_dr_3 (dawny hook_rc_3, P-068 A); PIERWSZY ODLEW = drive_bs_1 (dawny spring_bc_6)
NODE_RANSOM_CHAIN = "hook_dr_3"  # D269 mapa §4: hook_rc_3 → hook_dr_3
NODE_FIRST_CAST = "drive_bs_1"   # D269 mapa §4: spring_bc_6 → drive_bs_1
_PLANNED_IDS = None


def _node_ids():
    global _NODE_IDS
    if _NODE_IDS is None:
        d = _os.path.join(_os.path.dirname(_os.path.dirname(_os.path.dirname(_os.path.abspath(__file__)))),
                          "data", "upgrade_nodes")
        _NODE_IDS = sorted(n[:-5] for n in _os.listdir(d) if n.endswith(".tres") and n != "hub.tres") \
            if _os.path.isdir(d) else []
    return _NODE_IDS


def _planned_ids():
    """Id węzłów z `planned = true` w .tres (D269 etap 1 – niekupowalne [N]); tylko odczyt pola, bez treści."""
    global _PLANNED_IDS
    if _PLANNED_IDS is None:
        d = _os.path.join(_os.path.dirname(_os.path.dirname(_os.path.dirname(_os.path.abspath(__file__)))),
                          "data", "upgrade_nodes")
        out = []
        for n in _node_ids():
            try:
                with open(_os.path.join(d, n + ".tres"), encoding="utf-8") as fh:
                    if "\nplanned = true" in fh.read():
                        out.append(n)
            except OSError:
                pass
        _PLANNED_IDS = out
    return _PLANNED_IDS


def _installed(life_events, life_summary):
    p = _settled(life_events) or {}
    v = p.get("upgrades_installed", life_summary.get("upgrades_installed"))
    if isinstance(v, list):
        return [str(x) for x in v]
    return [str(e.get("id")) for e in _evs(life_events, "upgrade_installed")]


def upgrade_nodes(life_events, life_summary):
    """0/1 per węzeł (64 kolumny `upgrade_nodes.<id>`, D269; dawniej 70): kupiony w tym życiu. Średnia = udział żyć (martwy < 2%)."""
    got = set(_installed(life_events, life_summary))
    return {n: (1.0 if n in got else 0.0) for n in _node_ids()}


def upgrade_first_node(life_events, life_summary):
    """0/1 per węzeł: pierwszy zakup życia (obowiązkowy > 90% pierwszych zakupów). None – nic nie kupił."""
    ins = _installed(life_events, life_summary)
    if not ins:
        return None
    return {n: (1.0 if n == ins[0] else 0.0) for n in _node_ids()}


def upgrade_branch_share(life_events, life_summary):
    """Udział gałęzi w zakupach życia (`upgrade_by_branch` / upgrades_bought)."""
    d = _summary_dict("upgrade_by_branch")(life_events, life_summary) or {}
    tot = sum(d.values())
    if not tot:
        return None
    return {b: round(d.get(b, 0.0) / tot, 3) for b in ("drive", "spring", "hook", "floor")}


def upgrade_first_at_s(life_events, life_summary):
    """Sekunda życia pierwszego zakupu (summary; −1 = nic → None)."""
    v = _summary_num("upgrade_first_at_s")(life_events, life_summary)
    return None if v is None or v < 0 else v


def upgrade_keystones_n(life_events, life_summary):
    """Keystone'y kupione w życiu (`upgrade_keystones` – lista albo liczba)."""
    p = _settled(life_events) or {}
    v = p.get("upgrade_keystones", life_summary.get("upgrade_keystones"))
    if isinstance(v, list):
        return float(len(v))
    if isinstance(v, (int, float)):
        return float(v)
    return float(sum(1 for e in _evs(life_events, "upgrade_installed") if e.get("kind") == "keystone"))


def upgrade_notables_n(life_events, life_summary):
    """NOTABLE kupione w życiu (`upgrade_installed.kind = notable`)."""
    return float(sum(1 for e in _evs(life_events, "upgrade_installed") if e.get("kind") == "notable"))


def _life_sand_total_s(life_events, life_summary):
    ts = _tick_s(life_events)
    start = next((float(ev.get("sand", 0)) * ts for ev in life_events if ev.get("e") == "life_started"), 0.0)
    if start <= 0:  # piasek startowy z pierwszej próbki po starcie
        start = next((float(ev.get("sand", 0)) * ts for ev in life_events if "sand" in ev and ev.get("sand")), 0.0)
    return start + _by_source(life_events, "sand_added").get("total", 0.0)


def upgrade_sand_share(life_events, life_summary):
    """Piasek wydany na drzewko / cały piasek życia (start + Σ sand_added). Alarm > 0,50 = drzewko zjada życie."""
    sp = _summary_num("upgrade_sand_spent_s")(life_events, life_summary)
    tot = _life_sand_total_s(life_events, life_summary)
    return None if sp is None or not tot else round(sp / tot, 3)


def upgrade_sand_per_min(life_events, life_summary):
    """Piasek na drzewko na minutę życia."""
    return _per_min(_summary_num("upgrade_sand_spent_s")(life_events, life_summary), life_events, life_summary)


# ---------------------------------------------------------------- D269 (21.11.2026): drzewko v2 – waluta per węzeł, limity §5
def _tree_spent(cur):
    def f(life_events, life_summary):
        return float(sum(float(p.get("cost_" + cur, 0) or 0) for p in _evs(life_events, "upgrade_installed")))
    f.__doc__ = "Σ `upgrade_installed.cost_%s` – waluta wydana na drzewko w życiu (D269; `spent_*` jest narastające)." % cur
    return f


def _tree_spend_share(cur):
    def f(life_events, life_summary):
        sp = _tree_spent(cur)(life_events, life_summary)
        tot = _summary_num(cur + "_total")(life_events, life_summary)
        return None if not tot else round(sp / tot, 3)
    f.__doc__ = "Waluta %s na drzewko / zdobyta w życiu (A-T4: 20–35%%)." % cur
    return f


def tree_spend_share(life_events, life_summary):
    """(Krew + Dusze na drzewko) / (Krew + Dusze zdobyte) – A-T4 (cel 20–35% budżetu walut)."""
    sp = _tree_spent("blood")(life_events, life_summary) + _tree_spent("souls")(life_events, life_summary)
    tot = (_summary_num("blood_total")(life_events, life_summary) or 0) + \
        (_summary_num("souls_total")(life_events, life_summary) or 0)
    return None if not tot else round(sp / tot, 3)


def upgrade_planned_bought(life_events, life_summary):
    """Kupione węzły `planned` (D269 etap 1 – muszą być 0)."""
    pl = set(_planned_ids())
    return float(sum(1 for n in _installed(life_events, life_summary) if n in pl))


def upgrades_purchasable_n(life_events, life_summary):
    """Liczba węzłów kupowalnych w danych (64 − planned − hub; D269 etap 1 = 40) – stała, kontrola danych."""
    return float(len(_node_ids()) - len(_planned_ids()))


def victims_arrived_per_min(life_events, life_summary):
    """Podaż Zsypu: ofiary przy pierścieniach na minutę (`victim_arrived`)."""
    return _per_min(victims_arrived(life_events, life_summary), life_events, life_summary)


def wave_lost_n(life_events, life_summary):
    """Ofiary przepadłe bez pierścienia w życiu (Σ `wave_lost.n`, D204)."""
    return float(sum(int(p.get("n", 0) or 0) for p in _evs(life_events, "wave_lost")))


def wave_lost_share(life_events, life_summary):
    """Przepadłe / (przybyłe + przepadłe) – ZATOR (`victims_lost` ≤ 15%)."""
    lost = wave_lost_n(life_events, life_summary)
    arr = victims_arrived(life_events, life_summary)
    return None if not (lost + arr) else round(lost / (lost + arr), 3)


def scrap_gained_by_source(life_events, life_summary):
    """Złom zdobyty wg źródła (`currency_changed` scrap, delta > 0) + `total` – przepływ Złomu (D269 §5)."""
    out = {"total": 0.0}
    for p in _evs(life_events, "currency_changed"):
        if p.get("currency") != "scrap":
            continue
        d = float(p.get("delta", 0) or 0)
        if d <= 0:
            continue
        src = str(p.get("source", "?"))
        out[src] = out.get(src, 0.0) + d
        out["total"] += d
    return out


def scrap_gained_per_min(life_events, life_summary):
    """Złom zdobyty na minutę (wszystkie źródła)."""
    return _per_min(scrap_gained_by_source(life_events, life_summary)["total"], life_events, life_summary)


def tree_infusion_s(life_events, life_summary):
    """Wlewy skończone z drzewka w życiu (s): Hymn Chóru (`choir_hymn`) + DYWIDENDA STRACHU (`trial_survive*`, etap 2).
    Limit D269: ≤ 180 s."""
    d = _by_source(life_events, "sand_added")
    return round(sum(v for k, v in d.items() if k == "choir_hymn" or k.startswith("trial_survive")), 3)


def stolen_hour_sand_s(life_events, life_summary):
    """Piasek z UKRADZIONEJ GODZINY (Σ `cycle_doubled.sand_s`, w limicie zabójstw) – czas stały z drzewka."""
    return round(sum(float(p.get("sand_s", 0) or 0) for p in _evs(life_events, "cycle_doubled")), 3)


def stolen_hour_sand_rate(life_events, life_summary):
    """UKRADZIONA GODZINA w s/s życia (limit czasu stałego D269: ≤ 0,07 s/s razem)."""
    lt = life_time_s(life_events, life_summary)
    return None if not lt else round(stolen_hour_sand_s(life_events, life_summary) / lt, 4)


DRAIN_WINDOWS_MIN = ((0, 5), (5, 10), (10, 15), (15, 20), (20, 30))


def sand_drain_by_phase(life_events, life_summary):
    """D258: netto-drenaż piasku (s/s, dodatni = piasek ubywa) w oknach czasu życia `<a>-<b>` (min, bez pauz).
    Klucz tylko dla okna, które życie przeszło w całości (mediana warunkowa – licz z `wiersze`). Wszystkie źródła
    (zakupy czasu też – to bilans, który czuje gracz)."""
    ts = _tick_s(life_events)
    pauses = _intervals(life_events, "pause_changed", "", flag="paused")
    k0 = next((i for i, ev in enumerate(life_events) if ev.get("e") == "life_started"), 0)
    samples = []
    for ev in life_events[k0:]:
        if "sand" in ev:
            t = int(ev.get("t", 0))
            paused = sum(max(0, min(b, t) - a) for a, b in pauses if a < t)
            samples.append(((t - paused) * ts, int(ev.get("sand", 0)) * ts))
    if len(samples) < 2:
        return None
    end_a = samples[-1][0]

    def at(x):
        last = samples[0][1]
        for a, s_ in samples:
            if a > x:
                break
            last = s_
        return last
    out = {}
    for a, b in DRAIN_WINDOWS_MIN:
        if end_a < b * 60.0:
            break
        out["%d-%d" % (a, b)] = round(-(at(b * 60.0) - at(a * 60.0)) / ((b - a) * 60.0), 3)
    return out


def _node_at(nid):
    def f(life_events, life_summary):
        for e in _evs(life_events, "upgrade_installed"):
            if e.get("id") == nid:
                return float(e.get("life_time_s", 0.0))
        return None
    f.__doc__ = "Sekunda życia zakupu węzła `%s` (None – nie kupiony)." % nid
    return f


def _node_has(nid):
    def f(life_events, life_summary):
        return 1.0 if nid in _installed(life_events, life_summary) else 0.0
    f.__doc__ = "1 = węzeł `%s` kupiony w życiu." % nid
    return f


def double_n(life_events, life_summary):
    """Liczba podwojeń łupu (`cycle_doubled`)."""
    return _count(life_events, "cycle_doubled")


def _loot_outcomes(life_events):
    return [p for p in _outcomes(life_events)
            if float(p.get("blood", 0) or 0) > 0 or float(p.get("souls", 0) or 0) > 0]


def double_rate(life_events, life_summary):
    """cycle_doubled / ofiary z łupem (Krew lub Dusze > 0) – porównać z `double_chance_avg` (± 1 pp)."""
    n = len(_loot_outcomes(life_events))
    return round(double_n(life_events, life_summary) / n, 4) if n else None


def double_chance_avg(life_events, life_summary):
    """Średnia szansa DOUBLE w chwili ofiar z łupem: stat z ostatniego `upgrade_installed` (stat double_cycle_chance_pct)
    przed ofiarą – przybliżenie z dziennika (rzut w ResolveSystem)."""
    chance, out, n = 0.0, 0.0, 0
    for ev in life_events:
        e, p = ev.get("e"), ev.get("p", {})
        if e == "upgrade_installed" and p.get("stat") == "double_cycle_chance_pct":
            chance = float(p.get("stat_value", chance) or 0)
        elif e in ("victim_died", "victim_spared") and (float(p.get("blood", 0) or 0) > 0 or float(p.get("souls", 0) or 0) > 0):
            out += chance
            n += 1
    return round(out / n, 4) if n else None


def loot_outcomes_n(life_events, life_summary):
    """Ofiary z łupem (Krew lub Dusze > 0) – mianownik DOUBLE w pulach."""
    return float(len(_loot_outcomes(life_events)))


def double_expected(life_events, life_summary):
    """Σ szansy DOUBLE po ofiarach z łupem (oczekiwana liczba podwojeń; pula: double_n / double_expected ≈ 1)."""
    a = double_chance_avg(life_events, life_summary)
    return None if a is None else round(a * loot_outcomes_n(life_events, life_summary), 3)


def upgrade_reset_ok(life_events, life_summary):
    """1 = życie zaczęło się od `upgrade_tree_reset {installed: 1}` (sam napęd, U1) i pierwszy zakup ma installed 1."""
    r = _evs(life_events, "upgrade_tree_reset")
    if not r or int(r[0].get("installed", 0)) != 1:
        return 0.0
    ins = _evs(life_events, "upgrade_installed")
    return 1.0 if not ins or int(ins[0].get("installed", 0)) == 1 else 0.0


def double_loot(life_events, life_summary):
    """Łup z podwojeń (Σ `cycle_doubled.blood + souls` – dopłata)."""
    return float(sum(float(p.get("blood", 0) or 0) + float(p.get("souls", 0) or 0) for p in _evs(life_events, "cycle_doubled")))


def double_loot_share(life_events, life_summary):
    """Dopłata DOUBLE / (Krew + Dusze zarobione)."""
    b = (_summary_num("blood_total")(life_events, life_summary) or 0) + (_summary_num("souls_total")(life_events, life_summary) or 0)
    return round(double_loot(life_events, life_summary) / b, 4) if b else None


def rings_added_n(life_events, life_summary):
    """Zmiany liczby pierścieni ze statu (`rings_changed`, source stat)."""
    return _count(life_events, "rings_changed")


def waves_n(life_events, life_summary):
    """Fale Zsypu w życiu (bez startowej)."""
    return _count(life_events, "wave_fell", lambda p: not p.get("start", False))


def wave_victims_n(life_events, life_summary):
    """Ofiary z fal Zsypu (Σ `wave_fell.n`)."""
    return float(sum(int(p.get("n", 0) or 0) for p in _evs(life_events, "wave_fell")))


def dragnet_waves_n(life_events, life_summary):
    """Fale powiększone DRAGNET (`wave_fell.dragnet` = true; Q-196 c) – wprost z dziennika."""
    return _count(life_events, "wave_fell", lambda p: bool(p.get("dragnet", False)))


def dragnet_share(life_events, life_summary):
    """Udział fal DRAGNET wśród fal Zsypu (bez startowej); z KEYSTONE HOOK oczekiwane 1/`wave_size_every_nth`."""
    n = waves_n(life_events, life_summary)
    return round(dragnet_waves_n(life_events, life_summary) / n, 4) if n else None


def dragnet_victims_n(life_events, life_summary):
    """Ofiary z fal DRAGNET (Σ `wave_fell.n` przy `dragnet` = true)."""
    return float(sum(int(p.get("n", 0) or 0) for p in _evs(life_events, "wave_fell") if p.get("dragnet", False)))


def kill_cap_final(life_events, life_summary):
    """Limit piasku za zabójstwa (s/min) po ostatnim zakupie z `extra_totals` (P-068 A: ŁAŃCUCH OKUPU 15 → 30); brak = baza."""
    v = None
    for p in _evs(life_events, "upgrade_installed"):
        for x in (p.get("extra_totals") or []):
            if x.get("stat") == "kill_bonus_cap_s_per_min":
                v = float(x.get("stat_value", 0) or 0)
    return v


def ring_max_used(life_events, life_summary):
    """Najwyższy indeks pierścienia, przy którym stanęła ofiara (`victim_arrived.ring`, od 0) – czy RINGS ma sens (Q-198)."""
    v = [int(p.get("ring", -1)) for p in _evs(life_events, "victim_arrived") if p.get("ring") is not None]
    return float(max(v)) if v else None


def chute_full_n(life_events, life_summary):
    """Ile razy rynna była pełna (`chute_full`) – sygnał, że pierścienie są wąskim gardłem (Q-198)."""
    return _count(life_events, "chute_full")


def wave_max_n(life_events, life_summary):
    """Największa fala w życiu (DRAGNET: ×2 co 5. falę)."""
    v = [int(p.get("n", 0) or 0) for p in _evs(life_events, "wave_fell") if not p.get("start", False)]
    return float(max(v)) if v else None


def kill_capped_n(life_events, life_summary):
    """Zabójstwa ucięte limitem C3 (`kill_bonus_capped`) – > 0 = gracz zabija szybciej niż limit (TALLY ma sens)."""
    return _count(life_events, "kill_bonus_capped")


def kill_capped_kill_n(life_events, life_summary):
    """Jak `kill_capped_n`, tylko źródło `kill` (bez Pieca/Kwarcu)."""
    return _count(life_events, "kill_bonus_capped", lambda p: p.get("source") == "kill")


def kill_cap_hit_share(life_events, life_summary):
    """Udział minut życia z co najmniej jednym ucięciem C3 (`kill_bonus_capped`)."""
    ts = _tick_s(life_events)
    mins = {int(int(ev.get("t", 0)) * ts // 60) for ev in life_events if ev.get("e") == "kill_bonus_capped"}
    lt = life_time_s(life_events, life_summary)
    return round(len(mins) / max(1.0, lt / 60.0), 3) if lt else None


def kill_sand_s(life_events, life_summary):
    """Piasek ze zabójstw (`sand_added.source = kill`) – C3."""
    return _by_source(life_events, "sand_added").get("kill", 0.0)


def ransom_stages(life_events, life_summary):
    """Stopnie Okupu kupione w życiu (`counter_bought.item = ransom`); od M10 6 stopni, od P-069 A (D83) 8 stopni: limit 0,15 → 3, 0,40 → 8."""
    return float(sum(1 for p in _evs(life_events, "counter_bought") if p.get("item") == "ransom"))


def sand_rate_min(life_events, life_summary):
    """Najniższe tempo piasku w życiu (`sand_rate_changed.rate`) – Okup do −40% (P-069 A) + Slow Grains + Cichy Piasek."""
    v = [float(ev.get("p", {}).get("rate", 1.0)) for ev in life_events if ev.get("e") == "sand_rate_changed"]
    return round(min(v), 4) if v else None


def upgrade_totals_at_death(life_events, life_summary):
    """`upgrade_totals` (suma premii z drzewka na koniec życia, 13 statów + D145)."""
    return _summary_dict("upgrade_totals")(life_events, life_summary)


M10_METRICS = {
    "upgrades_bought": _summary_num("upgrades_bought"),
    "upgrades_bought_per_life": _summary_num("upgrades_bought"),  # alias z kamienia §11.7
    "upgrade_sand_spent_s": _summary_num("upgrade_sand_spent_s"),
    "sand_spent_on_upgrades_s": _summary_num("upgrade_sand_spent_s"),  # alias z kamienia
    "upgrade_sand_share": upgrade_sand_share,
    "upgrade_sand_per_min": upgrade_sand_per_min,
    "upgrade_first_at_s": upgrade_first_at_s,
    "first_upgrade_at_s": upgrade_first_at_s,  # alias z kamienia
    "upgrade_keystones": upgrade_keystones_n,
    "keystones_reached": upgrade_keystones_n,  # alias z kamienia
    "upgrade_notables": upgrade_notables_n,
    "upgrade_by_branch": _summary_dict("upgrade_by_branch"),
    "upgrade_share_by_branch": upgrade_branch_share,
    "upgrade_nodes": upgrade_nodes,
    "upgrade_share_by_node": upgrade_nodes,  # alias z kamienia (średnia = udział żyć)
    "upgrade_first_node": upgrade_first_node,
    "upgrade_totals": upgrade_totals_at_death,
    "totals_at_death": upgrade_totals_at_death,  # alias z kamienia
    "lever7_bought": _node_has(NODE_FIRST_CAST),  # nazwa historyczna; D269: PIERWSZY ODLEW drive_bs_1 (dawny spring_bc_6)
    "first_cast_bought": _node_has(NODE_FIRST_CAST),
    "ransom_chain_bought": _node_has(NODE_RANSOM_CHAIN),  # D269: hook_dr_3 (dawny hook_rc_3)
    "ransom_chain_at_s": _node_at(NODE_RANSOM_CHAIN),
    "tree_spent_blood": _tree_spent("blood"),
    "tree_spent_souls": _tree_spent("souls"),
    "tree_spend_share_blood": _tree_spend_share("blood"),
    "tree_spend_share_souls": _tree_spend_share("souls"),
    "tree_spend_share": tree_spend_share,
    "upgrade_planned_bought": upgrade_planned_bought,
    "upgrades_purchasable_n": upgrades_purchasable_n,
    "victims_arrived_per_min": victims_arrived_per_min,
    "wave_lost_n": wave_lost_n,
    "wave_lost_share": wave_lost_share,
    "scrap_gained_by_source": scrap_gained_by_source,
    "scrap_gained_per_min": scrap_gained_per_min,
    "tree_infusion_s": tree_infusion_s,
    "stolen_hour_sand_s": stolen_hour_sand_s,
    "stolen_hour_sand_rate": stolen_hour_sand_rate,
    "sand_drain_by_phase": sand_drain_by_phase,
    "double_n": double_n,
    "double_rate": double_rate,
    "double_chance_avg": double_chance_avg,
    "double_loot": double_loot,
    "loot_outcomes_n": loot_outcomes_n,
    "double_expected": double_expected,
    "upgrade_reset_ok": upgrade_reset_ok,
    "double_loot_share": double_loot_share,
    "rings_added_n": rings_added_n,
    "waves_n": waves_n,
    "wave_victims_n": wave_victims_n,
    "wave_max_n": wave_max_n,
    "dragnet_waves_n": dragnet_waves_n,
    "dragnet_share": dragnet_share,
    "dragnet_victims_n": dragnet_victims_n,
    "kill_cap_final": kill_cap_final,
    "ring_max_used": ring_max_used,
    "chute_full_n": chute_full_n,
    "kill_capped_n": kill_capped_n,
    "kill_capped_kill_n": kill_capped_kill_n,
    "kill_cap_hit_share": kill_cap_hit_share,
    "kill_sand_s": kill_sand_s,
    "ransom_stages": ransom_stages,
    "sand_rate_min": sand_rate_min,
}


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
    "sand_net_rate_180s_flow": sand_net_rate_180s_flow,
    "sand_net_rate_180s_active": sand_net_rate_180s_active,
    "sand_net_rate_60s_active": sand_net_rate_60s_active,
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
    "lada_floor_slot_n": lada_floor_slot_n,
    "lada_floor_slot_blood": lada_floor_slot_blood,
    "lada_bloodletting_n": lada_bloodletting_n,
    "lada_bloodletting_blood": lada_bloodletting_blood,
    "lada_press_n": lada_press_n,
    "lada_press_blood": lada_press_blood,
    "lada_press_ratio": lada_press_ratio,
    "lada_temper_n": lada_temper_n,
    "lada_temper_blood": lada_temper_blood,
    "lada_other_blood": lada_other_blood,
    "blood_builds": blood_builds,
    "floor_slots_max": floor_slots_max,
    "temper_levels_max": temper_levels_max,
    "trial_death_souls_total": trial_death_souls_total,
    "life_tail_900": life_tail_900,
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
    "blood_end": blood_end,
    "blood_end_per_min": blood_end_per_min,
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
    "workshop_schematic_saved_s": workshop_schematic_saved_s,
    "boosts_started": boosts_started,
    # M5
    "tier2_first_at_s": _neg_none("tier2_first_at_s"),
    "tier3_first_at_s": _neg_none("tier3_first_at_s"),
    "tier2_granted": _has_tier(2),
    "tier3_granted": _has_tier(3),
    "tier2_built_at_s": tier2_built_at_s,
    "tier2_built": tier2_built,
    "tier3_built": tier3_built,
    "schematics_bought_per_life": schematics_bought_per_life,
    "schematics_bought_by_id": schematics_bought_by_id,
    "tier23_sand_s": tier23_sand_s,
    "tier23_built_by_def": tier23_built_by_def,
    "machine_share_by_id": machines_built_by_def,
    "series_fill_rate": series_fill_rate,
    "series_wait_avg_s": series_wait_avg_s,
    "series_size_avg": series_size_avg,
    "jar_trials": jar_trials,
    "jar_backfires": jar_backfires,
    "backfire_rate": backfire_rate,
    "backfire_sand_s": backfire_sand_s,
    "series_bonus_kills": series_bonus_kills,
    "rule_outcomes": rule_outcomes,
    "cage_slow_count": cage_slow_count,
    "loot_by_def": loot_by_def,
    "machine_income_per_slot_min": income_per_slot_min,
    "tier23_loot_vs_cost": tier23_loot_vs_cost,
    "scrap_wait_s": scrap_wait_s,
    "scrap_wait_share": scrap_wait_share,
    "family_share": loot_by_family,
    # M6
    "survivors_total": _summary_num("survivors"),
    "survivor_choice_n": survivor_choice_n,
    "survivor_choice_share": survivor_choice_share,
    "survivor_decided_share": survivor_decided_share,
    "choir_income_total": _summary_num("choir_income_total"),
    "choir_income_per_min": choir_income_per_min,
    "choir_souls_share": choir_souls_share,
    "choir_max_members": _summary_num("choir_max_members"),
    "choir_fill_s": choir_fill_s,
    "alembic_results_dist": alembic_results_dist,
    "alembic_common_dist": _alembic_kind_dist("common"),
    "alembic_innocent_dist": _alembic_kind_dist("innocent"),
    "alembic_started": alembic_started_n,
    "alembic_souls": alembic_collected_souls,
    "alembic_crystals": alembic_crystals,
    "alembic_idle_s": alembic_idle_s,
    "helpers_max": _summary_num("helpers_max"),
    "helper_has": helper_has,
    "helpers_count_avg": helpers_count_avg,
    "helper_waiting_s": _summary_num("helper_waiting_s"),
    "helper_alive_s": _summary_num("helper_alive_s"),
    "helper_waiting_share": helper_waiting_share,
    "helper_placed_victims": _summary_num("helpers_placed"),
    "helpers_placed": _summary_num("helpers_placed"),
    "placed_by_player": placed_by_player,
    "automation_share": _summary_num("automation_share"),
    "upkeep_paid_blood": _summary_num("upkeep_blood"),
    "upkeep_blood": _summary_num("upkeep_blood"),
    "upkeep_sand_s": _summary_num("upkeep_sand_s"),
    "unpaid_s": _summary_num("unpaid_s"),
    "hires": _summary_num("hires"),
    "recruits": _summary_num("recruits"),
    "recruit_first_s": recruit_first_s,
    "recruit_sand_s": recruit_sand_s,
    "helper_fetch_failed": helper_fetch_failed,
    "trial_points_helper_avg": trial_points_helper_avg,
    "trial_n_confessor": _trial_by_helper("confessor"),
    "trial_n_executioner": _trial_by_helper("executioner"),
    "trial_n_nohelper": _trial_by_helper(""),
    "trial_rate_confessor": _trial_rate_by_helper("confessor"),
    "trial_rate_executioner": _trial_rate_by_helper("executioner"),
    "trial_rate_nohelper": _trial_rate_by_helper(""),
    "trial_surv_confessor": _trial_sum_by_helper("confessor", "survived"),
    "trial_p_confessor": _trial_sum_by_helper("confessor", "p_survive"),
    "executioner_bonus_blood": executioner_bonus_blood,
    # M7
    "trophies_total": _summary_num("trophies_total"),
    "trophies_hung": _summary_num("trophies_hung"),
    "trophies_burnt": _summary_num("trophies_burnt"),
    "trophies_auto_burnt": _summary_num("trophies_auto_burnt"),
    "trophies_by_kind": _summary_dict("trophies_by_kind"),
    "trophy_choice_n": trophy_choice_n,
    "trophy_choice_share": trophy_choice_share,
    "trophy_hang_vs_burn": trophy_choice_share,  # alias ze skilla 
    "trophy_auto_burnt_share": trophy_auto_burnt_share,
    "tray_overflow_share": trophy_auto_burnt_share,  # alias z API.md
    "trophy_sand_s": trophy_sand_s,
    "trophy_sand_requested_s": trophy_sand_requested_s,
    "trophy_sand_capped_s": trophy_sand_capped_s,
    "trophy_sand_capped_share": trophy_sand_capped_share,
    "trophy_burn_capped_n": trophy_burn_capped_n,
    "trophy_burn_capped_share": trophy_burn_capped_share,
    "kill_bonus_capped_by_source": kill_bonus_capped_by_source,
    "kill_bonus_capped_s_by_source": kill_bonus_capped_s_by_source,
    "c3_sand_by_source": c3_sand_by_source,
    "quartz_sand_s": quartz_sand_s,
    "hooks_end": _summary_num("hooks_end"),
    "hooks_bought": _summary_num("hooks_bought"),
    "hooks_hung_end": _summary_num("hooks_hung_end"),
    "hooks_bonus_end": _summary_num("hooks_bonus_end"),
    "hooks_bonus_avg": hooks_bonus_avg,
    "hooks_blood_est": hooks_blood_est,
    "hook_blood_spent": hook_blood_spent,
    "free_envelopes": _summary_num("free_envelopes"),
    "victims_rolled": _summary_num("victims_rolled"),
    "rare_victims": _summary_dict("rare_victims"),
    "rare_victims_total": rare_victims_total,
    "special_arrived": _rare_arrived("special"),
    "innocent_arrived": _rare_arrived("innocent"),
    "special_killed": _rare_outcome("special", "victim_died"),
    "special_spared": _rare_outcome("special", "victim_spared"),
    "innocent_killed": _rare_outcome("innocent", "victim_died"),
    "innocent_spared": _rare_outcome("innocent", "victim_spared"),
    "special_kill_vs_spare": _kill_share("special"),
    "innocent_kill_vs_spare": _kill_share("innocent"),
    "marked_total": _summary_num("marked_total"),
    "marked_regular": marked_regular,
    "marked_outcome_n": marked_outcome_n,
    "marked_kill_vs_spare": marked_kill_share,
    "marked_gap_max": marked_gap_max,
    "years_collected": _summary_num("years_collected"),
    "years_by_source": _summary_dict("years_by_source"),
    "years_lost_streams": _summary_num("years_lost_streams"),
    "years_from_marked": years_from_marked,
    "years_per_min": years_per_min,
    "rate_by_phase": rate_by_phase,
    "years_source_share": years_source_share,
    "crowd_level_at_death": _summary_num("crowd_level"),
    "sieve_level_at_death": _summary_num("sieve_level"),
    "crowd_first_s": _upgrade_first_s("crowd"),
    "sieve_first_s": _upgrade_first_s("sieve"),
    "value_mult_effective": value_mult_effective,
    "victims_per_min_by_crowd": victims_per_min_by_crowd,
    "choir_special_income": choir_special_income,
    "usurer_cap_hits": usurer_cap_hits,
    "specials_in_choir": specials_in_choir,
    "helper_took_rare": helper_took_rare,
    "rosary_used": rosary_used_n,
    "trophy_special_scars": trophy_special_scars,
    # M8
    "life_n": life_n,
    "envelopes_bought_n": envelopes_bought_n,
    "envelopes_by_kind": envelopes_by_kind,
    "envelopes_bought_by_kind": envelopes_by_kind,  # alias z kamienia M8 §11.7
    "envelopes_free_n": envelopes_free_n,
    "envelope_spent": envelope_spent,
    "env_cards_n": env_cards_n,
    "env_rolled": env_rolled,
    "env_bad_n": env_bad_n,
    "env_rarity_shift_n": env_rarity_shift_n,
    "black_outcome": black_outcome,
    "black_outcomes": black_outcome,  # alias z kamienia
    "cards_drawn": cards_drawn,
    "card_repeat_n": card_repeat_n,
    "card_repeat_base_n": card_repeat_base_n,
    "card_repeat_rate": card_repeat_rate,
    "env_sand_s": _ledger_metric("sand_s"),
    "env_blood": _ledger_metric("blood"),
    "env_souls": _ledger_metric("souls"),
    "env_scrap": _ledger_metric("scrap"),
    "env_years": _ledger_metric("years"),
    "card_sand_s": card_sand_s,
    "gamble_sand_share": gamble_sand_share,
    "curses_applied_n": curses_applied_n,
    "cards_shielded_n": cards_shielded_n,
    "curse_death": curse_death,
    "curse_near_death": curse_near_death,
    "curse_deaths": curse_death,  # alias z kamienia
    "curse_sand_lost_s": curse_sand_lost_s,
    "gamble_death": gamble_death,
    "lives_ended_by_gamble": gamble_death,  # alias ze skilla
    "hand_added_n": hand_added_n,
    "hand_played_n": hand_played_n,
    "hand_cards_played": hand_played_n,  # alias z kamienia
    "hand_burnt_n": hand_burnt_n,
    "hand_discards": hand_burnt_n,  # alias z kamienia
    "hand_full_n": hand_full_n,
    "card_play_rate": card_play_rate,
    "fine_print_n": fine_print_n,
    "fine_print_sign_rate": fine_print_sign_rate,
    "fine_print_seals": fine_print_seals,
    "rerolls_n": rerolls_n,
    "reroll_bad_avoided": reroll_bad_avoided,
    "demon_offers_n": demon_offers_n,
    "charges_used": charges_used,
    "m8_events_n": m8_events_n,
    "ash_pick": ash_pick,
    "blessings_by_id": blessings_by_id,
    "blessing_dist": blessings_by_id,  # alias z kamienia
    # M9
    "years_at_death": _summary_num("years"),
    "scars_years": _summary_num("scars_years"),
    "years_peak": _summary_num("years_peak"),
    "threshold": _summary_num("threshold"),
    "circle": _summary_num("circle"),
    "threshold_matches_circle": threshold_matches_circle,
    "years_gained": years_gained,
    "years_gained_per_min": years_gained_per_min,
    "years_gain_by_group": years_gain_by_group,
    "years_gain_share": years_gain_share,
    "years_sources_share": years_gain_share,  # alias z kamienia M9 §11.7
    "years_marked_per_min": years_marked_per_min,
    "years_time_per_min": years_time_per_min,
    "years_penance_per_min": _years_src_per_min("marked_penance"),  # P-062 A (D83): Naznaczony w Pokucie – raty
    "years_marked_kill_per_min": _years_src_per_min("marked_kill"),
    "years_marked_spare_per_min": _years_src_per_min("marked_spare"),
    "years_over_cap_n": years_over_cap_n,
    "years_max_single_pct": years_max_single_pct,
    "years_spent_by_what": years_spent_by_what,
    "stage_reached": _summary_num("stage_reached"),
    "unrest_stage_dist": _summary_num("stage_reached"),  # alias ze skilla (rozkład = agregat per wariant)
    "stage_first_s": stage_first_s,
    "scene_reached": life_scene,
    "scene_at_s": scene_at_s,
    "life_after_scene_s": life_after_scene_s,
    "won": life_won,
    "win_at_s": win_at_s,
    "time_to_win_s": win_at_s,  # alias z kamienia
    "shackle_offers_n": shackle_offers_n,
    "shackles_picked_n": shackles_picked_n,
    "shackles_skipped_n": shackles_skipped_n,
    "shackles_by_id": shackles_by_id,
    "shackles_offered_by_id": shackles_offered_by_id,
    "shackles_picked_by_tag": shackles_by_tag,
    "shackle_in_style_share": shackle_in_style_share,
    "shackle_tag_vs_profile": shackle_in_style_share,  # alias z kamienia
    "shackle_offer_style_share": shackle_offer_style_share,
    "shackle_pick_times": shackle_pick_times,
    "life_after_first_shackle_s": life_after_first_shackle_s,
    "seals_bought": seals_bought_n,
    "stages_sealed": stages_sealed_n,
    "breaks_bought": breaks_bought_n,
    "last_chance_armed_n": last_chance_armed_n,
    "last_chance_used": last_chance_used_n,
    "bloody_hour_n": bloody_hour_n,
    "blood_hours": bloody_hour_n,
    "body_part_share": body_part_share,
    "body_part_sand_by_part": body_part_sand_by_part,
    "body_parts_sold_n": body_parts_sold_n,
    "sacrifice_first_at_s": sacrifice_first_at_s,
    "sacrifice_sand_share": sacrifice_sand_share,
    "head_given": head_given,
    "head_given_at_s": head_given_at_s,
    "head_only_rate": head_only_rate,
    "body_gone_rate": body_gone_rate,
    "tribute_demanded_n": tribute_demanded_n,
    "tribute_missed_n": tribute_missed_n,
    "tribute_paid_n": tribute_paid_n,
    "tribute_sand_lost_s": tribute_sand_lost_s,
    "tribute_sand_lost_by_n": tribute_sand_lost_by_n,
    "tribute_requested_by_n": tribute_requested_by_n,
    "tribute_sand_lost_share": tribute_sand_lost_share,
    "tribute_death_by_miss": tribute_death_by_miss,
    "tribute_n": tribute_n,
    "tribute_total": tribute_n,
    "tribute_demanded_n": tribute_demanded_n,
    "tribute_missed_n": tribute_missed_n,
    "tribute_paid_share": tribute_paid_share,
    "tribute_quote_vs_income": tribute_quote_vs_income,
    "tribute_min_quote_share": tribute_min_quote_share,
    "tribute_blood_currency_share": tribute_blood_currency_share,
    "tribute_paid_eq_blood": tribute_paid_eq_blood,
    "tribute_income_share": tribute_income_share,
    "tribute_sand_lost_s": tribute_sand_lost_s,
    "tribute_sand_lost_share": tribute_sand_lost_share,
    "tribute_years": tribute_years,
    "tribute_years_share": tribute_years_share,
    "tribute_first_demand_s": tribute_first_demand_s,
    "final_shackle_dist": final_shackle_dist,
    "scene_top_tag": scene_top_tag,
    "profile_shares": _summary_dict("profile_shares"),
    "m9_events_n": m9_events_n,
}  # type: Dict[str, Callable[[List[dict], dict], object]]
LIFE_METRICS.update(M10_METRICS)


# ---------------------------------------------------------------- M11: postacie, wybór Paktu
# Zdarzenia (API.md §3.z): life_started.character / character_effects / start_machine / pacts,
# character_unlocked {character, life, mode, goals, unlocked}, character_selected {character, source, locked},
# pact_chosen {pact, circle, carved, auto}, helper_added.origin = character, machine_cycle_started.manual_mult/placed_by.

def _started(life_events):
    for ev in life_events:
        if ev.get("e") == "life_started":
            return ev.get("p", {})
    return {}


def character_onehot(life_events, life_summary):
    """{postać: 1} z `life_started.character` – kontrola, że runner zagrał tą postacią."""
    c = _started(life_events).get("character") or life_summary.get("character")
    return None if not c else {str(c): 1.0}


def start_machine_onehot(life_events, life_summary):
    """{Maszyna startowa: 1} z `life_started.start_machine` (H2: Skazaniec/Hazardzista/Zegarmistrz key_chest,
    Rzeźnik sand_cage, Pokutnik glass_walk)."""
    m = _started(life_events).get("start_machine")
    return None if not m else {str(m): 1.0}


def character_effects_n(life_events, life_summary):
    """Liczba efektów postaci nałożonych na starcie (`life_started.character_effects`; Skazaniec 0, reszta 2)."""
    return float(len(_started(life_events).get("character_effects") or []))


def pacts_active(life_events, life_summary):
    """{Pakt: 1} aktywnych w tym życiu (`life_started.pacts`); brak = {} (NO PACT / brak wyrytych)."""
    return {str(x): 1.0 for x in (_started(life_events).get("pacts") or [])}


def pacts_active_n(life_events, life_summary):
    return float(len(_started(life_events).get("pacts") or []))


def _cycles(life_events):
    return [ev.get("p", {}) for ev in life_events if ev.get("e") == "machine_cycle_started"]


def manual_mult(life_events, life_summary):
    """Średnie `manual_action_time_mult` na cyklach uruchomionych przez gracza (`placed_by = player`);
    po P-073 (D83) wszyscy 1,0 (stat zostaje jako dźwignia; przed P-073 Zegarmistrz 1,2). None – brak cykli gracza."""
    v = [float(p.get("manual_mult", 1.0)) for p in _cycles(life_events) if p.get("placed_by") == "player"]
    return round(sum(v) / len(v), 4) if v else None


def manual_cycle_share(life_events, life_summary):
    """Udział cykli uruchomionych przez gracza (reszta: pomocnik, kryształ) – na ile minus Zegarmistrza w ogóle działa."""
    c = _cycles(life_events)
    return round(sum(1 for p in c if p.get("placed_by") == "player") / len(c), 4) if c else None


def manual_extra_work_s(life_events, life_summary):
    """Σ sekund pracy Maszyn dołożonych przez `manual_mult` (work_s × (1 − 1/mult) na cyklach gracza) – koszt minusa
    Zegarmistrza w czasie Maszyn (nie piasku)."""
    tot = 0.0
    for p in _cycles(life_events):
        m = float(p.get("manual_mult", 1.0) or 1.0)
        if p.get("placed_by") == "player" and m > 0:
            tot += float(p.get("work_s", 0.0) or 0.0) * (1.0 - 1.0 / m)
    return round(tot, 2)


def character_helpers_n(life_events, life_summary):
    """Pomocnicy dodani przez postać (`helper_added.origin = character`; Zegarmistrz: 1 Kat na 0:00)."""
    return float(sum(1 for ev in life_events
                     if ev.get("e") == "helper_added" and ev.get("p", {}).get("origin") == "character"))


def family_built_n(life_events, life_summary):
    """{rodzina: n} zbudowanych sztuk (`machine_built.family`, bez startowej `free`) – `butcher_penance_use`
    (czy minus Rzeźnika zmienia budowę Pokuty)."""
    out = {}
    for ev in life_events:
        if ev.get("e") != "machine_built":
            continue
        p = ev.get("p", {})
        if p.get("free"):
            continue
        f = str(p.get("family", "?"))
        out[f] = out.get(f, 0.0) + 1.0
    return out


def unlocks_in_life(life_events, life_summary):
    """Liczba `character_unlocked` po tym życiu (dwa naraz → dwie plansze)."""
    return float(sum(1 for ev in life_events if ev.get("e") == "character_unlocked"))


def _first_s(life_events, pred):
    t0 = _tick_s(life_events)
    for ev in life_events:
        if pred(ev):
            return round(int(ev.get("t", 0)) * t0, 2)
    return None


def first_blood_s(life_events, life_summary):
    """Sekunda pierwszej zarobionej Krwi (`currency_changed {currency: blood, delta > 0}`); None = 0 Krwi w życiu
    (Pokutnik po Q-211 – Szklana Ścieżka daje same Dusze)."""
    return _first_s(life_events, lambda ev: ev.get("e") == "currency_changed"
                    and ev.get("p", {}).get("currency") == "blood" and float(ev.get("p", {}).get("delta", 0) or 0) > 0)


def first_souls_s(life_events, life_summary):
    """Sekunda pierwszych zarobionych Dusz (Rzeźnik po Q-211 – Klatka z Piaskiem daje samą Krew)."""
    return _first_s(life_events, lambda ev: ev.get("e") == "currency_changed"
                    and ev.get("p", {}).get("currency") == "souls" and float(ev.get("p", {}).get("delta", 0) or 0) > 0)


def first_schematic_buy_s(life_events, life_summary):
    """Sekunda pierwszego kupionego schematu (`schematic_bought {source: buy}`; startowy `source: start` nie liczy)."""
    return _first_s(life_events, lambda ev: ev.get("e") == "schematic_bought" and ev.get("p", {}).get("source") == "buy")


def first_schematic_buy_id(life_events, life_summary):
    """{id schematu: 1} – pierwszy kupiony schemat (`source: buy`)."""
    for ev in life_events:
        if ev.get("e") == "schematic_bought" and ev.get("p", {}).get("source") == "buy":
            return {str(ev["p"].get("schematic", "?")): 1.0}
    return {}


def blood_zero_life(life_events, life_summary):
    """1 = życie bez ani jednej Krwi (udział żyć = średnia)."""
    return 0.0 if first_blood_s(life_events, life_summary) is not None else 1.0


def _exec_upkeeps(life_events):
    return [ev.get("p", {}) for ev in life_events
            if ev.get("e") == "helper_upkeep" and ev.get("p", {}).get("class") == "executioner"]


def exec_upkeep_amount(life_events, life_summary):
    """Średnia kwota jednego utrzymania Kata (`helper_upkeep.amount`, class executioner); Zegarmistrz po P-073 = 15
    (5 × `characters.clockmaker_upkeep_mult` 3,0), reszta 5. None – brak Kata w życiu."""
    v = [float(p.get("amount", 0) or 0) for p in _exec_upkeeps(life_events)]
    return round(sum(v) / len(v), 3) if v else None


def exec_upkeep_n(life_events, life_summary):
    """Liczba naliczeń utrzymania Kata (co `helpers.upkeep_every_s`)."""
    return float(len(_exec_upkeeps(life_events)))


def exec_upkeep_blood(life_events, life_summary):
    """Σ Krwi zapłaconej za Kata (`paid: true`) – koszt minusa Zegarmistrza w walucie."""
    return float(sum(round(float(p.get("amount", 0) or 0)) for p in _exec_upkeeps(life_events) if p.get("paid")))


def exec_unpaid_n(life_events, life_summary):
    """Naliczenia utrzymania Kata bez Krwi (`paid: false` → Kat stoi `UNPAID`)."""
    return float(sum(1 for p in _exec_upkeeps(life_events) if not p.get("paid")))


def exec_unpaid_share(life_events, life_summary):
    """Udział naliczeń Kata bez zapłaty; None – brak Kata."""
    u = _exec_upkeeps(life_events)
    return round(sum(1 for p in u if not p.get("paid")) / len(u), 4) if u else None


def key_chest_buy_currency(life_events, life_summary):
    """Krew + Dusze pobrane przy `buy_schematic key_chest` (P-072: 0). None – Skrzynia nie była kupowana
    (startowa `source: start` nie liczy)."""
    last_action = None
    for i, ev in enumerate(life_events):
        e = ev.get("e")
        if e == "action":
            last_action = i
        elif e == "schematic_bought":
            p = ev.get("p", {})
            if p.get("schematic") == "key_chest" and p.get("source") == "buy":
                lo = last_action if last_action is not None else i
                tot = 0.0
                for ev2 in life_events[lo:i]:
                    p2 = ev2.get("p", {})
                    if ev2.get("e") == "currency_changed" and p2.get("source") == "schematic" \
                            and p2.get("currency") in ("blood", "souls"):
                        tot += abs(float(p2.get("delta", 0) or 0))
                return tot
    return None


M11_METRICS = {
    "exec_upkeep_amount": exec_upkeep_amount,
    "exec_upkeep_n": exec_upkeep_n,
    "exec_upkeep_blood": exec_upkeep_blood,
    "exec_unpaid_n": exec_unpaid_n,
    "exec_unpaid_share": exec_unpaid_share,
    "key_chest_buy_currency": key_chest_buy_currency,
    "first_blood_s": first_blood_s,
    "first_souls_s": first_souls_s,
    "first_schematic_buy_s": first_schematic_buy_s,
    "first_schematic_buy_id": first_schematic_buy_id,
    "blood_zero_life": blood_zero_life,
    "character_onehot": character_onehot,
    "start_machine": start_machine_onehot,
    "character_effects_n": character_effects_n,
    "pacts_active": pacts_active,
    "pacts_active_n": pacts_active_n,
    "manual_mult": manual_mult,
    "manual_cycle_share": manual_cycle_share,
    "manual_extra_work_s": manual_extra_work_s,
    "character_helpers_n": character_helpers_n,
    "family_built_n": family_built_n,
    "unlocks_in_life": unlocks_in_life,
    "clockmaker_helper_share": _summary_num("automation_share"),  # 12_postacie §7 (alarm > 0,90 u Zegarmistrza)
    "life_length_by_character": life_length_s,  # alias z kamienia §11.7 (grupa = postać)
}
LIFE_METRICS.update(M11_METRICS)


# ---------------------------------------------------------------- M12: samouczek (kolejka), pierwsze życie
# Zdarzenia (API.md, mechaniki/14 §10.2, symulacja.md §M12): tutorial_queued {flag, priority}, tutorial_shown
# {flag, life, seen, priority}, tutorial_dropped {flag, reason}, tutorial_hint. Bot `nowicjusz` (Q-134, Q-225).

def _count_m12(life_events, name):
    return sum(1 for ev in life_events if ev.get("e") == name)


def tutorial_shown_n(life_events: List[dict], life_summary: dict) -> Optional[float]:
    """M12: kwestie samouczka pokazane w tym życiu (`tutorial_shown`) – alarm > 15 w życiu 1 (Q-225)."""
    return float(_count_m12(life_events, "tutorial_shown"))


def tutorial_queued_n(life_events: List[dict], life_summary: dict) -> Optional[float]:
    """M12: kwestie, które trafiły do kolejki (`tutorial_queued`)."""
    return float(_count_m12(life_events, "tutorial_queued"))


def tutorial_dropped_n(life_events: List[dict], life_summary: dict) -> Optional[float]:
    """M12: kwestie wyrzucone z kolejki (`tutorial_dropped` – ttl, przepełnienie, koniec życia)."""
    return float(_count_m12(life_events, "tutorial_dropped"))


def tutorial_lost_share(life_events: List[dict], life_summary: dict) -> Optional[float]:
    """M12: udział kwestii z kolejki, które przepadły (dropped / queued); None bez kolejki."""
    q = _count_m12(life_events, "tutorial_queued")
    return _count_m12(life_events, "tutorial_dropped") / q if q else None


def tutorial_drop_reasons(life_events: List[dict], life_summary: dict) -> Optional[dict]:
    """M12: powody `tutorial_dropped.reason` (liczby)."""
    out = {}  # type: Dict[str, float]
    for ev in life_events:
        if ev.get("e") == "tutorial_dropped":
            r = str(ev.get("p", {}).get("reason", "?"))
            out[r] = out.get(r, 0.0) + 1.0
    return out


M12_METRICS = {
    "tutorial_shown_n": tutorial_shown_n,
    "tutorial_queued_n": tutorial_queued_n,
    "tutorial_dropped_n": tutorial_dropped_n,
    "tutorial_lost_share": tutorial_lost_share,
    "tutorial_drop_reasons": tutorial_drop_reasons,
}
LIFE_METRICS.update(M12_METRICS)


# ---------------------------------------------------------------- v3 (Q-249, D194): zamknięta Koperta, faza demona, CONTINUE
# Zdarzenia: envelope_placed {envelope, pick, count, free} (stan closed) → tear_envelope → envelope_torn (API §2.3, §3);
# faza demona = snapshot `run.demon_phase` bez zdarzenia – liczona z `unrest_stage.stage` (+ Próg: demon_scene_started,
# game_won) przez tablicę `demon.phase_by_stage` / `phase_threshold` czytaną z data/balance.json (tylko odczyt danych);
# koniec gry: game_won → continue_end → life_settled reason game_won (D196: plansza Kręgu przed CONTINUE).

_DEMON_PHASE = None


def _demon_phase_table():
    global _DEMON_PHASE
    if _DEMON_PHASE is None:
        path = _os.path.join(_os.path.dirname(_os.path.dirname(_os.path.dirname(_os.path.abspath(__file__)))),
                             "data", "balance.json")
        try:
            d = json.load(open(path, encoding="utf-8")).get("demon", {})
            _DEMON_PHASE = ([int(x) for x in d.get("phase_by_stage", [1, 1, 2, 2, 3])], int(d.get("phase_threshold", 3)))
        except (OSError, ValueError):
            _DEMON_PHASE = ([1, 1, 2, 2, 3], 3)
    return _DEMON_PHASE


def envelope_closed_n(life_events: List[dict], life_summary: dict) -> Optional[float]:
    """v3: Koperty położone zamknięte (`envelope_placed`) – przy `open_sealed` true = liczba kupionych Kopert."""
    return float(sum(1 for ev in life_events if ev.get("e") == "envelope_placed"))


def envelope_tear_delay_s(life_events: List[dict], life_summary: dict) -> Optional[float]:
    """v3: średni czas `envelope_placed` → `envelope_torn` (s, ticki × tick_seconds; gra stoi – pauza `envelope`).
    None bez zamkniętych Kopert. Boty rozrywają od razu (~1 krok), nowicjusz po opóźnieniu tury."""
    ts, out, open_t = _tick_s(life_events), [], None
    for ev in life_events:
        if ev.get("e") == "envelope_placed":
            open_t = int(ev.get("t", 0))
        elif ev.get("e") == "envelope_torn" and open_t is not None:
            out.append((int(ev.get("t", 0)) - open_t) * ts)
            open_t = None
    return round(sum(out) / len(out), 2) if out else None


def _phase_marks(life_events):
    table, thr = _demon_phase_table()
    marks = [(0.0, table[0] if table else 1)]
    for ev in life_events:
        e = ev.get("e")
        if e == "unrest_stage":
            st = int(ev.get("p", {}).get("stage", 0))
            if 0 <= st < len(table):
                marks.append((float(ev.get("p", {}).get("life_time_s", 0) or 0), table[st]))
        elif e in ("demon_scene_started", "game_won"):
            p = ev.get("p", {})
            marks.append((float(p.get("life_time_s", p.get("time_s", 0)) or 0), thr))
    return marks


def demon_phase_max(life_events: List[dict], life_summary: dict) -> Optional[float]:
    """v3: najwyższa faza demona The Veiled One (1–3) w życiu (`run.demon_phase` – z etapów Niepokoju i Progu)."""
    return float(max(ph for _, ph in _phase_marks(life_events)))


def demon_phase_time_s(life_events: List[dict], life_summary: dict) -> Optional[dict]:
    """v3: sekundy życia (bez pauz, `life_time_s`) w każdej fazie demona – czy gracz w ogóle widzi fazę 2/3."""
    end = life_length_s(life_events, life_summary)
    if end is None:
        return None
    marks = sorted(_phase_marks(life_events), key=lambda m: m[0])
    out = {}  # type: Dict[str, float]
    cur = marks[0][1]
    last = 0.0
    for t, ph in marks[1:] + [(float(end), None)]:
        t = min(max(t, last), float(end))
        out[str(cur)] = round(out.get(str(cur), 0.0) + (t - last), 1)
        last = t
        if ph is not None:
            cur = max(cur, ph)
    return out


def game_end_settled_ok(life_events: List[dict], life_summary: dict) -> Optional[float]:
    """v3 / D196: po `game_won` życie kończy się przez CONTINUE (`continue_end`) z reason game_won – 1/0;
    None = życie bez wygranej."""
    if not any(ev.get("e") == "game_won" for ev in life_events):
        return None
    cont = any(ev.get("e") == "action" and ev.get("p", {}).get("id") == "continue_end" and ev.get("p", {}).get("ok", True)
               for ev in life_events)
    return 1.0 if cont and str(life_summary.get("reason", "")) == "game_won" else 0.0


def life_bought_machine_envelope(life_events: List[dict], life_summary: dict) -> Optional[float]:
    """M12 (mechaniki/14 §7 `life1_actions`): 1, gdy w życiu jest udane `build_machine` i udane `buy_envelope`."""
    ids = {ev.get("p", {}).get("id") for ev in life_events
           if ev.get("e") == "action" and ev.get("p", {}).get("ok", True)}
    return 1.0 if "build_machine" in ids and "buy_envelope" in ids else 0.0


V3_METRICS = {
    "envelope_closed_n": envelope_closed_n,
    "envelope_tear_delay_s": envelope_tear_delay_s,
    "demon_phase_max": demon_phase_max,
    "demon_phase_time_s": demon_phase_time_s,
    "game_end_settled_ok": game_end_settled_ok,
    "life_bought_machine_envelope": life_bought_machine_envelope,
}
LIFE_METRICS.update(V3_METRICS)


# ---------------------------------------------------------------- 22.11.2026: draft perków zamiast drzewka (autor)
# Pytanie autora: level-up draft co X Lat zamiast drzewka za Krew/Dusze. Mierzymy: kiedy padają progi Lat (peak),
# ile byłoby draftów przy różnych X i jaki udział wydatków walut idzie dziś w drzewko (ujście walut).
DRAFT_YEARS_MARKS = (5, 10, 15, 20, 25, 30, 40, 50, 55, 60, 70, 80, 90, 100)
DRAFT_X = (5, 10, 15)
SHACKLE_MARKS = (20, 40, 55, 70, 80, 90)  # data/circles.json Krąg I stage_pcts × Próg 100


def _years_peak_cross(life_events):
    """[(sekunda życia, peak)] z `years_changed.peak` (Lata zdobyte; wydatki nie obniżają peak)."""
    ts = _tick_s(life_events)
    out = []
    for ev in life_events:
        if ev.get("e") == "years_changed":
            pk = ev.get("p", {}).get("peak")
            if pk is not None:
                out.append((int(ev.get("t", 0)) * ts, float(pk)))
    return out


def years_peak_cross_s(life_events, life_summary):
    """Sekunda życia, w której Run.years_peak pierwszy raz ≥ k (k z DRAFT_YEARS_MARKS); brak klucza = nie doszedł."""
    out = {}
    for t, pk in _years_peak_cross(life_events):
        for k in DRAFT_YEARS_MARKS:
            if pk >= k and str(k) not in out:
                out[str(k)] = round(t, 1)
    return out


def years_peak_end(life_events, life_summary):
    """Run.years_peak na końcu życia (max z `years_changed.peak`; awaryjnie summary `years_peak`)."""
    c = _years_peak_cross(life_events)
    if c:
        return max(pk for _, pk in c)
    return _summary_num("years_peak")(life_events, life_summary)


def drafts_n_by_x(life_events, life_summary):
    """Ile draftów dałoby życie: `x<X>` = floor(peak / X), `kajdany` = progi Kajdan Kręgu I osiągnięte."""
    pk = years_peak_end(life_events, life_summary) or 0.0
    out = {"x%d" % x: float(int(pk // x)) for x in DRAFT_X}
    out["kajdany"] = float(sum(1 for m in SHACKLE_MARKS if pk >= m))
    return out


def _spend_group(src):
    s = str(src)
    if s.startswith("envelope"):
        return "envelope"
    if s.startswith("room"):
        return "room"
    return s


def _spend_by(cur, life_events):
    out = {}
    for ev in life_events:
        if ev.get("e") != "currency_changed":
            continue
        p = ev.get("p", {})
        if p.get("currency") != cur:
            continue
        d = float(p.get("delta", 0) or 0)
        if d < 0:
            g = _spend_group(p.get("source", "?"))
            out[g] = out.get(g, 0.0) - d
    return out


def _spend_share(cur):
    def f(life_events, life_summary):
        d = _spend_by(cur, life_events)
        tot = sum(d.values())
        return {k: round(v / tot, 3) for k, v in d.items()} if tot else {}
    f.__doc__ = ("Udział ujść waluty %s w jej wydatkach (Σ ujemnych `currency_changed.delta` wg `source`; "
                 "envelope:* → envelope, room:* → room)." % cur)
    return f


def _spend_total(cur):
    def f(life_events, life_summary):
        return round(sum(_spend_by(cur, life_events).values()), 1)
    f.__doc__ = "Σ waluty %s wydanej w życiu (ujemne `currency_changed.delta`)." % cur
    return f


def _unspent_share(cur):
    def f(life_events, life_summary):
        tot = _summary_num(cur + "_total")(life_events, life_summary)
        if not tot:
            return None
        return round(1.0 - sum(_spend_by(cur, life_events).values()) / tot, 3)
    f.__doc__ = "Waluta %s niewydana / zdobyta (wg `currency_changed`)." % cur
    return f


DRAFT_METRICS = {
    "years_peak_cross_s": years_peak_cross_s,
    "years_peak_end": years_peak_end,
    "drafts_n_by_x": drafts_n_by_x,
    "spend_share_blood": _spend_share("blood"),
    "spend_share_souls": _spend_share("souls"),
    "spend_total_blood": _spend_total("blood"),
    "spend_total_souls": _spend_total("souls"),
    "unspent_share_blood": _unspent_share("blood"),
    "unspent_share_souls": _unspent_share("souls"),
}
LIFE_METRICS.update(DRAFT_METRICS)


# ---------------------------------------------------------------- Automat 3×3 + bonus (21.12.2026)
# Zdarzenia: `reels_spun` (zwykły spin: cost.sand, total {blood, souls, sand}, tier, wins[], bonus_triggered,
# respin), `reels_bonus_spun` (spin bonusu: total {blood, souls, sand, schematics[]}, prizes[], triple, jackpot),
# `reels_survivor_picked`, `schematic_bought` (source reels = schematic z bonusu). Bot gra polityką `params.reels`
# (BotBase.reels_step, tools/sim/bots.md). Schematy tier II–III – tylko stąd (decyzja autora 21.12.2026).
# Punkty „pts”: 1 Krew = 1 Dusza = 1 s piasku, Ocalony = REEL_PTS_SURVIVOR, schemat = REEL_PTS_SCHEMATIC
# (w danych nie ma kursu walut – to konwencja Analityka do porównań %, nie liczba gry).

REEL_PTS_SURVIVOR = 15.0
REEL_PTS_SCHEMATIC = 60.0


def _reel_spins(life_events):
    return [p for p in _evs(life_events, "reels_spun") if not p.get("respin")]


def reel_spins(life_events, life_summary):
    """Zwykłe obroty automatu w życiu (`reels_spun`, bez respinu mocy klasy)."""
    return float(len(_reel_spins(life_events)))


def reel_cost_s(life_events, life_summary):
    """Piasek wydany na obroty (Σ `reels_spun.cost.sand`; darmowy spin mocy klasy = 0)."""
    return round(sum(float((p.get("cost") or {}).get("sand", 0) or 0) for p in _evs(life_events, "reels_spun")), 2)


def reel_cost_share(life_events, life_summary):
    """Piasek na obroty / długość życia (ile życia kosztuje automat)."""
    lt = life_length_s(life_events, life_summary)
    return None if not lt else round(reel_cost_s(life_events, life_summary) / lt, 4)


def reel_bonus_n(life_events, life_summary):
    """Wejścia w bonus (`reels_spun.bonus_triggered`)."""
    return float(sum(1 for p in _reel_spins(life_events) if p.get("bonus_triggered")))


def reel_bonus_spins(life_events, life_summary):
    """Spiny maszyny bonusowej (`reels_bonus_spun`)."""
    return float(len(_evs(life_events, "reels_bonus_spun")))


def reel_bonus_per_100(life_events, life_summary):
    """Wejścia w bonus na 100 zwykłych obrotów (None – brak obrotów)."""
    n = len(_reel_spins(life_events))
    return None if n == 0 else round(100.0 * reel_bonus_n(life_events, life_summary) / n, 3)


def reel_hit_rate(life_events, life_summary):
    """Obroty z wygraną (linia lub scatter) / obroty."""
    sp = _reel_spins(life_events)
    return None if not sp else round(sum(1 for p in sp if p.get("wins")) / len(sp), 4)


def reel_tier_dist(life_events, life_summary):
    """Obroty wg poziomu wygranej `tier` (0 brak … 3 wielka) + `total`."""
    out = {}
    for p in _reel_spins(life_events):
        k = "tier%d" % int(p.get("tier", 0) or 0)
        out[k] = out.get(k, 0.0) + 1.0
    out["total"] = float(len(_reel_spins(life_events)))
    return out


def reel_schematics(life_events, life_summary):
    """Schematy z bonusu (`schematic_bought.source = reels`): `total`, `tier2`, `tier3`, `first_s`, `first_tier2_s`,
    `first_tier3_s` (sekunda życia; brak klucza = nie padło)."""
    out = {"total": 0.0, "tier2": 0.0, "tier3": 0.0}
    for p in _evs(life_events, "schematic_bought"):
        if p.get("source") != "reels":
            continue
        t = float(p.get("life_time_s", 0) or 0)
        tier = int(p.get("tier", 0) or 0)
        out["total"] += 1.0
        if tier in (2, 3):
            out["tier%d" % tier] += 1.0
        if "first_s" not in out:
            out["first_s"] = round(t, 1)
        if tier in (2, 3) and "first_tier%d_s" % tier not in out:
            out["first_tier%d_s" % tier] = round(t, 1)
    return out


def reel_schematics_n(life_events, life_summary):
    """Schematy z bonusu w życiu (liczba)."""
    return reel_schematics(life_events, life_summary)["total"]


def reel_first_schematic_s(life_events, life_summary):
    """Sekunda życia pierwszego schematu z bonusu (None – brak)."""
    return reel_schematics(life_events, life_summary).get("first_s")


def reel_payout(life_events, life_summary):
    """Wypłaty automatu w życiu: zwykłe spiny + spiny bonusu – `blood`, `souls`, `sand` (s), `survivors`, `schematics`."""
    out = {"blood": 0.0, "souls": 0.0, "sand": 0.0, "survivors": 0.0, "schematics": 0.0}
    for p in _evs(life_events, "reels_spun"):
        t = p.get("total") or {}
        for k in ("blood", "souls", "sand"):
            out[k] += float(t.get(k, 0) or 0)
        for w in p.get("wins") or []:
            if w.get("res") == "survivor":
                out["survivors"] += float(w.get("amount", 0) or 0)
    for p in _evs(life_events, "reels_bonus_spun"):
        t = p.get("total") or {}
        for k in ("blood", "souls", "sand"):
            out[k] += float(t.get(k, 0) or 0)
        out["schematics"] += float(len(t.get("schematics") or []))
    return {k: round(v, 2) for k, v in out.items()}


def reel_rtp_pts(life_events, life_summary):
    """Zwrot automatu = (Krew + Dusze + piasek + Ocaleni × 15 + schematy × 60) / piasek wydany na obroty
    (konwencja pts). None – brak kosztu."""
    cost = reel_cost_s(life_events, life_summary)
    if cost <= 0:
        return None
    pay = reel_payout(life_events, life_summary)
    pts = pay["blood"] + pay["souls"] + pay["sand"] + REEL_PTS_SURVIVOR * pay["survivors"] \
        + REEL_PTS_SCHEMATIC * pay["schematics"]
    return round(pts / cost, 3)


def reel_net_sand_s(life_events, life_summary):
    """Netto piasku z automatu: wypłacony piasek − koszt obrotów (s)."""
    return round(reel_payout(life_events, life_summary)["sand"] - reel_cost_s(life_events, life_summary), 2)


def tier23_built_n(life_events, life_summary):
    """Zbudowane sztuki tier II + III w życiu (`machine_built`, tier ≥ 2, nie darmowe)."""
    return float(sum(1 for p in _evs(life_events, "machine_built") if int(p.get("tier", 0) or 0) >= 2))


def tier23_loot_share(life_events, life_summary):
    """Udział łupu (Krew + Dusze) z Maszyn tier II/III w całym łupie Maszyn (None – brak łupu)."""
    tot = hi = 0.0
    for p in _outcomes(life_events):
        v = float(p.get("blood", 0) or 0) + float(p.get("souls", 0) or 0)
        tot += v
        if int(p.get("tier", 1) or 1) >= 2:
            hi += v
    return None if tot <= 0 else round(hi / tot, 4)


REEL_METRICS = {
    "reel_spins": reel_spins,
    "reel_cost_s": reel_cost_s,
    "reel_cost_share": reel_cost_share,
    "reel_bonus_n": reel_bonus_n,
    "reel_bonus_spins": reel_bonus_spins,
    "reel_bonus_per_100": reel_bonus_per_100,
    "reel_hit_rate": reel_hit_rate,
    "reel_tier_dist": reel_tier_dist,
    "reel_schematics": reel_schematics,
    "reel_schematics_n": reel_schematics_n,
    "reel_first_schematic_s": reel_first_schematic_s,
    "reel_payout": reel_payout,
    "reel_rtp_pts": reel_rtp_pts,
    "reel_net_sand_s": reel_net_sand_s,
    "tier23_built_n": tier23_built_n,
    "tier23_loot_share": tier23_loot_share,
}
LIFE_METRICS.update(REEL_METRICS)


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


def _won_idx(summary):
    for i, ls in enumerate(_lives(summary), 1):
        if ls.get("won") or str(ls.get("reason", "")) == "game_won":
            return i
    return None


def lives_to_win(events: List[dict], summary: dict, run_info: dict) -> Optional[float]:
    """Numer życia z pierwszą wygraną w sesji (D7: 15–25; alarm < 8); None = brak wygranej."""
    i = _won_idx(summary)
    return None if i is None else float(i)


def session_won(events: List[dict], summary: dict, run_info: dict) -> Optional[float]:
    """1 = w sesji padła wygrana (win_rate = średnia), 0 – nie."""
    return 1.0 if _won_idx(summary) is not None else 0.0 if _lives(summary) else None


def wins_n(events: List[dict], summary: dict, run_info: dict) -> Optional[float]:
    lv = _lives(summary)
    return float(sum(1 for ls in lv if ls.get("won") or str(ls.get("reason", "")) == "game_won")) if lv else None


def win_life_s(events: List[dict], summary: dict, run_info: dict) -> Optional[float]:
    """Długość życia z pierwszą wygraną (D7: 2400–3000 s)."""
    i = _won_idx(summary)
    return None if i is None else float(_lives(summary)[i - 1].get("seconds", 0) or 0)


def campaign_time_to_win_s(events: List[dict], summary: dict, run_info: dict) -> Optional[float]:
    """Σ sekund gry wszystkich żyć do pierwszej wygranej włącznie (kampania Kręgu I – D7 6–10 h)."""
    i = _won_idx(summary)
    if i is None:
        return None
    return round(sum(float(ls.get("seconds", 0) or 0) for ls in _lives(summary)[:i]), 1)


def lives_to_first_scene(events: List[dict], summary: dict, run_info: dict) -> Optional[float]:
    for i, ls in enumerate(_lives(summary), 1):
        if ls.get("scene_reached"):
            return float(i)
    return None


def circle_final(events: List[dict], summary: dict, run_info: dict) -> Optional[float]:
    m = summary.get("meta") or {}
    return float(m.get("circle_unlocked", 1)) if m else None


def best_years_final(events: List[dict], summary: dict, run_info: dict) -> Optional[float]:
    m = summary.get("meta") or {}
    return float(m.get("best_years", 0)) if m and "best_years" in m else None


def unlock_life_index(events: List[dict], summary: dict, run_info: dict):
    """M11: {postać: numer życia, po którym padło odblokowanie} z `character_unlocked.life` (numer życia konta –
    od świeżego konta = numer życia kampanii). Brak klucza = nie odblokowana w sesji (agregat: n = liczba sesji z
    odblokowaniem)."""
    out = {}
    for ev in events:
        if ev.get("e") == "character_unlocked":
            p = ev.get("p", {})
            c = str(p.get("character", "?"))
            if c not in out:
                out[c] = float(p.get("life", ev.get("life", 0)))
    return out


def character_pick_share(events: List[dict], summary: dict, run_info: dict):
    """M11: {postać: udział startów} z `character_selected` (headless: jedna postać na sesję; M13 – optymalizator)."""
    picks = [str(ev.get("p", {}).get("character", "?")) for ev in events if ev.get("e") == "character_selected"]
    return {c: round(picks.count(c) / len(picks), 4) for c in set(picks)} if picks else {}


def pact_pick_share(events: List[dict], summary: dict, run_info: dict):
    """M11: {Pakt | none: udział wyborów} z `pact_chosen` (Krąg V+; `auto` = jedyny wyryty, D13c)."""
    picks = [str(ev.get("p", {}).get("pact", "") or "none") for ev in events if ev.get("e") == "pact_chosen"]
    return {c: round(picks.count(c) / len(picks), 4) for c in set(picks)} if picks else {}


def pact_choices_n(events: List[dict], summary: dict, run_info: dict) -> Optional[float]:
    """M11: liczba `pact_chosen` w sesji (wybór obowiązuje całą grę na Kręgu – ma być ≤ 1 na Krąg)."""
    return float(sum(1 for ev in events if ev.get("e") == "pact_chosen"))


def first_life_s(events: List[dict], summary: dict, run_info: dict) -> Optional[float]:
    """M12: długość pierwszego życia sesji w s (`lives[0].seconds`) – nowicjusz na nowym koncie: cel 150–240."""
    ls = _lives(summary)
    if not ls:
        return None
    v = ls[0].get("seconds")
    if v is None and ls[0].get("ticks") is not None:
        v = float(ls[0]["ticks"]) * 0.05
    return float(v) if v is not None else None


_TUT_FLAGS = None


def _tutorial_flags():
    """Lista flag z data/tutorial.json (tylko id – liczenie, bez zasad)."""
    global _TUT_FLAGS
    if _TUT_FLAGS is None:
        path = _os.path.join(_os.path.dirname(_os.path.dirname(_os.path.dirname(_os.path.abspath(__file__)))),
                             "data", "tutorial.json")
        try:
            _TUT_FLAGS = sorted({str(e.get("flag")) for e in json.load(open(path, encoding="utf-8")).get("entries", [])
                                 if isinstance(e, dict) and e.get("flag")})
        except (OSError, ValueError):
            _TUT_FLAGS = []
    return _TUT_FLAGS


def tutorial_never_shown_n(events: List[dict], summary: dict, run_info: dict) -> Optional[float]:
    """M12 (mechaniki/14 §7 `step_never_shown`): flagi samouczka z data/tutorial.json niepokazane w całej sesji."""
    flags = _tutorial_flags()
    if not flags:
        return None
    seen = {str(ev.get("p", {}).get("flag")) for ev in events if ev.get("e") == "tutorial_shown"}
    return float(sum(1 for f in flags if f not in seen))


def tutorial_never_shown(events: List[dict], summary: dict, run_info: dict) -> Optional[dict]:
    """M12: które flagi nie padły w sesji (1 = niepokazana) – `sumy` po sesjach = martwe warunki."""
    seen = {str(ev.get("p", {}).get("flag")) for ev in events if ev.get("e") == "tutorial_shown"}
    return {f: (0.0 if f in seen else 1.0) for f in _tutorial_flags()}


def unlocked_final_n(events: List[dict], summary: dict, run_info: dict) -> Optional[float]:
    """M11: postacie odblokowane na koniec sesji (`meta.characters_unlocked`)."""
    m = summary.get("meta") or {}
    return float(len(m.get("characters_unlocked", []))) if m else None


SESSION_METRICS = {
    "lives_ok": lives_ok,
    "lives_without_purchase": lives_without_purchase,
    "power_jump": power_jump,
    "perks_final": perks_final,
    "first_purchase_life": first_purchase_life,
    "scars_sum": scars_sum,
    "tutorial_flags_seen": tutorial_flags_seen,
    "tutorial_repeats": tutorial_repeats,
    # M9
    "lives_to_win": lives_to_win,
    "session_won": session_won,
    "win_rate": session_won,
    "wins_n": wins_n,
    "win_life_s": win_life_s,
    "campaign_time_to_win_s": campaign_time_to_win_s,
    "lives_to_first_scene": lives_to_first_scene,
    "circle_final": circle_final,
    "best_years_final": best_years_final,
    # M11 (słownikowe → kolumny `nazwa.klucz`)
    "unlock_life_index": unlock_life_index,
    "character_pick_share": character_pick_share,
    "pact_pick_share": pact_pick_share,
    "pact_choices_n": pact_choices_n,
    "unlocked_final_n": unlocked_final_n,
    # M12
    "first_life_s": first_life_s,
    "tutorial_never_shown_n": tutorial_never_shown_n,
    # `tutorial_never_shown` (słownik 73 flag) poza rejestrem – rozdmuchuje wynik.json; do kampanii 25 żyć (M13) wołać ręcznie
}  # type: Dict[str, Callable[[List[dict], dict, dict], object]]


def known(name: str) -> bool:
    return name in LIFE_METRICS or name in SESSION_METRICS


def expand(name: str, value) -> Dict[str, Optional[float]]:
    """Metryka liczbowa → {name: v}; słownikowa → {name.klucz: v} (kolumny w dane.csv)."""
    if isinstance(value, dict):
        return {"%s.%s" % (name, k): v for k, v in sorted(value.items())}
    return {name: value}


# ---------------------------------------------------------------- agregaty

def aggregate(values: List[float]) -> dict:
    """Mediana, IQR (Q1–Q3, metoda inclusive), min, max, n; `mean` (M5 – udział żyć dla metryk 0/1)."""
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
        "mean": round(statistics.fmean(vals), 4),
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
