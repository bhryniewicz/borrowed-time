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


def sand_net_rate_60s(life_events: List[dict], life_summary: dict) -> Optional[float]:
    """Najwyższa zmiana piasku w oknie 60 s gry bez pauzy, w s/s: (piasek(t+60) − piasek(t)) / 60.
    Sam odpływ = −rate (−1,0). ≥ 0 = dochód piasku ≥ odpływ przez 60 s → alarm „nieskończone życie”.
    None – życie krótsze niż 60 s albo każde okno zawiera pauzę."""
    ts = _tick_s(life_events)
    w = int(round(60.0 / ts))
    samples = [(int(ev.get("t", 0)), int(ev.get("sand", 0))) for ev in life_events if "sand" in ev]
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


SESSION_METRICS = {
    "lives_ok": lives_ok,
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
