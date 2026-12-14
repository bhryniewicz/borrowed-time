#!/usr/bin/env python3
"""Uproszczenie (autor 22.11.2026): generator scenariuszy A/B „wylacz jedna mechanike”.

Dla kazdego bota (krwawy, duszny, pol-na-pol) jeden plik `sim/scenariusze/uproszczenie/ablacje_<bot>.yaml`:
wariant `baza` + po jednym wariancie na mechanike, w ktorej bot NIE uzywa danego elementu (parametr bota
`bot.<klucz>` = profil bez tego elementu) albo gra go nie ma (nadpisanie w pamieci, np. `tribute.enabled`).
Wplyw = zycie / baza parami (ten sam seed i konto). Kod i dane gry nietkniete.

Uzycie: python3 tools/sim/uproszczenie/gen_ablacje.py [--kombi]   (z korzenia repo albo kopii)
--kombi: weryfikacja – kombinacje wylaczen (emulacja uproszczonej petli), pliki kombi_<bot>.yaml.
"""
import copy
import json
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
OUT = os.path.join(ROOT, "sim", "scenariusze", "uproszczenie")
BOTS = ["krwawy", "duszny", "pol-na-pol"]
# Zakupy Lady w `economy` (bez krysztalow – osobny wariant): klucz polityki -> etykieta
LADA_KEYS = {"frenzy_min_blood": "bez-szalu", "ransom": "bez-okupu", "discount_below_sand_s": "bez-upustu",
             "grace_min_souls": "bez-laski"}
METRYKI = ["life_length_s", "years_peak_end", "blood_per_min", "souls_per_min", "spend_total_blood",
           "spend_total_souls", "unspent_share_blood", "unspent_share_souls", "won", "actions_rejected"]


def variants(p):
    v = [{"_etykieta": "baza"}]
    eco = p.get("economy", {})
    hel = p.get("helpers", {})
    tro = p.get("trophies", {})
    yrs = p.get("years", {})
    v.append({"_etykieta": "bez-kopert", "bot.envelopes": {}})
    v.append({"_etykieta": "bez-drzewka", "bot.upgrades": {}})
    v.append({"_etykieta": "bez-daniny", "tribute.enabled": False})
    v.append({"_etykieta": "bez-schematow", "bot.schematics": {}})
    # Lada: wszystkie zakupy (Szal, Okup, Upust, Laska, krysztaly) naraz i pojedynczo
    keep = {k: eco[k] for k in ("insert", "keys", "scrapyard_at_victims", "crystals_for_slots") if k in eco}
    v.append({"_etykieta": "bez-lady", "bot.economy": keep})
    for k, lab in LADA_KEYS.items():
        if k in eco:
            e = copy.deepcopy(eco)
            e.pop(k)
            v.append({"_etykieta": lab, "bot.economy": e})
    e = copy.deepcopy(eco)
    e.pop("crystals", None)
    e["insert"] = []
    e.pop("crystals_for_slots", None)
    v.append({"_etykieta": "bez-krysztalow", "bot.economy": e})
    e = copy.deepcopy(eco)
    e["keys"] = []
    v.append({"_etykieta": "bez-kluczy", "bot.economy": e})
    e = copy.deepcopy(eco)
    e["hour_vial"] = True
    e["soul_wick"] = True
    v.append({"_etykieta": "z-czasem-T1T2", "bot.economy": e})
    # Ocaleni / pomocnicy
    h = copy.deepcopy(hel)
    h["survivor"] = [s for s in h.get("survivor", []) if not s.startswith("recruit")]
    h.pop("hire", None)
    v.append({"_etykieta": "bez-pomocnikow", "bot.helpers": h})
    h = copy.deepcopy(hel)
    h["survivor"] = [s for s in h.get("survivor", []) if s != "choir"]
    h.pop("seats_mult", None)
    v.append({"_etykieta": "bez-choru", "bot.helpers": h})
    h = copy.deepcopy(hel)
    h["survivor"] = [s for s in h.get("survivor", []) if s != "alembic"]
    h.pop("cauldrons_mult", None)
    v.append({"_etykieta": "bez-alembiku", "bot.helpers": h})
    # Trofea / Haki / Piec / Tlum / Sito
    v.append({"_etykieta": "bez-trofeow", "bot.trophies": {}})
    t = copy.deepcopy(tro)
    t.pop("crowd_mult", None)
    t.pop("sieve_mult", None)
    v.append({"_etykieta": "bez-tlumu-sita", "bot.trophies": t})
    t = copy.deepcopy(tro)
    t["hang"] = not bool(t.get("hang", False))
    v.append({"_etykieta": "trofea-odwrotnie", "bot.trophies": t})
    # Lata: Ostatnia Szansa
    y = copy.deepcopy(yrs)
    y["last_chance"] = False
    v.append({"_etykieta": "bez-ostatniej-szansy", "bot.years": y})
    return v


def combos(p):
    """Weryfikacja (kombinacje): emulacja uproszczonej petli z istniejacych przelacznikow.
    E1 = bez Kopert + czas z Lady (T1/T2) – „sklep z czasem zamiast Kopert”;
    E2 = E1 + bez martwych (Szal, Klucze, Alembik, Ostatnia Szansa, krysztaly);
    E3 = E2 + bez drzewka (draft nie emulowany – tylko brak kosztu)."""
    eco = copy.deepcopy(p.get("economy", {}))
    eco["hour_vial"] = True
    eco["soul_wick"] = True
    e1 = {"bot.envelopes": {}, "bot.economy": copy.deepcopy(eco)}
    eco2 = copy.deepcopy(eco)
    eco2.pop("frenzy_min_blood", None)
    eco2["keys"] = []
    eco2.pop("crystals", None)
    eco2["insert"] = []
    eco2.pop("crystals_for_slots", None)
    h = copy.deepcopy(p.get("helpers", {}))
    h["survivor"] = [s for s in h.get("survivor", []) if s != "alembic"]
    h.pop("cauldrons_mult", None)
    y = copy.deepcopy(p.get("years", {}))
    y["last_chance"] = False
    e2 = {"bot.envelopes": {}, "bot.economy": eco2, "bot.helpers": h, "bot.years": y}
    e3 = dict(copy.deepcopy(e2), **{"bot.upgrades": {}})
    return [{"_etykieta": "baza"}, dict(e1, _etykieta="E1-bez-kopert+czas"),
            dict(e2, _etykieta="E2-E1+bez-martwych"), dict(e3, _etykieta="E3-E2+bez-drzewka"),
            {"_etykieta": "bez-kopert", "bot.envelopes": {}}]


def yaml_dump(d, ind=0):
    """Minimalny zapis YAML (JSON w liniach – YAML 1.2 czyta JSON-owe wartosci)."""
    pad = "  " * ind
    out = []
    for k, val in d.items():
        if isinstance(val, dict) and k in ("meta",):
            out.append("%s%s:" % (pad, k))
            out.append(yaml_dump(val, ind + 1))
        else:
            out.append("%s%s: %s" % (pad, k, json.dumps(val, ensure_ascii=False)))
    return "\n".join(out)


def main():
    import sys
    kombi = "--kombi" in sys.argv
    os.makedirs(OUT, exist_ok=True)
    for b in BOTS:
        p = json.load(open(os.path.join(ROOT, "sim", "boty", "%s.json" % b)))
        sc = {
            "nazwa": ("uproszczenie-kombi-%s" if kombi else "uproszczenie-ablacje-%s") % b,
            "hipoteza": "Mechanika, ktorej wylaczenie zmienia zycie < 5% (pary), jest kandydatem do wyciecia",
            "kryterium": "life_length_s wariant/baza parami: |mediana - 1| < 0,05 = malo warta",
            "typ": "ab",
            "warianty": combos(p) if kombi else variants(p),
            "postacie": ["condemned"],
            "boty": [b],
            "meta": {"profil": ["perki-0", "perki-cheapest-16"]},
            "krag": 0,
            "tryb": "szybki",
            "seedy": [8000, 9000, 10000, 11000, 12000, 13000, 14000, 15000],
            "zycia_na_sesje": 1,
            "max_ticks": 216000,
            "metryki": METRYKI,
            "wiersze": METRYKI[:-1],
            "kontrole": [{"nazwa": "ODRZUCONE AKCJE BOTA", "metryka": "actions_rejected", "zakres": [0, 0]}],
        }
        path = os.path.join(OUT, ("kombi_%s.yaml" if kombi else "ablacje_%s.yaml") % b)
        with open(path, "w") as fh:
            fh.write("# Wygenerowane: tools/sim/uproszczenie/gen_ablacje.py (autor 22.11.2026 – uproszczenie).\n")
            fh.write(yaml_dump(sc) + "\n")
        print(path, len(sc["warianty"]), "wariantow")


if __name__ == "__main__":
    main()
