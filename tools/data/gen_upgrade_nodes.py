#!/usr/bin/env python3
"""Generator wezlow drzewka Maszyny: tabela wezlow (markdown) -> data/upgrade_nodes/*.tres (D39, M10, D269).

Uzycie (z katalogu repo):
  python3 tools/data/gen_upgrade_nodes.py               # zapisuje data/upgrade_nodes/ (usuwa nieaktualne .tres)
  python3 tools/data/gen_upgrade_nodes.py --check       # nic nie zapisuje; kod 1, gdy pliki w repo != tabela
  python3 tools/data/gen_upgrade_nodes.py --out DIR     # zapis do innego katalogu (testy)
  python3 tools/data/gen_upgrade_nodes.py --table F.md  # inne zrodlo tabeli
  python3 tools/data/gen_upgrade_nodes.py --print-table # drukuje tabele wezlow z biezacego zrodla

Zrodlo tabeli (D269, decyzja autora 21.11.2026): pierwsza tabela markdown z kolumnami `id`, `style` i `cur` w
docs/perki/02_drzewko_maszyny.md (wlasciciel: Projektant perkow). Dopoki jej tam nie ma, generator czyta szkielet
tests/fixtures/upgrade_nodes_skeleton.md (przepisany z docs/perki/propozycja_2026-11-21_drzewko_w_runie.md §3) i pisze
UWAGA na stderr.

Struktura (D269): 4 galezie × 5 pierscieni (k = 0…4) × 3 tory + 1 KEYSTONE na galaz = 64 wezly + hub. Tory
(upgrade_tree.lanes): drive bs/tm/hp, hook wv/sz/dr, spring bl/so/pr, floor ch/hk/sc. Generator wymaga KOMPLETU.

Kolumny tabeli (kolejnosc dowolna; aliasy PL w nawiasach):
  wymagane: id, style (typ), cur (waluta)
  id      `<galaz>_<tor>_<k>` (np. `drive_tm_2`) albo `<galaz>_keystone`; galaz, tor (lane), pierscien i kind wynikaja
          z id – kolumn branch/lane/ring/kind nie trzeba (gdy sa, musza sie zgadzac)
  style   flat (plaski) | cond (warunkowy) | flaw (z wada) | notable | keystone; keystone tylko dla `<galaz>_keystone`,
          notable = kind notable (cena upgrade_tree.notable_cost_<cur> + notable_sand_s)
  cur     blood (krew) | souls (dusze) – waluta ceny; cena NIE jest w tabeli: upgrade_tree.ring_cost_<cur>[k],
          NOTABLE notable_cost_<cur> + notable_sand_s, KEYSTONE keystone_cost_<cur> + keystone_sand_s (balance.json)
  opcjonalne:
  stat    stat z data/stats.json (glowny mod); pusty, gdy wezel ma same efekty
  value   (wartosc) liczba „po ludzku” (-5 dla −5%); znak „−” albo „-”, przecinek dziesietny dozwolony
  unit    (jedn.) % | pts | s | count | step | nth
  op      add | mult | layer | set – puste = z unit i rodzaju statu (% + stat mult -> mult; nth -> set; reszta add)
  extra   kolejne mody: `stat wartosc jedn. [op]; …` (np. `build_sand_mult 25 % layer`)
  effects lista JSON efektow z data/effects_catalog.json, np. `[{"type": "hire_helper", "class": "executioner"}]`
  planned (zamowienie) puste = wezel kupowalny; inaczej numer zamowienia (np. `N6`) – wezel [N]: widoczny, niekupowalny,
          nie blokuje toru; moze uzywac statow spoza rejestru i efektow `planned` (D269 etap 1)
  icon (ikona), status (placeholder | draft | ready), name_en, name_pl, note (uwagi)
  Komorki w `…` i **…** sa odpakowane.

Zawsze z kodu (nie z tabeli): sasiedzi (wzdluz toru k<->k+1, poprzecznie co upgrade_tree.cross_every pierscieni od 0,
hub <-> k=0, keystone <-> konce torow), kierunek rur i warunki (Z1/D241 – gdy upgrade_tree.join_both_sides: rury
poprzeczne jednokierunkowe bok -> srodek i koniec toru -> keystone (one_way_to); wezel toru srodkowego (lane 1) na
pierscieniu poprzecznym >= cross_every (2, 4) wymaga poprzednika w torze i wezlow tego pierscienia z obu torow
bocznych (requires_all)), pozycje (upgrade_tree.geometry, rysunek 960×700), gear_size, rangi (rank_by_ring) i ceny.
Przeliczenie wartosci: unit % -> mult/layer 1 + v/100 (stat kind mult) albo add v/100 (stat kind add); pts -> add v/100
dla statow *_pct, inaczej add v; s / count / step -> add v; nth -> set v. Stat spoza rejestru (tylko planned): rodzaj
zgadywany z nazwy (*_mult -> mult, reszta add).

Deterministyczny: te same wejscia = te same bajty (drugie uruchomienie bez diffu). Tylko biblioteka standardowa.
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path
from typing import Dict, List, Optional, Tuple

ROOT = Path(__file__).resolve().parents[2]
TABLE = ROOT / "docs" / "perki" / "02_drzewko_maszyny.md"
SKELETON = ROOT / "tests" / "fixtures" / "upgrade_nodes_skeleton.md"
BALANCE = ROOT / "data" / "balance.json"
STATS = ROOT / "data" / "stats.json"
OUT_DIR = ROOT / "data" / "upgrade_nodes"
SCRIPT_RES = "res://scripts/resources/machine_node_def.gd"

BRANCHES = ["drive", "spring", "hook", "floor"]
HORIZONTAL = {"drive": 1, "spring": -1}
VERTICAL = {"hook": -1, "floor": 1}
UNITS = {"%", "pts", "s", "count", "step", "nth"}
OPS = {"add", "mult", "layer", "set"}
CURRENCIES = {"blood", "souls"}
STYLE_WORDS = {
    "flat": "flat", "płaski": "flat", "plaski": "flat",
    "cond": "cond", "warunkowy": "cond",
    "flaw": "flaw", "z wadą": "flaw", "z wada": "flaw",
    "notable": "notable", "keystone": "keystone",
}
CUR_WORDS = {"blood": "blood", "krew": "blood", "kr": "blood", "souls": "souls", "dusze": "souls", "du": "souls"}
ALIASES = {
    "galaz": "branch", "gałąź": "branch", "tor": "lane", "k": "ring", "rodzaj": "kind", "typ": "style",
    "waluta": "cur", "currency": "cur", "wartosc": "value", "wartość": "value", "jedn.": "unit", "jedn": "unit",
    "efekty": "effects", "zamowienie": "planned", "zamówienie": "planned", "ikona": "icon", "uwagi": "note",
    "nazwa en": "name_en", "nazwa pl": "name_pl",
}
## Nazwy statow z dokumentow -> rejestr (data/stats.json). Uzycie aliasu = ostrzezenie na stderr (popraw tabele).
STAT_ALIASES = {"rings_add": "rings_start", "rings_bonus": "rings_start"}
EMPTY = ("", "–", "-", "—")
NOT_PLANNED = EMPTY + ("no", "nie", "false")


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
    if t in EMPTY:
        raise GenError("pusta liczba")
    return float(t)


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
    for key in ("branch_len", "lanes", "rank_by_ring", "notable_rank", "keystone_rank", "cross_every", "geometry",
                "gear_size", "ring_cost_blood", "ring_cost_souls", "notable_cost_blood", "notable_cost_souls",
                "keystone_cost_blood", "keystone_cost_souls", "notable_sand_s", "keystone_sand_s"):
        if key not in cfg:
            raise GenError("brak balance.json → upgrade_tree.%s" % key)
    return cfg


def canon_stat(stat: str) -> str:
    if stat in STAT_ALIASES:
        if stat not in _WARNED:
            _WARNED.add(stat)
            print("gen_upgrade_nodes: UWAGA: stat '%s' -> '%s' (nazwa z rejestru; popraw tabele)" % (
                stat, STAT_ALIASES[stat]), file=sys.stderr)
        return STAT_ALIASES[stat]
    return stat


_WARNED: set = set()


def convert(stat: str, shown: float, unit: str, kinds: Dict[str, str], op: str = "", planned: bool = False
            ) -> Tuple[str, float]:
    if stat in kinds:
        kind = kinds[stat]
    elif planned:
        kind = "mult" if stat.endswith("_mult") else "add"  # stat zamowiony (D269 etap 1) – jeszcze bez rejestru
    else:
        raise GenError("stat '%s' spoza data/stats.json (wezel kupowalny – albo dopisz planned)" % stat)
    if unit not in UNITS:
        raise GenError("jednostka '%s' spoza %s" % (unit, sorted(UNITS)))
    if op == "":
        if unit == "nth":
            op = "set"
        elif unit == "%" and kind == "mult":
            op = "mult"
        else:
            op = "add"
    if op not in OPS:
        raise GenError("op '%s' spoza %s" % (op, sorted(OPS)))
    if op in ("mult", "layer"):
        return op, 1.0 + shown / 100.0
    if op == "set":
        return op, shown
    if unit == "%" or (unit == "pts" and stat.endswith("_pct")):
        return op, shown / 100.0
    return op, shown


# --- tabela wezlow --------------------------------------------------------------------------------------------------

def norm_head(h: str) -> str:
    k = unquote(h).lower()
    return ALIASES.get(k, k)


def find_node_table(tables) -> Optional[Tuple[List[str], List[List[str]]]]:
    for _, head, rows in tables:
        cols = [norm_head(h) for h in head]
        if "id" in cols and "style" in cols and "cur" in cols:
            return cols, rows
    return None


def parse_id(nid: str, cfg: dict) -> Tuple[str, int, int, str, str]:
    """id -> (galaz, tor, pierscien, kind, kod toru)."""
    m = re.match(r"^([a-z]+)_keystone$", nid)
    if m:
        branch = m.group(1)
        if branch not in BRANCHES:
            raise GenError("galaz '%s' spoza %s" % (branch, BRANCHES))
        return branch, -1, int(cfg["branch_len"][branch]), "keystone", "keystone"
    m = re.match(r"^([a-z]+)_([a-z]+)_([0-9]+)$", nid)
    if not m:
        raise GenError("id '%s' – oczekiwane <galaz>_<tor>_<k> albo <galaz>_keystone" % nid)
    branch, code, ring = m.group(1), m.group(2), int(m.group(3))
    if branch not in BRANCHES:
        raise GenError("galaz '%s' spoza %s" % (branch, BRANCHES))
    lanes = cfg["lanes"].get(branch, [])
    if code not in lanes:
        raise GenError("tor '%s' spoza upgrade_tree.lanes.%s %s" % (code, branch, lanes))
    if ring < 0 or ring >= int(cfg["branch_len"][branch]):
        raise GenError("pierscien %d poza 0–%d" % (ring, int(cfg["branch_len"][branch]) - 1))
    return branch, lanes.index(code), ring, "normal", code


def nodes_from_node_table(cols: List[str], rows: List[List[str]], cfg: dict, kinds: Dict[str, str]) -> List[dict]:
    out = []
    for r in rows:
        cell = {c: unquote(r[i]) if i < len(r) else "" for i, c in enumerate(cols)}
        nid = cell.get("id", "")
        if nid == "" or nid == "hub":
            continue
        try:
            branch, lane, ring, kind, code = parse_id(nid, cfg)
            style = STYLE_WORDS.get(cell.get("style", "").lower(), "")
            if style == "":
                raise GenError("style '%s' spoza flat | cond | flaw | notable | keystone" % cell.get("style", ""))
            if (kind == "keystone") != (style == "keystone"):
                raise GenError("style keystone tylko dla <galaz>_keystone")
            if style == "notable":
                kind = "notable"
            cur = CUR_WORDS.get(cell.get("cur", "").lower(), "")
            if cur not in CURRENCIES:
                raise GenError("cur '%s' spoza blood | souls" % cell.get("cur", ""))
            for key, want in (("branch", branch), ("lane", str(lane)), ("ring", str(ring)), ("kind", kind)):
                have = cell.get(key, "")
                if have not in EMPTY and have.lower() != want:
                    raise GenError("kolumna %s = '%s', a z id wynika '%s'" % (key, have, want))
            planned_txt = cell.get("planned", "")
            planned = planned_txt.lower() not in NOT_PLANNED
            stat = canon_stat(cell.get("stat", ""))
            unit = cell.get("unit", "")
            shown = num(cell["value"]) if stat else 0.0
            op, value = convert(stat, shown, unit, kinds, cell.get("op", ""), planned) if stat else ("add", 0.0)
            extra = parse_extra(cell.get("extra", ""), kinds, planned)
            effects = parse_effects(cell.get("effects", ""))
        except (KeyError, ValueError, GenError) as e:
            raise GenError("wiersz '%s': %s" % (nid, e)) from e
        node = base_node(nid, branch, lane, ring, kind, cur, cfg)
        node.update({"code": code, "style": style, "planned": planned, "stat": stat, "op": op, "value": value,
                     "shown": shown, "unit": unit, "extra": extra, "effects": effects,
                     "status": cell.get("status", "") or ("draft" if stat or effects else "placeholder"),
                     "name_en": cell.get("name_en", ""), "name_pl": cell.get("name_pl", ""), "src": "tabela węzłów"})
        if planned:
            node["order"] = planned_txt
        if cell.get("icon", "") not in EMPTY:
            node["icon"] = "icon_cog_%s" % slug(cell["icon"])
        if cell.get("note", "") not in EMPTY:
            node["note_extra"] = cell["note"]
        out.append(node)
    return out


def parse_effects(text: str) -> List[dict]:
    """Komorka `effects` – lista JSON slownikow z polem type (pusta = brak)."""
    t = text.strip()
    if t in EMPTY:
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


def parse_extra(text: str, kinds: Dict[str, str], planned: bool = False) -> List[dict]:
    out = []
    if text.strip() in EMPTY:
        return out
    for part in [p.strip() for p in text.split(";") if p.strip()]:
        bits = part.split()
        if len(bits) not in (3, 4):
            raise GenError("extra '%s' – format `stat wartosc jedn. [op]`" % part)
        shown = num(bits[1])
        st = canon_stat(bits[0])
        op, value = convert(st, shown, bits[2], kinds, bits[3] if len(bits) == 4 else "", planned)
        out.append({"stat": st, "op": op, "value": value, "shown": shown, "unit": bits[2]})
    return out


# --- geometria, sasiedzi, zapis --------------------------------------------------------------------------------------

def base_node(nid: str, branch: str, lane: int, ring: int, kind: str, cur: str, cfg: dict) -> dict:
    if kind == "keystone":
        rank, cost, sand = cfg["keystone_rank"], cfg["keystone_cost_%s" % cur], cfg["keystone_sand_s"]
    elif kind == "notable":
        rank, cost, sand = cfg["notable_rank"], cfg["notable_cost_%s" % cur], cfg["notable_sand_s"]
    else:
        ranks = cfg["rank_by_ring"]
        prices = cfg["ring_cost_%s" % cur]
        rank, sand = ranks[min(ring, len(ranks) - 1)], 0
        cost = prices[min(ring, len(prices) - 1)]
    if int(cost) <= 0:
        raise GenError("cena %s w %s = %s (balance.json → upgrade_tree) – brak takiego wezla w D269?" % (kind, cur, cost))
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


def check_complete(nodes: List[dict], cfg: dict) -> None:
    """D269: kazda galaz = branch_len pierscieni × 3 tory + KEYSTONE (64 wezly)."""
    have = {n["id"] for n in nodes}
    missing = []
    for b in BRANCHES:
        for code in cfg["lanes"][b]:
            for k in range(int(cfg["branch_len"][b])):
                if "%s_%s_%d" % (b, code, k) not in have:
                    missing.append("%s_%s_%d" % (b, code, k))
        if "%s_keystone" % b not in have:
            missing.append("%s_keystone" % b)
    if missing:
        raise GenError("brak wezlow (%d): %s" % (len(missing), ", ".join(missing[:12])))


# Krawedzie spoza siatki (dwukierunkowe). P-105.1 (autor 22.11): LANCUCH OKUPU osiagalny bez KRWAWEJ DZIESIECINY.
EXTRA_EDGES = [("hook_dr_1", "hook_dr_3")]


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
    by_id = {n["id"]: n for n in nodes}
    for a_id, b_id in EXTRA_EDGES:
        if a_id not in by_id or b_id not in by_id:
            raise GenError("EXTRA_EDGES: brak wezla %s albo %s" % (a_id, b_id))
        connect(by_id[a_id], by_id[b_id])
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


def source_table(table_arg: Optional[str]) -> Tuple[Path, Tuple[List[str], List[List[str]]]]:
    """Zrodlo: --table, inaczej docs/perki/02 (tabela D269), inaczej szkielet z tests/fixtures (UWAGA)."""
    paths = [Path(table_arg)] if table_arg else [TABLE, SKELETON]
    for p in paths:
        if not p.exists():
            continue
        found = find_node_table(md_tables(p.read_text(encoding="utf-8")))
        if found:
            if p == SKELETON and not table_arg:
                print("gen_upgrade_nodes: UWAGA: brak tabeli D269 (kolumny id, style, cur) w %s – czytam szkielet %s" % (
                    TABLE.relative_to(ROOT), SKELETON.relative_to(ROOT)), file=sys.stderr)
            return p, found
    raise GenError("nie znaleziono tabeli wezlow (kolumny id, style, cur) w %s" % ", ".join(str(p) for p in paths))


def build_nodes(found: Tuple[List[str], List[List[str]]]) -> List[dict]:
    cfg = tree_cfg()
    kinds = stat_kinds()
    nodes = nodes_from_node_table(found[0], found[1], cfg, kinds)
    ids = [n["id"] for n in nodes]
    dup = sorted({i for i in ids if ids.count(i) > 1})
    if dup:
        raise GenError("zdublowane id: %s" % dup)
    check_complete(nodes, cfg)
    hub = {"id": "hub", "branch": "", "lane": -1, "ring": -1, "kind": "hub", "rank": 0, "cost": 0, "currency": "",
           "sand": 0, "code": "", "style": "", "planned": False,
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
    """Wartosc Variant w skladni .tres (efekty z zagniezdzeniem)."""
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


def tres(n: dict, src_name: str) -> str:
    note = "GENEROWANE: tools/data/gen_upgrade_nodes.py z %s (%s) – nie edytuj ręcznie · D269, liczby ROBOCZE" % (
        src_name, n["src"])
    if n.get("order"):
        note += " · PLANNED [%s] – efekt zamówiony, węzeł niekupowalny" % n["order"]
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
        'style = &"%s"' % n["style"],
        "planned = %s" % ("true" if n.get("planned") else "false"),
        "rank = %d" % n["rank"],
        'code = &"%s"' % n["code"],
        'currency = &"%s"' % n.get("currency", ""),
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


def rel(p: Path) -> str:
    try:
        return str(p.resolve().relative_to(ROOT))
    except ValueError:
        return p.name


def write_all(nodes: List[dict], out_dir: Path, src_name: str) -> List[str]:
    out_dir.mkdir(parents=True, exist_ok=True)
    wanted = {"%s.tres" % n["id"]: tres(n, src_name) for n in nodes}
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


def diff_dir(nodes: List[dict], out_dir: Path, src_name: str) -> List[str]:
    wanted = {"%s.tres" % n["id"]: tres(n, src_name) for n in nodes}
    have = {p.name for p in out_dir.glob("*.tres")} if out_dir.exists() else set()
    bad = sorted(n for n in have - set(wanted))
    bad += sorted(n for n in wanted if n not in have or (out_dir / n).read_text(encoding="utf-8") != wanted[n])
    return bad


def print_table(nodes: List[dict]) -> None:
    cols = ["id", "style", "cur", "stat", "value", "unit", "op", "extra", "effects", "planned", "icon", "status",
            "name_en", "name_pl", "note"]
    print("| " + " | ".join(cols) + " |")
    print("| " + " | ".join("---" for _ in cols) + " |")
    for n in nodes:
        if n["kind"] == "hub":
            continue
        shown = fnum(n["shown"]).replace(".0", "") if float(n["shown"]).is_integer() else fnum(n["shown"])
        extra = "; ".join("%s %s %s %s" % (e["stat"], fnum(e["shown"]), e["unit"], e["op"]) for e in n["extra"])
        row = [n["id"], n["style"], n["currency"], "`%s`" % n["stat"] if n["stat"] else "",
               shown if n["stat"] else "", n["unit"], n["op"] if n["stat"] else "", extra,
               json.dumps(n.get("effects", []), ensure_ascii=False) if n.get("effects") else "",
               n.get("order", ""), n["icon"].replace("icon_cog_", ""), n["status"], n.get("name_en", ""),
               n.get("name_pl", ""), n.get("note_extra", "")]
        print("| " + " | ".join(row) + " |")


def main(argv: Optional[List[str]] = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--table", default=None, help="zrodlo tabeli (domyslnie docs/perki/02, potem szkielet)")
    ap.add_argument("--out", default=str(OUT_DIR))
    ap.add_argument("--check", action="store_true", help="porownaj z plikami w --out (kod 1 przy roznicy)")
    ap.add_argument("--print-table", action="store_true", help="wydrukuj tabele wezlow")
    args = ap.parse_args(argv)
    try:
        src, found = source_table(args.table)
        nodes = build_nodes(found)
    except GenError as e:
        print("gen_upgrade_nodes: BŁĄD: %s" % e, file=sys.stderr)
        return 2
    src_name = rel(src)
    if args.print_table:
        print_table(nodes)
        return 0
    if args.check:
        bad = diff_dir(nodes, Path(args.out), src_name)
        if bad:
            print("gen_upgrade_nodes: %d plików różni się od tabeli: %s" % (len(bad), ", ".join(bad[:10])))
            return 1
        print("gen_upgrade_nodes: OK – %d węzłów zgodnych z tabelą (%s)" % (len(nodes), src_name))
        return 0
    changed = write_all(nodes, Path(args.out), src_name)
    print("gen_upgrade_nodes: %d węzłów (%d zmienionych) z %s -> %s" % (len(nodes), len(changed), src_name, args.out))
    return 0


if __name__ == "__main__":
    sys.exit(main())
