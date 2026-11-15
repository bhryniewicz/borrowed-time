#!/usr/bin/env python3
"""Generator wezlow drzewka Maszyny: docs/perki/02_drzewko_maszyny.md -> data/upgrade_nodes/*.tres (D39, M10).

Uzycie (z katalogu repo):
  python3 tools/data/gen_upgrade_nodes.py               # zapisuje data/upgrade_nodes/ (usuwa nieaktualne .tres)
  python3 tools/data/gen_upgrade_nodes.py --check       # nic nie zapisuje; kod 1, gdy pliki w repo != tabela
  python3 tools/data/gen_upgrade_nodes.py --out DIR     # zapis do innego katalogu (testy)
  python3 tools/data/gen_upgrade_nodes.py --print-table # drukuje tabele wezlow (format A) z biezacych danych

Zrodla tresci (docs/perki/02, wlasciciel: Projektant perkow) – dwa formaty, pierwszy wygrywa:
  A) Tabela wezlow: tabela markdown, ktorej naglowek ma kolumny `id`, `stat` i `ring` (albo `k`). Jeden wiersz na
     wezel (70) + opcjonalny wiersz `hub`. Kolumny (kolejnosc dowolna; aliasy PL w nawiasach):
       wymagane: id, branch (galaz), lane (tor), ring (k), kind (rodzaj: normal | notable | keystone | hub),
                 stat, value (wartosc – liczba „po ludzku”, np. -2 dla −2%), unit (jedn.: % | pts | s | count | step | nth)
       opcjonalne: code (kod), rank (ranga), cost (cena w walucie galezi – puste = wzor z balance.json, D255),
                 sand (piasek – doplata w s; puste = notable_sand_s / keystone_sand_s / 0), op (add | mult | set –
                 puste = z unit i rodzaju statu), icon (ikona), extra (kolejne mody: `stat value unit; …`),
                 effects (efekty – Z2: lista JSON efektow z data/effects_catalog.json, np.
                 `[{"type": "counter_item_unlock", "item": "press"}]`; wezel moze miec same efekty, stat pusty),
                 status (placeholder | draft | ready), name_en, name_pl, note (uwagi)
     Liczby moga miec znak „−” (U+2212) albo „-”, przecinek dziesietny dozwolony. Komorki w `…` sa odpakowane.
  B) Tabele torow (stan po D3): §2.2 – tabela z kolumnami „Kod”, „Gałąź / tor”, „Wartości k = 0 …”, „Stat”,
     „Jedn.”, „Ikona”, „Nazwa EN” (jeden wiersz na tor; „węzły „0” = <NAZWA EN> +a, +b” podmienia zera na premie
     innego toru) + §2.3 – tabela „NOTABLE … | KEYSTONE …” (komorka „NAZWA – <NAZWA EN> ±n<jedn.>” albo
     „`stat = n`” – op set).

Zawsze z kodu (nie z tabeli): sasiedzi (wzdluz toru k<->k+1, poprzecznie co upgrade_tree.cross_every pierscieni od 0,
hub <-> k=0, keystone <-> konce torow), kierunek rur i warunki (Z1, decyzja autora 14.11.2026 feedback – gdy
upgrade_tree.join_both_sides: rury poprzeczne jednokierunkowe bok -> srodek i koniec toru -> keystone (one_way_to);
wezel toru srodkowego (lane 1) na pierscieniu poprzecznym >= cross_every wymaga poprzednika w torze i wezlow tego
pierscienia z obu torow bocznych (requires_all); pierscienie 0..cross_every-1 srodka bez zmian), pozycje (upgrade_tree.geometry, rysunek 960×700), gear_size, domyslne rangi
i ceny (upgrade_tree.* w data/balance.json; NOTABLE na upgrade_tree.notable_ring toru 1 w galeziach 7-pierscieniowych).
Przeliczenie wartosci: unit % -> mult 1 + v/100 (stat kind mult) albo add v/100 (stat kind add); pts -> add v/100 dla
statow *_pct, inaczej add v; s / count / step -> add v; nth -> set v.

Deterministyczny: te same wejscia = te same bajty (drugie uruchomienie bez diffu). Tylko biblioteka standardowa.
"""
from __future__ import annotations

import argparse
import json
import re
import sys
import tempfile
from pathlib import Path
from typing import Dict, List, Optional, Tuple

ROOT = Path(__file__).resolve().parents[2]
TABLE = ROOT / "docs" / "perki" / "02_drzewko_maszyny.md"
BALANCE = ROOT / "data" / "balance.json"
STATS = ROOT / "data" / "stats.json"
OUT_DIR = ROOT / "data" / "upgrade_nodes"
SCRIPT_RES = "res://scripts/resources/machine_node_def.gd"

BRANCHES = ["drive", "spring", "hook", "floor"]
HORIZONTAL = {"drive": 1, "spring": -1}
VERTICAL = {"hook": -1, "floor": 1}
UNITS = {"%", "pts", "s", "count", "step", "nth"}
ALIASES = {
    "galaz": "branch", "gałąź": "branch", "tor": "lane", "k": "ring", "rodzaj": "kind", "kod": "code",
    "wartosc": "value", "wartość": "value", "jedn.": "unit", "jedn": "unit", "ranga": "rank", "cena": "cost",
    "piasek": "sand", "doplata": "sand", "dopłata": "sand",
    "ikona": "icon", "uwagi": "note", "nazwa en": "name_en", "nazwa pl": "name_pl",
}
## Nazwy statow z dokumentow -> rejestr (data/stats.json). Uzycie aliasu = ostrzezenie na stderr (popraw tabele).
STAT_ALIASES = {"rings_add": "rings_start", "rings_bonus": "rings_start"}
UNIT_WORDS = [("pkt", "pts"), ("stopień", "step"), ("stopien", "step"), ("szt", "count"), ("%", "%"), ("s", "s")]


class GenError(Exception):
    pass


# --- parsowanie markdown -------------------------------------------------------------------------------------------

def md_tables(text: str) -> List[Tuple[int, List[str], List[List[str]]]]:
    """Wszystkie tabele markdown: (nr linii naglowka, naglowek, wiersze)."""
    out = []
    lines = text.splitlines()
    i = 0
    while i < len(lines):
        if lines[i].lstrip().startswith("|") and i + 1 < len(lines) and re.match(r"^\s*\|[\s:\-|]+\|\s*$", lines[i + 1]):
            head = split_row(lines[i])
            rows = []
            j = i + 2
            while j < len(lines) and lines[j].lstrip().startswith("|"):
                rows.append(split_row(lines[j]))
                j += 1
            out.append((i + 1, head, rows))
            i = j
        else:
            i += 1
    return out


def split_row(line: str) -> List[str]:
    s = line.strip()
    if s.startswith("|"):
        s = s[1:]
    if s.endswith("|"):
        s = s[:-1]
    return [c.strip() for c in s.split("|")]


def unquote(cell: str) -> str:
    return cell.replace("**", "").replace("`", "").strip()


def num(text: str) -> float:
    t = text.replace("\u2212", "-").replace(",", ".").replace("+", "").strip()
    if t in ("", "–", "-"):
        raise GenError("pusta liczba")
    return float(t)


NUM_RE = r"[+\-\u2212]?\d+(?:[.,]\d+)?"


def unit_of(text: str) -> str:
    t = text.lower()
    for word, unit in UNIT_WORDS:
        if word in t:
            return unit
    raise GenError("nieznana jednostka '%s'" % text)


def slug(text: str) -> str:
    t = text.lower()
    for a, b in (("ą", "a"), ("ć", "c"), ("ę", "e"), ("ł", "l"), ("ń", "n"), ("ó", "o"), ("ś", "s"), ("ź", "z"),
                 ("ż", "z")):
        t = t.replace(a, b)
    return re.sub(r"[^a-z0-9]+", "_", t).strip("_")


# --- konfiguracja z danych ------------------------------------------------------------------------------------------

def load_json(path: Path) -> dict:
    return json.loads(path.read_text(encoding="utf-8"))


def stat_kinds() -> Dict[str, str]:
    return {s["id"]: s.get("kind", "add") for s in load_json(STATS)["stats"]}


def tree_cfg() -> dict:
    cfg = load_json(BALANCE).get("upgrade_tree", {})
    for key in ("cost_base", "cost_growth", "cost_round", "notable_cost", "keystone_cost", "branch_len", "rank_7",
                "rank_4", "notable_rank", "keystone_rank", "notable_ring", "cross_every", "geometry", "gear_size",
                # D255 (15.11.2026): ceny w walutach galezi + doplata piasku NOTABLE/KEYSTONE.
                "currency_by_branch", "cost_blood_base", "cost_souls_base", "notable_cost_blood",
                "notable_cost_souls", "keystone_cost_blood", "keystone_cost_souls", "notable_sand_s",
                "keystone_sand_s"):
        if key not in cfg:
            raise GenError("brak balance.json → upgrade_tree.%s" % key)
    return cfg


def ring_price(cfg: dict, k: int, base: Optional[float] = None) -> int:
    # base: cost_base (piasek, tryb formula) albo cost_<waluta>_base (D255) – jak UpgradeTreeSystem.ring_price.
    v = (cfg["cost_base"] if base is None else base) * cfg["cost_growth"] ** k
    r = cfg["cost_round"]
    if r <= 0:
        return int(round_half_up(v))
    return int(round_half_up(v / r)) * int(r)


def round_half_up(v: float) -> float:
    # Jak Godot roundi (polowki od zera) – ten sam wynik co UpgradeTreeSystem.ring_price.
    return float(int(v + 0.5)) if v >= 0 else -float(int(-v + 0.5))


def canon_stat(stat: str) -> str:
    if stat in STAT_ALIASES:
        if stat not in _WARNED:
            _WARNED.add(stat)
            print("gen_upgrade_nodes: UWAGA: stat '%s' -> '%s' (nazwa z rejestru; popraw tabele)" % (
                stat, STAT_ALIASES[stat]), file=sys.stderr)
        return STAT_ALIASES[stat]
    return stat


_WARNED: set = set()


def convert(stat: str, shown: float, unit: str, kinds: Dict[str, str], op: str = "") -> Tuple[str, float]:
    if stat not in kinds:
        raise GenError("stat '%s' spoza data/stats.json" % stat)
    if unit not in UNITS:
        raise GenError("jednostka '%s' spoza %s" % (unit, sorted(UNITS)))
    kind = kinds[stat]
    if op == "":
        if unit == "nth":
            op = "set"
        elif unit == "%" and kind == "mult":
            op = "mult"
        else:
            op = "add"
    if op == "mult":
        return op, 1.0 + shown / 100.0
    if op == "set":
        return op, shown
    if unit == "%" or (unit == "pts" and stat.endswith("_pct")):
        return op, shown / 100.0
    return op, shown


# --- format A: tabela wezlow ----------------------------------------------------------------------------------------

def norm_head(h: str) -> str:
    k = unquote(h).lower()
    return ALIASES.get(k, k)


def find_node_table(tables) -> Optional[Tuple[List[str], List[List[str]]]]:
    for _, head, rows in tables:
        cols = [norm_head(h) for h in head]
        if "id" in cols and "stat" in cols and "ring" in cols:
            return cols, rows
    return None


def nodes_from_node_table(cols: List[str], rows: List[List[str]], cfg: dict, kinds: Dict[str, str]) -> List[dict]:
    out = []
    for r in rows:
        cell = {c: unquote(r[i]) if i < len(r) else "" for i, c in enumerate(cols)}
        nid = cell.get("id", "")
        if nid == "":
            continue
        if nid == "hub" or cell.get("kind") == "hub":
            continue
        try:
            branch = cell["branch"].lower()
            kind = (cell.get("kind") or "normal").lower()
            lane = -1 if kind == "keystone" else int(cell["lane"])
            ring = int(cell["ring"]) if cell.get("ring", "") != "" else cfg["branch_len"][branch]
            stat = canon_stat(cell.get("stat", ""))
            unit = cell.get("unit", "")
            shown = num(cell["value"]) if stat else 0.0
            op, value = convert(stat, shown, unit, kinds, cell.get("op", "")) if stat else ("add", 0.0)
            extra = parse_extra(cell.get("extra", ""), kinds)
            effects = parse_effects(cell.get("effects", ""))
        except (KeyError, ValueError, GenError) as e:
            raise GenError("wiersz '%s': %s" % (nid, e)) from e
        node = base_node(nid, branch, lane, ring, kind, cfg)
        node.update({"code": cell.get("code", "") or kind, "stat": stat, "op": op, "value": value, "shown": shown,
                     "unit": unit, "extra": extra, "effects": effects,
                     "status": cell.get("status", "") or ("draft" if stat or effects else "placeholder"),
                     "name_en": cell.get("name_en", ""), "name_pl": cell.get("name_pl", ""), "src": "tabela węzłów"})
        if cell.get("rank", ""):
            node["rank"] = int(cell["rank"])
        if cell.get("cost", ""):
            node["cost"] = int(num(cell["cost"]))
        if cell.get("sand", ""):
            node["sand"] = int(num(cell["sand"]))
        if cell.get("icon", ""):
            node["icon"] = "icon_cog_%s" % slug(cell["icon"])
        if cell.get("note", ""):
            node["note_extra"] = cell["note"]
        out.append(node)
    return out


def parse_effects(text: str) -> List[dict]:
    """Z2: komorka `effects` – lista JSON slownikow z polem type (pusta = brak)."""
    t = text.strip()
    if t in ("", "–", "-"):
        return []
    try:
        val = json.loads(t)
    except json.JSONDecodeError as e:
        raise GenError("effects – niepoprawny JSON: %s" % e) from e
    if isinstance(val, dict):
        val = [val]
    if not isinstance(val, list) or not all(isinstance(x, dict) and x.get("type") for x in val):
        raise GenError("effects – oczekiwana lista slownikow z polem type")
    return val


def parse_extra(text: str, kinds: Dict[str, str]) -> List[dict]:
    out = []
    for part in [p.strip() for p in text.split(";") if p.strip()]:
        bits = part.split()
        if len(bits) != 3:
            raise GenError("extra '%s' – format `stat wartosc jedn.`" % part)
        shown = num(bits[1])
        st = canon_stat(bits[0])
        op, value = convert(st, shown, bits[2], kinds)
        out.append({"stat": st, "op": op, "value": value, "shown": shown, "unit": bits[2]})
    return out


# --- format B: tabele torow (§2.2) + NOTABLE/KEYSTONE (§2.3) ---------------------------------------------------------

def col(head: List[str], *needles: str) -> int:
    for i, h in enumerate(head):
        hl = h.lower()
        if all(n.lower() in hl for n in needles):
            return i
    raise GenError("brak kolumny %s w %s" % (needles, head))


def nodes_from_lane_tables(tables, cfg: dict, kinds: Dict[str, str]) -> List[dict]:
    lane_t = None
    special_t = None
    for _, head, rows in tables:
        joined = " ".join(head).lower()
        if "kod" in joined and "gałąź" in joined and "wartości" in joined:
            lane_t = (head, rows)
        elif "notable" in joined and "keystone" in joined:
            special_t = (head, rows)
    if lane_t is None or special_t is None:
        raise GenError("nie znaleziono tabeli wezlow (format A) ani tabel torow §2.2/§2.3 (format B) w %s" % TABLE)
    head, rows = lane_t
    i_code, i_name, i_unit, i_icon = col(head, "kod"), col(head, "nazwa en"), col(head, "jedn"), col(head, "ikona")
    i_where, i_vals, i_stat = col(head, "gałąź"), col(head, "wartości"), col(head, "stat")
    stats_by_name: Dict[str, dict] = {}
    lanes = []
    for r in rows:
        code = unquote(r[i_code])
        name = unquote(r[i_name])
        stat_m = re.search(r"`([a-z0-9_]+)`", r[i_stat])
        if not stat_m:
            raise GenError("tor '%s': brak statu w kolumnie Stat" % code)
        info = {"code": code, "name": name, "stat": canon_stat(stat_m.group(1)), "unit": unit_of(r[i_unit]),
                "icon": unquote(r[i_icon])}
        stats_by_name[name.upper()] = info
        where = unquote(r[i_where]).split("/")
        if len(where) != 2:
            raise GenError("tor '%s': „Gałąź / tor” = '%s'" % (code, r[i_where]))
        branch = where[0].strip().lower()
        lane_s = where[1].strip().lower()
        if lane_s == "keystone":
            continue
        lanes.append((branch, int(lane_s), info, r[i_vals]))
    out = []
    for branch, lane, info, vals_cell in lanes:
        vals_main = vals_cell.split("(")[0]
        values = [num(v) for v in re.findall(NUM_RE, vals_main)]
        length = cfg["branch_len"][branch]
        if len(values) != length:
            raise GenError("tor %s/%d (%s): %d wartosci, galaz ma %d" % (branch, lane, info["code"], len(values), length))
        subst = []
        sub_m = re.search(r"=\s*([A-ZĄĆĘŁŃÓŚŹŻ %]+?)\s+(" + NUM_RE + r"(?:\s*,\s*" + NUM_RE + r")*)", vals_cell)
        if sub_m:
            other = stats_by_name.get(sub_m.group(1).strip().upper())
            if other is None:
                raise GenError("tor %s: podmiana zer na nieznany tor '%s'" % (info["code"], sub_m.group(1)))
            subst = [(other, num(v)) for v in re.findall(NUM_RE, sub_m.group(2))]
        for k, shown in enumerate(values):
            if branch in HORIZONTAL and lane == 1 and k == cfg["notable_ring"]:
                continue  # NOTABLE z §2.3
            src_info = info
            note = "tor %s, k=%d" % (info["code"], k)
            if shown == 0 and subst:
                src_info, shown = subst.pop(0)
                note += " – węzeł „0” = %s (ROBOCZE)" % src_info["name"]
            op, value = convert(src_info["stat"], shown, src_info["unit"], kinds)
            nid = "%s_%s_%d" % (branch, info["code"], k)
            node = base_node(nid, branch, lane, k, "normal", cfg)
            node.update({"code": src_info["code"], "stat": src_info["stat"], "op": op, "value": value, "shown": shown,
                         "unit": src_info["unit"], "extra": [], "status": "draft", "icon": "icon_cog_%s" % slug(src_info["icon"]),
                         "src": "§2.2 (%s)" % note})
            out.append(node)
    head2, rows2 = special_t
    i_br, i_not, i_key = 0, col(head2, "notable"), col(head2, "keystone")
    for r in rows2:
        branch = unquote(r[i_br]).lower()
        if branch not in BRANCHES:
            continue
        for kind, cell in (("notable", r[i_not]), ("keystone", r[i_key])):
            text = unquote(cell)
            if text in ("", "–", "-"):
                continue
            out.append(special_node(branch, kind, text, stats_by_name, cfg, kinds))
    return out


def special_node(branch: str, kind: str, text: str, stats_by_name: Dict[str, dict], cfg: dict,
                 kinds: Dict[str, str]) -> dict:
    parts = re.split(r"\s+[–-]\s+", text, maxsplit=1)
    if len(parts) != 2:
        raise GenError("%s %s: komorka '%s' bez „NAZWA – premia”" % (branch, kind, text))
    name, rest = parts[0].strip(), parts[1].strip()
    set_m = re.search(r"([a-z0-9_]+)\s*=\s*(" + NUM_RE + ")", rest)
    info = None
    if set_m:
        stat, shown, unit = canon_stat(set_m.group(1)), num(set_m.group(2)), "nth"
        code = slug(name)
    else:
        for sname in sorted(stats_by_name, key=len, reverse=True):
            m = re.match(re.escape(sname) + r"\s+(" + NUM_RE + r")\s*(\S*)", rest.upper())
            if m:
                info = stats_by_name[sname]
                break
        if info is None:
            raise GenError("%s %s: nie rozpoznano premii w '%s'" % (branch, kind, rest))
        shown = num(m.group(1))
        unit = unit_of(m.group(2)) if m.group(2) else info["unit"]
        stat, code = info["stat"], info["code"]
    length = cfg["branch_len"][branch]
    if kind == "notable":
        nid, lane, ring = "%s_notable" % branch, 1, cfg["notable_ring"]
    else:
        nid, lane, ring = "%s_keystone" % branch, -1, length
    op, value = convert(stat, shown, unit, kinds)
    node = base_node(nid, branch, lane, ring, kind, cfg)
    node.update({"code": code, "stat": stat, "op": op, "value": value, "shown": shown, "unit": unit, "extra": [],
                 "status": "draft", "icon": "icon_cog_%s" % slug(name), "name_en": name, "src": "§2.3 (%s)" % kind.upper()})
    return node


# --- geometria, sasiedzi, zapis --------------------------------------------------------------------------------------

def base_node(nid: str, branch: str, lane: int, ring: int, kind: str, cfg: dict) -> dict:
    if branch not in BRANCHES:
        raise GenError("wezel %s: galaz '%s' spoza %s" % (nid, branch, BRANCHES))
    length = cfg["branch_len"][branch]
    ranks = cfg["rank_7"] if length == len(cfg["rank_7"]) else cfg["rank_4"]
    # D255: cena w walucie galezi (currency_by_branch), piasek tylko doplata NOTABLE/KEYSTONE.
    cur = cfg["currency_by_branch"].get(branch, "")
    if cur not in ("blood", "souls"):
        raise GenError("galaz %s bez waluty w upgrade_tree.currency_by_branch" % branch)
    if kind == "keystone":
        rank, cost, sand = cfg["keystone_rank"], cfg["keystone_cost_%s" % cur], cfg["keystone_sand_s"]
    elif kind == "notable":
        rank, cost, sand = cfg["notable_rank"], cfg["notable_cost_%s" % cur], cfg["notable_sand_s"]
    else:
        rank, sand = ranks[min(ring, len(ranks) - 1)], 0
        cost = ring_price(cfg, ring, cfg["cost_%s_base" % cur])
    return {"id": nid, "branch": branch, "lane": lane, "ring": ring, "kind": kind, "rank": int(rank), "cost": int(cost),
            "currency": cur, "sand": int(sand), "name_en": "", "name_pl": "", "icon": "icon_cog_%s_%s" % (branch, kind)}


def position(node: dict, cfg: dict) -> Tuple[int, int]:
    g = cfg["geometry"]
    hx, hy = g["hub"]
    if node["kind"] == "hub":
        return int(hx), int(hy)
    lane = 1 if node["lane"] < 0 else node["lane"]
    k = node["ring"]
    b = node["branch"]
    if b in HORIZONTAL:
        return int(hx + HORIZONTAL[b] * (g["h_offset"] + g["h_step"] * k)), int(hy + (lane - 1) * g["h_lane"])
    return int(hx + (lane - 1) * g["v_lane"]), int(hy + VERTICAL[b] * (g["v_offset"] + g["v_step"] * k))


def link(nodes: List[dict], cfg: dict) -> None:
    by_pos = {}
    for n in nodes:
        n["neighbors"] = set()
        n["one_way_to"] = set()
        n["requires_all"] = []
        if n["kind"] != "keystone":
            by_pos[(n["branch"], n["lane"], n["ring"])] = n
    hub = next(n for n in nodes if n["kind"] == "hub")
    every = int(cfg["cross_every"])
    both = bool(cfg.get("join_both_sides", False))
    mid = int(cfg.get("join_lane", 1))

    def connect(a: dict, b: dict) -> None:
        a["neighbors"].add(b["id"])
        b["neighbors"].add(a["id"])

    for (branch, lane, ring), n in by_pos.items():
        if branch == "":
            continue
        if ring == 0:
            connect(n, hub)
        nxt = by_pos.get((branch, lane, ring + 1))
        if nxt:
            connect(n, nxt)
        side = by_pos.get((branch, lane + 1, ring))
        if side and every > 0 and ring % every == 0:
            connect(n, side)
            if both:
                # Z1: rura poprzeczna jednokierunkowa bok -> srodek (ze srodka nie wchodzi sie w tor boczny).
                if lane == mid:
                    side["one_way_to"].add(n["id"])
                elif lane + 1 == mid:
                    n["one_way_to"].add(side["id"])
    if both and every > 0:
        for (branch, lane, ring), n in by_pos.items():
            if branch == "" or lane != mid or ring < every or ring % every != 0:
                continue
            req = []
            for key in ((branch, mid, ring - 1), (branch, mid - 1, ring), (branch, mid + 1, ring)):
                other = by_pos.get(key)
                if other is None:
                    raise GenError("%s: brak wezla %s do requires_all" % (n["id"], key))
                req.append(other["id"])
            n["requires_all"] = req
    for n in nodes:
        if n["kind"] == "keystone":
            end = cfg["branch_len"][n["branch"]] - 1
            for lane in range(3):
                tail = by_pos.get((n["branch"], lane, end))
                if tail is None:
                    raise GenError("%s: brak konca toru %d (k=%d)" % (n["id"], lane, end))
                connect(n, tail)
                if both:
                    # Z1: z keystone nie wraca sie w tory (koniec toru -> keystone).
                    tail["one_way_to"].add(n["id"])


def build_nodes(text: str) -> List[dict]:
    cfg = tree_cfg()
    kinds = stat_kinds()
    tables = md_tables(text)
    found = find_node_table(tables)
    if found:
        nodes = nodes_from_node_table(found[0], found[1], cfg, kinds)
    else:
        nodes = nodes_from_lane_tables(tables, cfg, kinds)
    ids = [n["id"] for n in nodes]
    dup = sorted({i for i in ids if ids.count(i) > 1})
    if dup:
        raise GenError("zdublowane id: %s" % dup)
    hub = {"id": "hub", "branch": "", "lane": -1, "ring": -1, "kind": "hub", "rank": 0, "cost": 0, "currency": "",
           "sand": 0, "code": "",
           "stat": "", "op": "add", "value": 0.0, "shown": 0.0, "unit": "", "extra": [], "effects": [], "status": "ready",
           "icon": "icon_cog_hub", "name_en": "THE DRIVE", "name_pl": "", "src": "hub"}
    nodes.append(hub)
    for n in nodes:
        n["pos"] = position(n, cfg)
        n["gear_size"] = int(cfg["gear_size"][n["kind"]])
    link(nodes, cfg)
    return sorted(nodes, key=lambda n: n["id"])


def fnum(v: float) -> str:
    r = round(float(v), 6)
    s = repr(r)
    return "0.0" if s == "-0.0" else s


def gstr(s: str) -> str:
    return '"%s"' % s.replace("\\", "\\\\").replace('"', '\\"')


def gval(v) -> str:
    """Wartosc Variant w skladni .tres (Z2: efekty z zagniezdzeniem)."""
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, int):
        return str(v)
    if isinstance(v, float):
        return fnum(v)
    if isinstance(v, dict):
        return "{\n" + ",\n".join("%s: %s" % (gstr(str(k)), gval(v[k])) for k in sorted(v)) + "\n}"
    if isinstance(v, list):
        return "[" + ", ".join(gval(x) for x in v) + "]"
    return gstr(str(v))


def gdict(d: dict) -> str:
    items = []
    for k in sorted(d):
        v = d[k]
        items.append("%s: %s" % (gstr(k), fnum(v) if isinstance(v, float) else gstr(str(v))))
    return "{\n" + ",\n".join(items) + "\n}"


def tres(n: dict) -> str:
    note = "GENEROWANE: tools/data/gen_upgrade_nodes.py z docs/perki/02 (%s) – nie edytuj ręcznie · D3, liczby ROBOCZE" % n["src"]
    if n.get("name_en"):
        note += " · EN: %s" % n["name_en"]
    if n.get("name_pl"):
        note += " · PL: %s" % n["name_pl"]
    if n.get("note_extra"):
        note += " · %s" % n["note_extra"]
    extra = "Array[Dictionary]([%s])" % ", ".join(gdict(e) for e in n["extra"])
    neigh = "Array[StringName]([%s])" % ", ".join('&"%s"' % x for x in sorted(n["neighbors"]))
    one_way = "Array[StringName]([%s])" % ", ".join('&"%s"' % x for x in sorted(n.get("one_way_to", ())))
    req = "Array[StringName]([%s])" % ", ".join('&"%s"' % x for x in n.get("requires_all", []))
    effects = "Array[Dictionary]([%s])" % ", ".join(gval(e) for e in n.get("effects", []))
    lines = [
        '[gd_resource type="Resource" script_class="MachineNodeDef" load_steps=2 format=3]',
        "",
        '[ext_resource type="Script" path="%s" id="1"]' % SCRIPT_RES,
        "",
        "[resource]",
        'script = ExtResource("1")',
        'id = &"%s"' % n["id"],
        'branch = &"%s"' % n["branch"],
        "lane = %d" % n["lane"],
        "ring = %d" % n["ring"],
        'kind = &"%s"' % n["kind"],
        "rank = %d" % n["rank"],
        'code = &"%s"' % n["code"],
        "cost_blood = %d" % (n["cost"] if n.get("currency") == "blood" else 0),
        "cost_souls = %d" % (n["cost"] if n.get("currency") == "souls" else 0),
        "cost_sand_s = %d" % n.get("sand", 0),
        'stat = &"%s"' % n["stat"],
        'op = &"%s"' % n["op"],
        "value = %s" % fnum(n["value"]),
        "shown = %s" % fnum(n["shown"]),
        "unit = %s" % gstr(n["unit"]),
        "extra = %s" % extra,
        "neighbors = %s" % neigh,
        "one_way_to = %s" % one_way,
        "requires_all = %s" % req,
        "effects = %s" % effects,
        "name_key = %s" % gstr("NODE_%s_NAME" % n["id"].upper()),
        'icon_id = &"%s"' % n["icon"],
        "pos = Vector2(%d, %d)" % n["pos"],
        "gear_size = %d" % n["gear_size"],
        'status = &"%s"' % n["status"],
        "note = %s" % gstr(note),
        "",
    ]
    return "\n".join(lines)


def write_all(nodes: List[dict], out_dir: Path) -> List[str]:
    out_dir.mkdir(parents=True, exist_ok=True)
    wanted = {"%s.tres" % n["id"]: tres(n) for n in nodes}
    changed = []
    for old in sorted(out_dir.glob("*.tres")):
        if old.name not in wanted:
            old.unlink()
            changed.append("usunięty %s" % old.name)
    for name in sorted(wanted):
        p = out_dir / name
        if not p.exists() or p.read_text(encoding="utf-8") != wanted[name]:
            with open(p, "w", encoding="utf-8", newline="\n") as f:
                f.write(wanted[name])
            changed.append(name)
    return changed


def diff_dir(nodes: List[dict], out_dir: Path) -> List[str]:
    wanted = {"%s.tres" % n["id"]: tres(n) for n in nodes}
    have = {p.name for p in out_dir.glob("*.tres")} if out_dir.exists() else set()
    bad = sorted(n for n in have - set(wanted))
    bad += sorted(n for n in wanted if n not in have or (out_dir / n).read_text(encoding="utf-8") != wanted[n])
    return bad


def print_table(nodes: List[dict]) -> None:
    cols = ["id", "branch", "lane", "ring", "kind", "rank", "code", "stat", "value", "unit", "cost", "icon", "extra",
            "effects", "status", "name_en", "name_pl", "note"]
    print("| " + " | ".join(cols) + " |")
    print("| " + " | ".join("---" for _ in cols) + " |")
    for n in nodes:
        if n["kind"] == "hub":
            continue
        shown = fnum(n["shown"]).replace(".0", "") if float(n["shown"]).is_integer() else fnum(n["shown"])
        extra = "; ".join("%s %s %s" % (e["stat"], fnum(e["shown"]), e["unit"]) for e in n["extra"])
        row = [n["id"], n["branch"], str(n["lane"]), str(n["ring"]), n["kind"], str(n["rank"]), n["code"],
               "`%s`" % n["stat"], shown, n["unit"], str(n["cost"]), n["icon"].replace("icon_cog_", ""), extra,
               json.dumps(n.get("effects", []), ensure_ascii=False) if n.get("effects") else "",
               n["status"], n.get("name_en", ""), n.get("name_pl", ""), ""]
        print("| " + " | ".join(row) + " |")


def main(argv: Optional[List[str]] = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--table", default=str(TABLE))
    ap.add_argument("--out", default=str(OUT_DIR))
    ap.add_argument("--check", action="store_true", help="porownaj z plikami w --out (kod 1 przy roznicy)")
    ap.add_argument("--print-table", action="store_true", help="wydrukuj tabele wezlow (format A)")
    args = ap.parse_args(argv)
    try:
        nodes = build_nodes(Path(args.table).read_text(encoding="utf-8"))
    except GenError as e:
        print("gen_upgrade_nodes: BŁĄD: %s" % e, file=sys.stderr)
        return 2
    if args.print_table:
        print_table(nodes)
        return 0
    if args.check:
        bad = diff_dir(nodes, Path(args.out))
        if bad:
            print("gen_upgrade_nodes: %d plików różni się od tabeli: %s" % (len(bad), ", ".join(bad[:10])))
            return 1
        print("gen_upgrade_nodes: OK – %d węzłów zgodnych z tabelą" % len(nodes))
        return 0
    changed = write_all(nodes, Path(args.out))
    print("gen_upgrade_nodes: %d węzłów (%d zmienionych) -> %s" % (len(nodes), len(changed), args.out))
    return 0


if __name__ == "__main__":
    sys.exit(main())
