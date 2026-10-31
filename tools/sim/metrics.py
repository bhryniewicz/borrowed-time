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


LIFE_METRICS = {
    "life_length_ticks": life_length_ticks,
    "life_length_s": life_length_s,
    "events_total": events_total,
    "actions_rejected": actions_rejected,
}  # type: Dict[str, Callable[[List[dict], dict], Optional[float]]]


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


SESSION_METRICS = {
    "lives_ok": lives_ok,
}  # type: Dict[str, Callable[[List[dict], dict, dict], Optional[float]]]


def known(name: str) -> bool:
    return name in LIFE_METRICS or name in SESSION_METRICS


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
