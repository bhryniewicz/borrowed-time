#!/usr/bin/env python3
"""Wniesienie szkiców animacji bonusu i Wielkiego Strzału do gry (16.12.2026, Animator).

Źródła (generatory + meta): art/anim_v3/reels_bonus_src/<grupa>/ (README każdej grupy = kontrakt ruchu).
Taśmy PNG: generator zapisuje je u siebie (tapes/, strips/, tasmy/, statyczne/, out/); ten skrypt kopiuje je
do assets/anim/<grupa_gry>/ (jeśli są – po ponownym wygenerowaniu) i z samych meta buduje SpriteFrames (.tres)
oraz wpisy animacji do data/assets.json.

Grupy w grze:
  assets/anim/reels_bonus/   symbole maszyny bonusowej (big_blood, big_souls, big_sand, schematic, scar, jackpot)
  assets/anim/reels_morph/   przemiana zwykłej maszyny w bonusową i jej spoczynek
  assets/anim/reels_banner/  komunikat „SĄD CZASZEK” (PL/EN)
  assets/anim/reels_bigshot/ „WIELKI STRZAŁ!” v1 (PL/EN) + efekty maszyny i sceny (napis v1 zastąpiony przez v2)
  assets/anim/reels_bigshot2/ „WIELKI STRZAŁ!” v2 – nowy napis i wejście (16.12.2026); efekty maszyny zostają z v1
  assets/anim/reels_shouts/  okrzyki nad maszyną przy zwykłych wygranych na linii (PL/EN)

Użycie:
  python3 art/anim_v3/reels_bonus_wnies.py            # kopiuje taśmy, pisze .tres i reels_bonus_src/_assets_fragment.json
  python3 art/anim_v3/reels_bonus_wnies.py --assets   # + scala wpisy do data/assets.json (tylko id z prefiksami niżej)
  python3 art/anim_v3/reels_bonus_wnies.py --only-scrolls --assets   # tylko papirusy (reel_scroll_)
  python3 art/anim_v3/reels_bonus_wnies.py --only-shouts --assets    # tylko okrzyki (reel_shout_)
  python3 art/anim_v3/reels_bonus_wnies.py --only-banner --assets    # tylko komunikat (reel_banner_: v3 + v4 + v5 + v6)
  python3 art/anim_v3/reels_bonus_wnies.py --only-prize --assets     # tylko nagroda (reel_prize_: v1 + v2 ilustracje)
  python3 art/anim_v3/reels_bonus_wnies.py --only-winfx --assets     # tylko wygrane v2 (reel_winfx_: tekstury do ruchu kodem)
  python3 art/anim_v3/reels_bonus_wnies.py --memory   # tabela pamięci (nieskompresowane tekstury) per .tres
  BT_BONUS_TAPES=<katalog szkicu> ... --groups=reels_bigshot2,reels_shouts   # kopiuje PNG tylko tych grup

--assets pracuje na tekście pliku: cudze wpisy zostają bajt w bajt (bez przeformatowania), wpisy z prefiksów niżej
są wymieniane tylko, gdy się zmieniły; nowe trafiają za ostatni wpis swojej grupy.
"""
import json
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
SRC = os.path.join(HERE, "reels_bonus_src")
ASSETS = os.path.join(REPO, "data", "assets.json")
FRAGMENT = os.path.join(SRC, "_assets_fragment.json")   # wpisy do data/assets.json (podgląd przed scaleniem)
PREFIXES = ("reel_bonus_", "reel_morph_", "reel_banner_", "reel_bigshot_", "reel_bigshot2_", "reel_shout_", "reel_prize_", "reel_plaque_",
            "reel_scroll_", "reel_winfx_")
SRC_NOTE = "art/anim_v3/reels_bonus_src/%s/README.md"
SRC_DIR = {"komunikat_v4": "komunikat", "komunikat_v5": "komunikat", "komunikat_v6": "komunikat", "nagroda_v2": "nagroda"}
SRC_DATE = {"strzal_v2": "Wielkiego Strzału v2 16.12.2026", "okrzyki": "okrzyków nad maszyną 16.12.2026",
            "nagroda": "wygranej z bonusu na środku ekranu 17.12.2026",
            "tabliczka": "tabliczki wygranej na maszynie bonusowej 17.12.2026",
            "papirusy": "papirusów wyboru roli Ocalonego 17.12.2026",
            "nagroda_v2": "wygranej z bonusu v2 – przedmioty jako ilustracje 17.12.2026",
            "komunikat_v4": "komunikatu „OSTATECZNA PRÓBA” v4 (kartusz-ilustracja) 17.12.2026",
            "komunikat_v5": "komunikatu „OSTATECZNA PRÓBA” v5 (anime cut-in w 21 tokenach) 18.12.2026",
            "komunikat_v6": "komunikatu „OSTATECZNA PRÓBA” v6 „Karta Wyroku” (części poruszane kodem) 18.12.2026",
            "wygrane_v2": "wygranych v2 – gładkie tekstury ruszane kodem i shaderami 18.12.2026"}

# ------------------------------------------------------------------ model: jedna taśma

class Tape:
    """Jedna animacja w SpriteFrames. regions: [(region, margin|None)] na klatkę; durations w tikach (1/fps)."""

    def __init__(self, aid, anim, group, tres, src_file, dst_file, size, regions, durations, fps, loop,
                 hit_frame, anchor, display_scale, filt, place, layer, note, src_group, gore="none", lang=None,
                 extra=None, file_group=None):
        self.__dict__.update(locals())
        del self.__dict__["self"]
        self.file_group = file_group or group     # katalog pliku PNG (inny niż grupy .tres, gdy taśma jest współdzielona)


def grid_regions(frame, grid, n, first=0):
    fw, fh = frame
    cols = grid[0]
    return [((((i % cols) * fw), (i // cols) * fh, fw, fh), None) for i in range(first, first + n)]


TAPES = []
STATICS = []   # (aid, group, src_file, dst_file, size, anchor, display_scale, filt, place, layer, note, src_group, lang)


def add(*a, **k):
    TAPES.append(Tape(*a, **k))


# ------------------------------------------------------------------ 1. symbole bonusu
SYM_SRC = {
    "big_blood": ("sym_blood_souls", "tapes", "reels_bonus_meta.json"),
    "big_souls": ("sym_blood_souls", "tapes", "reels_bonus_meta.json"),
    "big_sand": ("sym_sand_schematic", "strips", "meta.json"),
    "schematic": ("sym_sand_schematic", "strips", "meta.json"),
    "scar": ("sym_scar_jackpot", "strips", "meta.json"),
    "jackpot": ("sym_scar_jackpot", "strips", "meta.json"),
}
SYM_GORE = {"big_blood": "full", "scar": "full"}
SYM_DESC = {
    "big_blood": "kielich krwi: gejzer z czaszy (tik 9), słup krwi, fala w polu",
    "big_souls": "latarnia dusz: szybka pęka (tik 9), słup zielonego ognia, chmara dusz",
    "big_sand": "wór piasku – „czas się cofa”: pęka sznur (tik 9), fontanna ziaren, cofanie",
    "schematic": "schemat – „projekt ożywa”: arkusz rozwija się (tik 9), zębatki, stempel (tik 48)",
    "scar": "Blizna: szwy pękają, rozerwanie rany (tik 27), znak-drzewo, żar",
    "jackpot": "Czaszka Jackpotu: błysk i skok (tik 9), kłapanie szczęką, fontanna kropli krwi i okruchów kości (warstwa coins – dawne monety, 17.12.2026)",
}
LAYER_NOTE = {
    "body": "na poziomie pola (gra chowa statyczny symbol pola na czas pokazu)",
    "over": "nakładka NAD wszystkimi polami i ramą bębnów; start razem z body",
    "rays": "nad polami, POD warstwą over (kolejność: rays → over → coins)",
    "coins": "na samym wierzchu (kolejność: rays → over → coins)",
    "idle": "pętla spoczynku; start w losowym miejscu pętli",
}


def load_symbols():
    metas = {}
    for sym, (grp, sub, mf) in SYM_SRC.items():
        key = (grp, sub, mf)
        if key not in metas:
            metas[key] = json.load(open(os.path.join(SRC, grp, sub, mf), encoding="utf-8"))
        meta = metas[key]
        names = [n for n in meta if n == "idle_" + sym or n == "win_" + sym or n.startswith("win_%s_" % sym)]
        for n in sorted(names):
            m = meta[n]
            layer = m.get("layer") or ("idle" if n.startswith("idle_") else "body")
            if n.endswith(("_over", "_rays", "_coins")):
                layer = n.rsplit("_", 1)[1]
            scale = int(m.get("scale", 1))
            filt = m.get("filter", "linear")
            size = m.get("size", [420, 480])
            anchor = m.get("anchor", [210, 210])
            fname = "reel_%s.png" % n
            dst = fname
            # płytka jackpot_big == płytka jackpot (bajt w bajt, te same regiony) – jedna tekstura
            if n == "win_jackpot_big":
                dst = "reel_win_jackpot.png"
            rest = n.split("_", 1)[1][len(sym):]         # np. "_big_over" dla win_scar_big_over
            big = rest.startswith("_big")
            # osobny .tres na wariant big (3 w linii) – ładowany tylko wtedy, gdy wynik go wymaga
            tres = "reels_bonus_idle.tres" if layer == "idle" else "reels_bonus_%s%s.tres" % (sym, "_big" if big else "")
            note = ("płótno %dx%d px pliku, zaczep (%g, %g) = środek okna pola bonusowego; klatki przycięte w atlas, "
                    "AtlasTexture.margin odtwarza płótno. Warstwa %s: %s. " % (size[0], size[1], anchor[0], anchor[1],
                                                                               layer, LAYER_NOTE[layer]))
            if scale != 1:
                note += "Połowa rozdzielczości: AnimatedSprite2D.scale = %d, texture_filter NEAREST. " % scale
            if layer == "idle":
                note += "„Ogranicz ruch”: stała klatka 0 (= symbol statyczny)."
            else:
                note += ("Pokaz 2,0 s (60 tików @30); przy kilku liniach speed_scale 1.333. %s. Wariant big = 3 w linii. "
                         "„Ogranicz ruch”: pominąć, klatka 0 idle_%s i od razu wynik." % (SYM_DESC[sym], sym)
                         if not big else
                         "Pokaz 2,0 s; wariant big (3 w linii). %s. „Ogranicz ruch”: pominąć." % SYM_DESC[sym])
            add("reel_bonus_" + n, n, "reels_bonus", tres, os.path.join(SRC, grp, sub, fname), dst, size,
                [(tuple(r), tuple(mg)) for r, mg in m["regions"]], m["durations"], m["fps"], m["loop"],
                m.get("hit_frame"), anchor, scale, filt,
                {"space": "pole", "pos": "środek okna pola (WIN_X/WIN_Y × 519/869 + x panelu 1401)"},
                layer, note, grp, gore=SYM_GORE.get(sym, "none") if layer != "idle" else "none",
                extra={"symbol": sym, "big": big})


# ------------------------------------------------------------------ 2. przemiana maszyny
MORPH_TRES = {
    "czaszka_oczy": "in", "zar_lot": "in", "luk_czaszka": "in", "pekniecia": "in", "kurtyna_we": "in", "final": "in",
    "korona": "parts", "krata": "parts", "tabliczka": "parts", "lancuch_p": "parts", "lancuch_l": "parts",
    "kurtyna_wy": "out",
    "idle_medalion": "idle", "idle_galka": "idle", "idle_blysk": "idle", "idle_kropla": "idle", "poswiata": "idle",
}
MORPH_GORE = {"kurtyna_we": "full", "kurtyna_wy": "full", "luk_czaszka": "full", "idle_kropla": "full", "korona": "full",
              "krata": "full", "idle_medalion": "full"}


def load_morph():
    meta = json.load(open(os.path.join(SRC, "przemiana", "tasmy.json"), encoding="utf-8"))
    for name, m in meta.items():
        scale = int(m.get("scale", 1))
        filt = "nearest" if m.get("space") == "c" else "linear"
        fr = m["frame"]
        tres = "reels_morph_%s.tres" % MORPH_TRES[name]
        if isinstance(m.get("pos"), list):
            place = {"space": "panel", "pos": m["pos"], "parent": m.get("parent", "")}
            anchor = [0, 0]
        else:
            place = {"space": "panel", "pos": m.get("pos"), "parent": m.get("parent", "")}
            anchor = m.get("anchor", [0, 0])
        fps = m.get("fps") or 1
        base_note = "%s. Start (wejście): %s. Szczegóły ruchu: README przemiany. " % (
            m.get("opis", ""), ("klatka %d @30 od zatrzymania bębnów" % m["start_frame"]) if "start_frame" in m else "–")
        if scale != 1:
            base_note += "Siatka 1/3: scale %d, NEAREST (173×360 → 519×1080). " % scale
        extra = {}
        if "reveal_y" in m:
            extra["reveal_y"] = m["reveal_y"]
            base_note += "reveal_y[i] = wysokość/góra BonusClip przy klatce i (skokowo, bez interpolacji). "
        if "start_frame" in m:
            extra["start_frame"] = m["start_frame"]
        tail = m.get("loop_tail")
        n = m["frames"]
        hf = m.get("hit_frame")
        if tail:
            a, b = tail
            add("reel_morph_" + name, name, "reels_morph", tres, os.path.join(SRC, "przemiana", m["file"]),
                os.path.basename(m["file"]), fr, grid_regions(fr, m["grid"], a), [1] * a, fps, False, hf, anchor,
                scale, filt, place, "morph", base_note + "Po końcu grać %s_loop (klatki %d–%d taśmy)." % (name, a, b),
                "przemiana", gore=MORPH_GORE.get(name, "none"), extra=dict(extra))
            add("reel_morph_%s_loop" % name, name + "_loop", "reels_morph", tres,
                os.path.join(SRC, "przemiana", m["file"]), os.path.basename(m["file"]), fr,
                grid_regions(fr, m["grid"], b - a + 1, first=a), [1] * (b - a + 1), fps, True, None, anchor, scale,
                filt, place, "morph", "Ogon pętli taśmy %s (klatki %d–%d) – po %s, aż zakryje go kurtyna." % (
                    name, a, b, name), "przemiana", gore=MORPH_GORE.get(name, "none"))
        else:
            add("reel_morph_" + name, name, "reels_morph", tres, os.path.join(SRC, "przemiana", m["file"]),
                os.path.basename(m["file"]), fr, grid_regions(fr, m["grid"], n), [1] * n, fps, bool(m.get("loop")),
                hf, anchor, scale, filt, place, "morph", base_note, "przemiana",
                gore=MORPH_GORE.get(name, "none"), extra=extra)


# ------------------------------------------------------------------ 3. komunikat „SĄD CZASZEK”
def load_banner():
    meta = json.load(open(os.path.join(SRC, "komunikat", "tasmy.json"), encoding="utf-8"))
    sc = int(meta.get("scale", 3))
    for key, m in meta["tapes"].items():
        lang = None
        base = key
        for lg in ("pl", "en"):
            if key.endswith("_" + lg):
                lang, base = lg, key[:-3]
        if key.startswith("static:"):
            nm = key.split(":", 1)[1]
            fn = os.path.basename(m["file"])
            st_anchor, st_place = [0, 0], {"space": "screen", "pos": m["anchor_px"]}
            if nm == "czaszka":     # pozycja z tasmy.json to tylko miejsce w złożeniu; liczy się środek czaszki
                st_anchor = meta["skull_center_in_frame"]
                st_place = {"space": "screen", "pos": [[205, 477], [1195, 477]], "flip_h_right": True}
            STATICS.append(dict(aid="reel_banner_static_" + nm, group="reels_banner",
                                src=os.path.join(SRC, "komunikat", m["file"]), dst="static/" + fn, size=m["frame"],
                                anchor=st_anchor, scale=sc, filt="nearest", place=st_place, layer="banner", note=m["note"] + (
                                "" if "ogranicz" in m["note"] else ". Stan spoczynku / wariant „ogranicz ruch”."), src_group="komunikat", lang=nm[-2:]
                                if nm.endswith(("_pl", "_en")) else None))
            continue
        tres = "reels_banner_%s.tres" % lang if lang else "reels_banner.tres"
        anchor = [0, 0]
        place = {"space": "screen", "pos": m["anchor_px"]}
        if m.get("anchor_px") is None:
            if base.startswith("czaszka"):
                anchor = meta["skull_center_in_frame"]
                place = {"space": "screen", "pos": "ruchomy (silnik): cel lewa (205, 477), prawa (1195, 477) – flip_h"}
            else:
                anchor = [m["frame"][0] / 2, m["frame"][1] / 2]
                place = {"space": "screen", "pos": "punkt osadzenia czaszki (silnik)"}
        n = m["frames"]
        note = m.get("note", "") + ". Skala ×%d NEAREST (1 lp = 3 px)." % sc
        extra = {}
        if base == "napis_in":
            extra["hit_frames"] = meta["hits"][lang]
            note += " Uderzenia liter: %s (ostatnie = kulminacja)." % meta["hits"][lang]
        add("reel_banner_" + key, base, "reels_banner", tres, os.path.join(SRC, "komunikat", m["file"]),
            os.path.basename(m["file"]), m["frame"], grid_regions(m["frame"], m["grid"], n), [1] * n, m["fps"],
            bool(m["loop"]), m.get("hit_frame"), anchor, sc, "nearest", place, "banner", note, "komunikat",
            lang=lang, extra=extra)


# ------------------------------------------------------------------ 3d. komunikat v6 – „Karta Wyroku” z części (komunikat/gen_v6.py)
def load_banner_v6():
    """v6 (18.12.2026): pojedyncze obrazy-części poruszane kodem (bez SpriteFrames), ilustracja gładka w gamie
    palety (wyjątek autora), filtr liniowy. PNG generator pisze wprost do assets/anim/reels_banner/v6/.
    Kontrakt (punkt C, warstwy, oś czasu w sekundach): komunikat/README.md, sekcja v6."""
    meta = json.load(open(os.path.join(SRC, "komunikat", "v6", "czesci_v6.json"), encoding="utf-8"))
    tail = " Ilustracja gładka w gamie palety (wyjątek autora 18.12.2026), filtr liniowy. Kontrakt (punkt C, warstwy, oś czasu): README komunikat, sekcja v6."
    place = {"space": "screen", "pos": "względem C = (field_right / 2, 470); pozycje części w README v6"}
    for key, m in meta.items():
        if key.startswith("_"):
            continue
        dst = os.path.join(REPO, "assets", "anim", "reels_banner", "v6", m["file"])
        extra = {"blend": m["blend"]}
        for k in ("tint", "eyes", "chevron_dx"):
            if k in m:
                extra[k] = m[k]
        STATICS.append(dict(aid="reel_banner_v6_" + key, group="reels_banner", src=dst, dst="v6/" + m["file"],
                            size=m["size"], anchor=m["anchor"], scale=m["display_scale"], filt="linear", place=place,
                            layer="banner_v6", note=m["note"] + "." + tail, src_group="komunikat_v6", lang=m.get("lang"),
                            extra=extra))


def load_winfx():
    """Wygrane v2 (18.12.2026): statyczne tekstury (słowa okrzyków, glify, Wielki Strzał, pęknięcia, maski, cząsteczki,
    efekty per symbol, tabliczka pola wygranych) ruszane kodem i shaderami; gładkie, filtr liniowy (wyjątek autora).
    PNG generator pisze wprost do assets/anim/reels_winfx/. Kontrakt: reels_bonus_src/wygrane_v2/README.md."""
    meta = json.load(open(os.path.join(SRC, "wygrane_v2", "czesci.json"), encoding="utf-8"))
    tail = " Gładka ilustracja w tokenach palety (wyjątek autora 18.12.2026), filtr liniowy. Kontrakt: README wygrane_v2."
    place = {"space": "screen", "pos": "README wygrane_v2"}
    for key, m in meta.items():
        if key.startswith("_"):
            continue
        dst = os.path.join(REPO, "assets", "anim", "reels_winfx", m["file"])
        extra = {"blend": m["blend"], "tint": m["tint"]}
        for k in ("word", "glyphs", "patch_margin", "channels", "repeat", "symbol", "slots"):
            if k in m:
                extra[k] = m[k]
        STATICS.append(dict(aid="reel_winfx_" + key, group="reels_winfx", src=dst, dst=m["file"],
                            size=m["size"], anchor=m["anchor"], scale=m["display_scale"], filt="linear", place=place,
                            layer="winfx", note=m["note"] + "." + tail, src_group="wygrane_v2", lang=m.get("lang"),
                            extra=extra))


# ------------------------------------------------------------------ 3c. komunikat v5 – anime cut-in (komunikat/gen_v5.py)
def load_banner_v5():
    """v5 (18.12.2026): jak v4 (atlasy przyciętych klatek z margin), ale ŚCIŚLE 21 tokenów, alfa 0/255,
    display_scale 1, filtr nearest. Pliki: assets/anim/reels_banner/v5/, SpriteFrames: reels_banner_v5.tres (wspólne)
    + reels_banner_v5_<lang>.tres. Kontrakt: komunikat/README.md, sekcja v5."""
    base = os.path.join(SRC, "komunikat", "v5")
    meta = json.load(open(os.path.join(base, "tasmy_v5.json"), encoding="utf-8"))
    c = meta["_contract"]
    tail = " Tylko 21 tokenów, alfa 0/255, filtr nearest. Kontrakt (zaczep, warstwy, oś czasu): README komunikat, sekcja v5."
    for key, m in meta.items():
        if key.startswith("_"):
            continue
        lang = m.get("lang")
        filt = m.get("filter", "nearest")
        place = {"space": "screen", "pos": "środek klina C: (field_right / 2, %d); projekt %s" % (
            c["anchor_screen"][1], c["anchor_screen"])}
        if m["layer"] == "oczy":
            place = {"space": "screen", "pos": "środek czaszki: C + %s (lewa) / C + %s (prawa, flip_h)" % (
                c["eyes_offset"][0], c["eyes_offset"][1]), "flip_h_right": True}
        aid = "reel_banner_v5_" + key
        if m.get("static"):
            STATICS.append(dict(aid=aid, group="reels_banner", src=os.path.join(base, m["file"]),
                                dst="v5/" + os.path.basename(m["file"]), size=m["frame"], anchor=m["anchor"],
                                scale=m["display_scale"], filt=filt, place=place, layer="banner_v5_" + m["layer"],
                                note=m["note"] + "." + tail, src_group="komunikat_v5", lang=lang))
            continue
        tres = "reels_banner_v5_%s.tres" % lang if lang else "reels_banner_v5.tres"
        regs = [(tuple(r), tuple(mg)) for r, mg in m["regions"]]
        extra = {"hit_frames": m["hit_frames"]} if "hit_frames" in m else {}
        add(aid, key, "reels_banner", tres, os.path.join(base, m["file"]), "v5/" + os.path.basename(m["file"]),
            m["frame"], regs, m["durations"], m["fps"], bool(m["loop"]), m.get("hit_frame"), m["anchor"],
            m["display_scale"], filt, place, "banner_v5_" + m["layer"], m["note"] + "." + tail, "komunikat_v5",
            lang=lang, extra=extra)


# ------------------------------------------------------------------ 3b. komunikat v4 – kartusz-ilustracja (komunikat/gen_v4.py)
def load_banner_v4():
    """v4 (17.12.2026): taśmy = atlasy przyciętych klatek (regiony z margin), filtr liniowy, display_scale 1 lub 2.
    Pliki: assets/anim/reels_banner/v4/, SpriteFrames: reels_banner_v4.tres (wspólne) + reels_banner_v4_<lang>.tres.
    Kontrakt: komunikat/README.md, sekcja v4."""
    base = os.path.join(SRC, "komunikat", "v4")
    meta = json.load(open(os.path.join(base, "tasmy_v4.json"), encoding="utf-8"))
    c = meta["_contract"]
    tail = " Filtr liniowy. Kontrakt (zaczep na ekranie, warstwy, oś czasu): README komunikat, sekcja v4."
    for key, m in meta.items():
        if key.startswith("_"):
            continue
        lang = m.get("lang")
        place = {"space": "screen", "pos": "środek kartusza: (field_right / 2, %d); projekt %s" % (
            c["anchor_screen"][1], c["anchor_screen"])}
        if m["layer"] == "oczy":
            place = {"space": "screen", "pos": "środek czaszki: środek kartusza + %s; prawa flip_h" % c["eyes_offset"],
                     "flip_h_right": True}
        aid = "reel_banner_v4_" + key
        if m.get("static"):
            STATICS.append(dict(aid=aid, group="reels_banner", src=os.path.join(base, m["file"]),
                                dst="v4/" + os.path.basename(m["file"]), size=m["frame"], anchor=m["anchor"],
                                scale=m["display_scale"], filt="linear", place=place, layer="banner_v4_" + m["layer"],
                                note=m["note"] + "." + tail, src_group="komunikat_v4", lang=lang))
            continue
        tres = "reels_banner_v4_%s.tres" % lang if lang else "reels_banner_v4.tres"
        regs = [(tuple(r), tuple(mg)) for r, mg in m["regions"]]
        extra = {"hit_frames": m["hit_frames"]} if "hit_frames" in m else {}
        add(aid, key, "reels_banner", tres, os.path.join(base, m["file"]), "v4/" + os.path.basename(m["file"]),
            m["frame"], regs, m["durations"], m["fps"], bool(m["loop"]), m.get("hit_frame"), m["anchor"],
            m["display_scale"], "linear", place, "banner_v4_" + m["layer"], m["note"] + "." + tail, "komunikat_v4",
            lang=lang, extra=extra)


# ------------------------------------------------------------------ 4. Wielki Strzał
BIG = {  # nazwa: (skala, fps, pętla, hit_frame, zaczep w klatce, miejsce, opis)
    "banner_intro": (3, 30, False, 15, [0, 0], {"space": "screen", "pos": [102, 0]}, "wejście napisu; klatka 15 = huk (0,50 s)"),
    "banner_loop": (3, 30, True, None, [0, 0], {"space": "screen", "pos": [102, 0]}, "pętla napisu; klatka 0 = stan spoczynkowy"),
    "banner_outro": (3, 30, False, 0, [0, 0], {"space": "screen", "pos": [102, 0]}, "wyjście napisu (błysk w klatce 0)"),
    "banner_hit": (3, 30, False, 0, [0, 0], {"space": "screen", "pos": [102, 0]}, "nakładka nad napisem przy dolocie komety / finale"),
    "spire_sheaf": (2, 30, False, 4, [64, 150], {"space": "panel", "pos": [[85, 45], [436, 45]]}, "snop z iglicy; prawa iglica flip_h"),
    "window_burst": (2, 30, False, 2, [0, 0], {"space": "panel", "pos": [-201, 105]}, "wybuch okna bębnów (finał)"),
    "cell_burst": (2, 30, False, 1, [56, 56], {"space": "pole", "pos": "środek pola bębna"}, "wybuch pola linii"),
    "rays_loop": (2, 12, True, None, [0, 0], {"space": "panel", "pos": [-42, 105]}, "promienie za oknem (12 fps, w finale 24 fps = speed_scale 2)"),
    "floor_wave": (3, 30, False, 0, [0, 0], {"space": "screen", "pos": [129, 438]}, "fala po posadzce od krawędzi panelu (1401, 800)"),
    "frame_glow": (1, 1, False, None, [0, 0], {"space": "panel", "pos": [0, 0]}, "światła ramy w złocie; silnik animuje tylko alfę"),
    "coin_spin": (3, 18, True, None, [5.5, 5.5], {"space": "screen", "pos": "cząstka (silnik)"}, "kropla krwi – kołysanie (dawna moneta, 17.12.2026; id bez zmian), losowa faza"),
    "blood_drop": (3, 1, False, None, [2.5, 3.5], {"space": "screen", "pos": "cząstka (silnik)"}, "kropla: klatka 0 = wznoszenie, 1 = opadanie (vy > 500 px/s) – klatkę wybiera silnik"),
    "blood_splat": (3, 20, False, 0, [7, 7], {"space": "screen", "pos": "punkt upadku kropli (środek dołu)"}, "rozprysk kropli; ostatnia klatka stoi do 1,0 s"),
    "glint": (3, 30, False, None, [4.5, 4.5], {"space": "screen", "pos": "na leżącej monecie"}, "błysk monety"),
}
BIG_GORE = {"blood_drop": "full", "blood_splat": "full"}


def load_bigshot():
    meta = json.load(open(os.path.join(SRC, "strzal", "out", "meta.json"), encoding="utf-8"))
    for key, m in meta.items():
        if key.startswith("_"):
            continue
        lang = None
        base = key
        for lg in ("pl", "en"):
            if key.startswith("banner_%s_" % lg):
                lang, base = lg, "banner_" + key.split("_", 2)[2]
        sc, fps, loop, hf, anchor, place, desc = BIG[base]
        extra = None
        sup = BIG2_SUPERSEDES.get(base.replace("banner_", "banner_%s_" % lang) if lang else base)
        if sup:
            extra = {"superseded_by": sup}
            desc = "ZASTĄPIONE przez Wielki Strzał v2 (%s) – plik zostaje, dopóki kod gry go używa. %s" % (
                ", ".join(sup), desc)
        tres = "reels_bigshot_%s.tres" % lang if lang else "reels_bigshot.tres"
        n = m["frames"]
        add("reel_bigshot_" + key, base, "reels_bigshot", tres, os.path.join(SRC, "strzal", "out", m["file"]),
            m["file"], m["frame"], grid_regions(m["frame"], m["grid"], n), [1] * n, fps, loop, hf, anchor, sc,
            "linear" if sc == 1 else "nearest", place, "bigshot",
            desc + ". Oś czasu i ruchy w silniku: README Wielkiego Strzału.", "strzal",
            gore=BIG_GORE.get(base, "none"), lang=lang, extra=extra)
    # frame_glow nie ma wpisu w meta.json (1 klatka 519×1080)
    if not any(t.anim == "frame_glow" for t in TAPES):
        sc, fps, loop, hf, anchor, place, desc = BIG["frame_glow"]
        add("reel_bigshot_frame_glow", "frame_glow", "reels_bigshot", "reels_bigshot.tres",
            os.path.join(SRC, "strzal", "out", "frame_glow.png"), "frame_glow.png", [519, 1080],
            [((0, 0, 519, 1080), None)], [1], fps, loop, hf, anchor, sc, "linear", place, "bigshot",
            desc + ". Alfa = szczyt × exp(−t / 0,16 s) (README).", "strzal")
    for lg in ("pl", "en"):
        sup = BIG2_SUPERSEDES["banner_%s_static" % lg]
        STATICS.append(dict(aid="reel_bigshot_banner_%s_static" % lg, group="reels_bigshot",
                            src=os.path.join(SRC, "strzal", "out", "banner_%s_static.png" % lg),
                            dst="static/banner_%s_static.png" % lg, size=[400, 132], anchor=[0, 0], scale=3,
                            filt="nearest", place={"space": "screen", "pos": [102, 0]}, layer="bigshot",
                            note="ZASTĄPIONE przez Wielki Strzał v2 (%s) – plik zostaje, dopóki kod gry go używa. "
                                 "napis „ogranicz ruch” (bez intro/pętli/wyjścia), kwota wpisana od razu" % ", ".join(sup),
                            src_group="strzal", lang=lg, extra={"superseded_by": sup}))


# ------------------------------------------------------------------ 5. Wielki Strzał v2 (nowy napis i wejście)
B2 = "reel_bigshot2_"
BIG2_SUPERSEDES = {}
for _lg in ("pl", "en"):
    BIG2_SUPERSEDES.update({
        "banner_%s_intro" % _lg: [B2 + "seed", B2 + "impact_" + _lg, B2 + "slam_" + _lg, B2 + "plate_in"],
        "banner_%s_loop" % _lg: [B2 + "logo_%s_loop" % _lg, B2 + "plate_loop", B2 + "rays_logo", B2 + "sub_" + _lg],
        "banner_%s_outro" % _lg: [B2 + "melt_" + _lg, B2 + "plate_out", B2 + "sub_out_" + _lg],
        "banner_%s_static" % _lg: [B2 + "logo_%s_static" % _lg, B2 + "plate", B2 + "rays_logo_static"],
    })
BIG2_SUPERSEDES["banner_hit"] = [B2 + "banner_hit"]
S2_STAGE = [699, 429]       # środek pola gry (px ekranu)
S2_TOP = [699, 180]         # środek napisu po uniesieniu
S2_PLATE = [102, 375]       # róg tabliczki kwoty
S2_TRES = {"seed": "intro", "impact": "intro", "slam": "intro"}   # wejście: osobny .tres, zwolnić po 2,0 s
# nazwa (bez języka): (animacja, fps, pętla, hit_frame, zaczep w klatce lp, miejsce, warstwa, opis)
BIG2 = {
    "seed": ("seed", 30, False, 23, [120, 120], {"space": "screen", "pos": S2_STAGE},
             "s2_seed", "zalążek-kropla od t=0,20 s; pierścienie docierają w kl. 9/16/23 (0,50/0,73/0,97 s); kl. 23 = "
             "kropla bieleje i pęka, kl. 24–25 = cisza (biały punkt)"),
    "impact": ("impact", 30, False, 0, [0, 0], {"space": "screen", "pos": [0, 0]},
               "s2_impact", "klatki uderzeniowe STRZAŁ od t=1,07 s, cały ekran 640×360 lp = 1920×1080, nieprzezroczyste; "
               "pod spodem ColorRect na cały viewport w kolorze tła klatki (kl. 0 #f3e6d8, kl. 1 #0d0c0f) – przy aspect=expand "
               "taśma nie zakrywa boków"),
    "slam": ("slam", 30, False, 0, [200, 120], {"space": "screen", "pos": S2_STAGE, "moves_to": S2_TOP},
             "s2_logo", "wbicie napisu od t=1,13 s na środku pola gry (skala i przechył wbite w klatki; drganie liter kl. 6–20); "
                        "od 1,50 s węzeł-rodzic jedzie S→G; po końcu (2,00 s) logo_loop od klatki 0"),
    "logo_loop": ("logo_loop", 15, True, None, [152, 59], {"space": "screen", "pos": S2_TOP},
                  "s2_logo", "pętla napisu 15 kl./s (3,6 s); klatka 0 = stan czytelny"),
    "logo_bump": ("logo_bump", 30, False, 0, [168, 67], {"space": "screen", "pos": "środek napisu (G)"},
                  "s2_bump", "nakładka NAD pętlą przy dolocie komety (+0,50 s od linii) i w finale (napis 106% na 2 klatki)"),
    "rays_logo": ("rays_logo", 15, True, None, [180, 100], {"space": "screen", "pos": "środek napisu (jedzie z napisem)"},
                  "s2_rays", "promienie POD napisem: alfa 0,75 (wejście 0,2 s od 1,13 s), w finale alfa 1,0 i speed_scale 2 (30 kl./s), "
                             "gaśnie 4,40→4,65 s"),
    "sub": ("sub_in", 30, False, 1, [66, 10], {"space": "screen", "pos": "środek napisu + (0, 186) px"},
            "s2_sub", "podpis od t=1,30 s: kl. 0 = sylwetka w kości przez 2 tiki, kl. 1 = właściwy (stoi)"),
    "sub_out": ("sub_out", 30, False, 0, [66, 10], {"space": "screen", "pos": "środek napisu + (0, 186) px"},
                "s2_sub", "wyjście podpisu przy przekazaniu (4,40 s): 2 tiki sylwetki, po animation_finished ukryć"),
    "sub_digits": ("sub_digit", 1, False, None, [0, 0],
                   {"space": "sub", "pos_lp": {"pl": [29, 2], "en": [23, 2]}, "note": "róg cyfry w lp klatki podpisu (×3 px)"},
                   "s2_sub", "cyfry 2/3/4/5 – klatkę wybiera silnik: frame = liczba linii − 2 (bez odtwarzania)"),
    "plate_in": ("plate_in", 30, False, 2, [0, 0], {"space": "screen", "pos": S2_PLATE},
                 "s2_plate", "tabliczka kwoty wchodzi od t=1,60 s, potem plate_loop; wnętrze kwoty 321×78 px od (540, 414), "
                             "środek (700, 453)"),
    "plate_out": ("plate_out", 30, False, None, [0, 0], {"space": "screen", "pos": S2_PLATE},
                  "s2_plate", "wyjście tabliczki = plate_in od tyłu (4,40 s)"),
    "plate_loop": ("plate_loop", 30, True, None, [0, 0], {"space": "screen", "pos": S2_PLATE},
                   "s2_plate", "pętla tabliczki (biegnące błyski ramy), 2,0 s"),
    "melt": ("melt", 30, False, 0, [152, 59], {"space": "screen", "pos": S2_TOP},
             "s2_logo", "topnienie napisu zamiast pętli od 4,40 s (kl. 0 = błysk); ten sam róg co pętla, klatka wyższa w dół; "
                        "strugi startują w kl. 5/6/7 z punktów lp (60,66), (152,50), (246,44)"),
    "stream_head": ("stream_head", 20, True, None, [8, 8], {"space": "screen", "pos": "głowa strugi (ruch w silniku)"},
                    "s2_stream", "głowa strugi krwi, bez obracania; tor Béziera i ogon z kwadratów rysuje silnik"),
    "stream_splash": ("stream_splash", 30, False, 0, [28, 28],
                      {"space": "screen", "pos": [[1639, 118], [1660, 138], [1682, 118]]},
                      "s2_stream", "rozprysk przy dolocie strugi (lewy oczodół / nos / prawy oczodół czaszki w łuku)"),
}
BIG2_GORE = {"melt", "stream_head", "stream_splash"}


def load_bigshot2():
    meta = json.load(open(os.path.join(SRC, "strzal_v2", "out", "meta.json"), encoding="utf-8"))
    out = os.path.join(SRC, "strzal_v2", "out")
    tail = " Oś czasu i ruchy w silniku: README strzal_v2. Skala ×3 NEAREST (1 lp = 3 px)."
    for key, m in meta.items():
        if key.startswith("_"):
            continue
        toks = key.split("_")
        lang = next((t for t in toks if t in ("pl", "en")), None)
        base = "_".join(t for t in toks if t != lang)     # logo_pl_loop -> logo_loop, impact_en -> impact
        anim, fps, loop, hf, anchor, place, layer, desc = BIG2[base]
        part = S2_TRES.get(base, "")
        tres = "reels_bigshot2%s%s.tres" % ("_" + part if part else "", "_" + lang if lang else "")
        n = m["frames"]
        regs = grid_regions(m["frame"], m["grid"], n)
        durs = [1] * n
        extra = {}
        if base == "sub":
            durs = [2, 1]
        if base == "melt":
            extra["stream_launch_frames"] = [5, 6, 7]
            extra["stream_sources_lp"] = meta["_anchors"]["melt"]["stream_sources_frame_lp"]
        if base == "seed":
            extra["ring_frames"] = [9, 16, 23]
        if base == "slam":
            extra["next"] = "logo_loop"
        add(B2 + key, anim, "reels_bigshot2", tres, os.path.join(out, m["file"]), m["file"], m["frame"], regs, durs,
            fps, loop, hf, anchor, 3, "nearest", place, layer, desc + "." + tail, "strzal_v2",
            gore="full" if base in BIG2_GORE else "none", lang=lang, extra=extra)
        if base == "sub":       # wyjście podpisu: 2 tiki klatki 0
            add(B2 + "sub_out_" + lang, "sub_out", "reels_bigshot2", tres, os.path.join(out, m["file"]), m["file"],
                m["frame"], regs[:1], [2], 30, False, 0, anchor, 3, "nearest", place, "s2_sub",
                BIG2["sub_out"][7] + "." + tail, "strzal_v2", lang=lang)
        if base == "plate_in":  # wyjście tabliczki: te same klatki od tyłu
            pa = BIG2["plate_out"]
            add(B2 + "plate_out", pa[0], "reels_bigshot2", tres, os.path.join(out, m["file"]), m["file"], m["frame"],
                list(reversed(regs)), durs, pa[1], pa[2], pa[3], pa[4], 3, "nearest", pa[5], pa[6], pa[7] + "." + tail,
                "strzal_v2")
    # banner_hit z v1: ta sama taśma, nowe zaczepienie – osobna animacja w reels_bigshot2.tres (tekstura współdzielona)
    old = json.load(open(os.path.join(SRC, "strzal", "out", "meta.json"), encoding="utf-8"))["banner_hit"]
    add(B2 + "banner_hit", "banner_hit", "reels_bigshot2", "reels_bigshot2.tres",
        os.path.join(REPO, "assets", "anim", "reels_bigshot", old["file"]), old["file"], old["frame"],
        grid_regions(old["frame"], old["grid"], old["frames"]), [1] * old["frames"], 30, False, 0, [0, 0], 3, "nearest",
        {"space": "screen", "pos": [102, 243]}, "s2_hit",
        "nakładka v1 (plik assets/anim/reels_bigshot/banner_hit.png) z nowym zaczepieniem: róg (102, 243) zamiast (102, 0) – "
        "środek fali = środek tabliczki (700, 453). Przy dolocie komety (+0,50 s od linii) i w finale." + tail, "strzal_v2",
        file_group="reels_bigshot")
    for nm, sz, place, layer, note, lang in (
            ("logo_pl_static", None, {"space": "screen", "pos": S2_TOP}, "s2_logo", "napis „ogranicz ruch” w G", "pl"),
            ("logo_en_static", None, {"space": "screen", "pos": S2_TOP}, "s2_logo", "napis „ogranicz ruch” w G", "en"),
            ("rays_logo_static", None, {"space": "screen", "pos": S2_TOP}, "s2_rays",
             "promienie „ogranicz ruch” (alfa 0,55) za napisem", None),
            ("plate", None, {"space": "screen", "pos": S2_PLATE}, "s2_plate",
             "tabliczka kwoty bez ruchu („ogranicz ruch”; kwota wpisana od razu)", None)):
        anchor = {"logo": [152, 59], "rays": [180, 100], "plate": [0, 0]}[nm.split("_")[0]]
        STATICS.append(dict(aid=B2 + nm, group="reels_bigshot2", src=os.path.join(out, nm + ".png"),
                            dst="static/%s.png" % nm, size=sz, anchor=anchor, scale=3, filt="nearest", place=place,
                            layer=layer, note=note + ". README strzal_v2.", src_group="strzal_v2", lang=lang))


# ------------------------------------------------------------------ 6. okrzyki nad maszyną
SHOUT_LAYER_NOTE = ("Warstwa: nad panelem i animacjami pól, pod napisem Wielkiego Strzału; jeden okrzyk naraz, start 0,05 s "
                    "po rozpoczęciu pokazu linii. Skala ×2 NEAREST.")


def load_shouts():
    meta = json.load(open(os.path.join(SRC, "okrzyki", "tasmy.json"), encoding="utf-8"))
    for key, m in meta.items():
        lang = m["lang"]
        kind = m.get("kind", "line")     # line (poziomy 1–4) / streak („SERIA!”) / mult (pieczęć „×N”, bez języka) – 17.12.2026
        if kind == "mult":
            name = "shout_mult_%d" % m["value"]
            aid = "reel_shout_mult_%d" % m["value"]
        elif kind == "streak":
            name = "shout_streak"
            aid = "reel_shout_streak_%s" % lang
        else:
            name = "shout_%d_%s" % (m["level"], m["resource"])
            aid = "reel_shout_%d_%s_%s" % (m["level"], m["resource"], lang)
        tres = "reels_shouts_%s.tres" % (lang or "mult")
        sub = lang or "mult"
        fr = [m["frame_w"], m["frame_h"]]
        fname = os.path.basename(m["file"])
        place = {"space": "panel", "pos": m["panel_anchor"], "screen": m["screen_anchor"],
                 "wide_rule": "x = min(1660, 1908 − połowa szerokości napisu na ekranie)"}
        extra = {"level": m["level"], "resource": m["resource"], "text": m["text"], "exit_frame": m["exit_frame"],
                 "static_frame": m["static_frame"], "text_w_px": m["text_w_px"]}
        for k in ("kind", "value", "hit2_frame", "stamp_at", "amount_at", "plate_w_px", "badge_w_px", "letter_frames"):
            if k in m and not (k == "kind" and m[k] == "line"):
                extra[k] = m[k]
        note = ("Okrzyk „%s” (poziom %d, %s): wejście + trwanie + zniknięcie w jednej taśmie, bez pętli; uderzenie (dźwięk) "
                "na hit_frame, znikanie od klatki %d. %s „Ogranicz ruch”: obraz statyczny tego samego rozmiaru i zaczepienia "
                "przez czas taśmy, zanik 0,1 s. README okrzyki." % (m["text"], m["level"], m["resource"], m["exit_frame"],
                                                                   SHOUT_LAYER_NOTE))
        if kind == "mult":
            note = ("Pieczęć licznika „%s” (eskalacja okrzyków, bez języka): wbijana w stamp_at okrzyku poziomu 4 albo serii; "
                    "uderzenie na hit_frame, zgniecenie od klatki %d. README okrzyki, sekcja Eskalacja." % (m["text"], m["exit_frame"]))
        elif kind == "streak":
            note = ("Okrzyk serii „%s” (kilka wygranych spinów pod rząd): łańcuchy dopinane po ogniwie, licznik = reel_shout_mult_<N> "
                    "w stamp_at; zgniecenie od klatki %d. README okrzyki, sekcja Eskalacja." % (m["text"], m["exit_frame"]))
        elif m["level"] == 4:
            note += (" Poziom 4: hit_frame = uderzenie tabliczki, hit2_frame = wbicie ostatniej litery (biała klatka, rozbłysk, "
                     "echo, wstrząs w taśmie); stamp_at = pieczęć ×N, amount_at = kwota (glify reel_plaque_glyphs).")
        add(aid, name, "reels_shouts", tres,
            os.path.join(SRC, "okrzyki", m["file"]), "%s/%s" % (sub, fname), fr,
            grid_regions(fr, m["grid"], m["frames"]), [1] * m["frames"], m["fps"], bool(m["loop"]), m["hit_frame"],
            list(m["anchor_in_frame"]), int(m["scale"]), "nearest", place, "shout", note, "okrzyki",
            gore="full" if m["resource"] == "blood" else "none", lang=lang, extra=extra)
        STATICS.append(dict(aid=aid + "_static", group="reels_shouts", src=os.path.join(SRC, "okrzyki", m["static"]),
                            dst="static/%s/%s" % (sub, fname), size=fr, anchor=list(m["anchor_in_frame"]),
                            scale=int(m["scale"]), filt="nearest", place=place, layer="shout",
                            note="Okrzyk „%s” – wersja „ogranicz ruch” (= klatka %d taśmy). README okrzyki." % (
                                m["text"], m["static_frame"]), src_group="okrzyki", lang=lang,
                            extra={"level": m["level"], "resource": m["resource"]}))


# ------------------------------------------------------------------ 7. wygrana z bonusu na środku ekranu (nagroda/)
PRIZE_GORE = ("blood", "jackpot")


def load_prize():
    """Taśmy rysuje nagroda/gen.py prosto do assets/anim/reels_prize/; tu tylko .tres i wpisy (meta: nagroda/out/meta.json).
    .tres: reels_prize.tres (wspólne: promienie, korona, pergamin), reels_prize_<rodzaj>.tres (uderzenie + ikona),
    reels_prize_<rodzaj>_{pl,en}.tres (napis), reels_prize_tag_{pl,en}.tres („TRÓJKA!”)."""
    meta = json.load(open(os.path.join(SRC, "nagroda", "out", "meta.json"), encoding="utf-8"))
    out = os.path.join(REPO, "assets", "anim", "reels_prize")
    tail = " Oś czasu, zaczepy i „ogranicz ruch”: README nagroda. Skala ×%d NEAREST."
    for key, m in meta.items():
        if key.startswith("_"):
            continue
        toks = key.split("_")
        lang = m.get("lang")
        if toks[0] in ("rays", "ring", "plate"):
            tres, anim = "reels_prize.tres", key
        elif toks[0] in ("impact", "icon"):
            kind = toks[1]
            tres = "reels_prize_%s.tres" % kind
            anim = "impact" if toks[0] == "impact" else "icon_" + toks[2]
        elif toks[0] == "tag":
            tres, anim = "reels_prize_tag_%s.tres" % lang, "tag_" + toks[2]
        else:   # title_<rodzaj>_<faza>_<lang>
            tres, anim = "reels_prize_%s_%s.tres" % (toks[1], lang), "title_" + toks[2]
        n = m["frames"]
        regs = grid_regions(m["frame"], m["grid"], n)
        extra = {k: v for k, v in m.items() if k in ("next",)}
        if toks[0] == "title":
            extra["number_center"] = meta["_anchors"]["number_center"]["%s_%s" % (toks[1], lang)]
        gore = "full" if (len(toks) > 1 and toks[1] in PRIZE_GORE and toks[0] in ("icon", "title")) else "none"
        add("reel_prize_" + key, anim, "reels_prize", tres, os.path.join(out, m["file"]), m["file"], m["frame"], regs,
            m["durations"], m["fps"], m["loop"], m["hit_frame"], m["anchor"], m["display_scale"], "nearest",
            {"space": "screen", "pos": m["pos"]}, m["layer"], m["desc"] + "." + tail % m["display_scale"], "nagroda",
            gore=gore, lang=lang, extra=extra)
        if key in ("ring_jackpot_in", "plate_schematic_in"):    # wyjście = ta sama taśma od tyłu
            k2 = key.replace("_in", "_out")
            add("reel_prize_" + k2, k2, "reels_prize", tres, os.path.join(out, m["file"]), m["file"], m["frame"],
                list(reversed(regs)), m["durations"], m["fps"], False, None, m["anchor"], m["display_scale"], "nearest",
                {"space": "screen", "pos": m["pos"]}, m["layer"], "wyjście: %s od tyłu." % key + tail % m["display_scale"],
                "nagroda")

# ------------------------------------------------------------------ 7b. nagroda v2 – ilustracje (nagroda/gen_v2.py)
PRIZE_V2_GORE = ("blood", "jackpot")


def load_prize_v2():
    """Taśmy v2 rysuje nagroda/gen_v2.py prosto do assets/anim/reels_prize_v2/ (klatki przycięte w atlas, regiony
    z margin; filter linear). Wpisy reel_prize_v2_<klucz>. .tres: reels_prize_v2.tres (promienie),
    reels_prize_v2_<rodzaj>.tres (uderzenie, wejście, [rozwinięcie], pętla, wyjście, lot, przybycie),
    reels_prize_v2_ink_<maszyna>.tres (nakładki tuszu schematu). Obrazy *_static – bez SpriteFrames."""
    meta = json.load(open(os.path.join(SRC, "nagroda", "out_v2", "meta.json"), encoding="utf-8"))
    out = os.path.join(REPO, "assets", "anim", "reels_prize_v2")
    tail = " Oś czasu, zaczepy, lot i „ogranicz ruch”: README nagroda (v2). Ilustracja ×%s LINEAR, 21 tokenów, alfa 0/255 (gen_v2 v3)."
    for key, m in meta.items():
        if key.startswith("_"):
            continue
        toks = key.split("_")
        place = {"space": "screen", "pos": m["pos"]} if isinstance(m["pos"], list) else {"space": "panel", "pos": m["pos"]}
        if m.get("still"):
            STATICS.append(dict(aid="reel_prize_v2_" + key, group="reels_prize_v2", src=os.path.join(out, m["file"]),
                                dst=m["file"], size=m["frame"], anchor=m["anchor"], scale=m["display_scale"],
                                filt="linear", place=place, layer=m["layer"], note=m["desc"] + "." + tail % m["display_scale"],
                                src_group="nagroda_v2", lang=None))
            continue
        if toks[0] == "rays":
            tres, anim = "reels_prize_v2.tres", key
        elif toks[0] == "ink":
            mach = key[len("ink_"):key.rindex("_")]
            tres, anim = "reels_prize_v2_ink_%s.tres" % mach, "ink_" + toks[-1]
        else:
            kind = toks[1]
            tres = "reels_prize_v2_%s.tres" % kind
            anim = toks[0] if toks[0] in ("impact", "fly", "arrive") else "icon_" + toks[2]
        regs = [(tuple(r), tuple(mg) if mg else None) for r, mg in m["regions"]]
        extra = {k: v for k, v in m.items() if k in ("next", "events", "fly_to", "schematic", "sync")}
        gore = "full" if (len(toks) > 1 and toks[1] in PRIZE_V2_GORE and toks[0] == "icon") else "none"
        add("reel_prize_v2_" + key, anim, "reels_prize_v2", tres, os.path.join(out, m["file"]), m["file"], m["frame"],
            regs, m["durations"], m["fps"], m["loop"], m["hit_frame"], m["anchor"], m["display_scale"], "linear",
            place, m["layer"], m["desc"] + "." + tail % m["display_scale"], "nagroda_v2", gore=gore, extra=extra)


# ------------------------------------------------------------------ 8. tabliczka wygranej na maszynie bonusowej (tabliczka/)
def load_plaque():
    """Taśmy rysuje tabliczka/gen.py prosto do assets/anim/reels_plaque/; tu .tres i wpisy (meta: tabliczka/out/meta.json).
    .tres: reels_plaque.tres (tabliczki we/pętla/wy, błyski, iskra glifu), reels_plaque_{pl,en}.tres (tytuły).
    Arkusz glifów glyphs.png – obraz statyczny (AtlasTexture w kodzie, mapa glifów w polu "glyphs" wpisu)."""
    meta = json.load(open(os.path.join(SRC, "tabliczka", "out", "meta.json"), encoding="utf-8"))
    out = os.path.join(REPO, "assets", "anim", "reels_plaque")
    tail = " Zaczepy, prostokąty tekstu i oś czasu: README tabliczka. Skala ×2 NEAREST."
    for key, m in meta.items():
        if key.startswith("_"):
            continue
        lang = m.get("lang")
        tres = "reels_plaque_%s.tres" % lang if lang else "reels_plaque.tres"
        anim = key[:-3] if lang else key
        extra = {k: v for k, v in m.items() if k in ("next", "plate_offset", "text_rects", "chain_anchors", "plate_rect",
                                                    "text_from", "text_hide", "ink_w")}
        add("reel_plaque_" + key, anim, "reels_plaque", tres, os.path.join(out, m["file"]), m["file"], m["frame"],
            grid_regions(m["frame"], m["grid"], m["frames"]), m["durations"], m["fps"], m["loop"], m["hit_frame"],
            m["anchor"], m["display_scale"], "nearest", m["pos"], m["layer"], m["desc"] + "." + tail, "tabliczka",
            gore="none", lang=lang, extra=extra)
    g = meta["_glyphs"]
    STATICS.append(dict(aid="reel_plaque_glyphs", group="reels_plaque", src=os.path.join(out, g["file"]),
                        dst=g["file"], size=None, anchor=[0, 0], scale=g["display_scale"], filt="nearest",
                        place={"space": "plaque", "pos": "prostokąt line/title (+ plate_offset)"}, layer="plaque_text",
                        note="arkusz glifów: komórki %dx%d lp, wiersze %s, linia bazowa y=%d w komórce; glif rysować w "
                             "(pen_x - 1, baseline - %d), przesuwać pióro o advance. README tabliczka."
                             % (g["cell"][0], g["cell"][1], "/".join(g["rows"]), g["baseline"], g["baseline"]),
                        src_group="tabliczka", lang=None,
                        extra={"cell": g["cell"], "baseline": g["baseline"], "rows": g["rows"], "glyphs": g["glyphs"],
                               "space_advance": g["space_advance"]}))


# ------------------------------------------------------------------ 9. papirusy wyboru roli Ocalonego (papirusy/)
def load_scrolls():
    """Taśmy rysuje papirusy/gen.py prosto do assets/anim/reels_scrolls/ (klatki przycięte w atlas, regiony z margin);
    tu .tres (reels_scrolls.tres) i wpisy reel_scroll_ (meta: papirusy/out/meta.json). hover_out = hover_in od tyłu."""
    meta = json.load(open(os.path.join(SRC, "papirusy", "out", "meta.json"), encoding="utf-8"))
    out = os.path.join(REPO, "assets", "anim", "reels_scrolls")
    lay = meta["_layout"]
    tail = " Prostokąty treści, zaczep, oś czasu i „ogranicz ruch”: README papirusy. Skala ×2 NEAREST."
    place = {"space": "screen", "pos": "środek górnej krawędzi płótna; zalecane x %s, y %d" % (
        lay["screen"]["centers_x"], lay["screen"]["top_y"])}
    common = {"rects": lay["rects"], "seal_center": lay["seal_center"], "illustration_ids": lay["illustration_ids"],
              "text_colors": lay["text_colors"]}
    for k in ("stretch_y", "stretch_band", "full_len", "par_y0"):   # wydłużenie papirusu (ReelScroll.set_extra_lp)
        if k in lay:
            common[k] = lay[k]
    for key, m in meta.items():
        if key.startswith("_"):
            continue
        regs = [(tuple(r), tuple(mg)) for r, mg in m["regions"]]
        extra = dict(common, content_offset=m["content_offset"], content_clip=m["content_clip"])
        for k in ("next", "over", "roll_len", "split_y"):
            if k in m:
                extra[k] = m[k]
        add("reel_scroll_" + key[len("scroll_"):], key, "reels_scrolls", "reels_scrolls.tres", os.path.join(out, m["file"]),
            m["file"], m["frame"], regs, m["durations"], m["fps"], m["loop"], m["hit_frame"], m["anchor"],
            m["display_scale"], "nearest", place, m["layer"], m["desc"] + "." + tail, "papirusy", extra=extra)
        if key == "scroll_hover_in":
            ex2 = dict(common, content_offset=list(reversed(m["content_offset"])),
                       content_clip=list(reversed(m["content_clip"])), next="scroll_loop")
            if "roll_len" in m:
                ex2["roll_len"] = list(reversed(m["roll_len"]))
            add("reel_scroll_hover_out", "scroll_hover_out", "reels_scrolls", "reels_scrolls.tres",
                os.path.join(out, m["file"]), m["file"], m["frame"], list(reversed(regs)), m["durations"], m["fps"],
                False, None, m["anchor"], m["display_scale"], "nearest", place, m["layer"],
                "zjechanie kursora: scroll_hover_in od tyłu, potem scroll_loop." + tail, "papirusy", extra=ex2)


# ------------------------------------------------------------------ zapis
def png_size(path):
    with open(path, "rb") as fh:
        head = fh.read(24)
    return int.from_bytes(head[16:20], "big"), int.from_bytes(head[20:24], "big")


def _src(path):
    """Taśmy PNG nie leżą w art/ (są w assets/anim); po ponownym wygenerowaniu albo z BT_BONUS_TAPES=<katalog szkicu>."""
    root = os.environ.get("BT_BONUS_TAPES")
    return os.path.join(root, os.path.relpath(path, SRC)) if root else path


def copy_files():
    only = next((a.split("=", 1)[1].split(",") for a in sys.argv if a.startswith("--groups=")), None)
    for t in TAPES:
        dst = os.path.join(REPO, "assets", "anim", t.file_group, t.dst_file)
        if t.file_group != t.group:             # cudza taśma (np. banner_hit v1) – tylko odwołanie
            if not os.path.exists(dst):
                sys.exit("brak współdzielonej taśmy %s" % dst)
            continue
        if only and t.group not in only:
            continue
        t.src_file = _src(t.src_file)
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        if os.path.exists(t.src_file) and t.src_file.endswith(os.path.basename(t.dst_file)):
            if not (os.path.exists(dst) and os.path.samefile(t.src_file, dst)):
                shutil.copy2(t.src_file, dst)
        elif not os.path.exists(dst):
            sys.exit("brak taśmy %s (ani w źródle, ani w assets) – uruchom generator grupy %s" % (t.dst_file, t.src_group))
    for s in STATICS:
        if only and s["group"] not in only:
            continue
        s["src"] = _src(s["src"])
        dst = os.path.join(REPO, "assets", "anim", s["group"], s["dst"])
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        if os.path.exists(s["src"]) and not (os.path.exists(dst) and os.path.samefile(s["src"], dst)):
            shutil.copy2(s["src"], dst)
        elif not os.path.exists(dst):
            sys.exit("brak obrazu %s" % s["dst"])


def write_tres():
    by = {}
    for t in TAPES:
        by.setdefault((t.group, t.tres), []).append(t)
    for (group, tres), tapes in sorted(by.items()):
        files = sorted({"%s/%s" % (t.file_group, t.dst_file) for t in tapes})
        ext = {f: i + 1 for i, f in enumerate(files)}
        sub, anims, seen = [], [], {}
        for t in sorted(tapes, key=lambda x: x.anim):
            frs = []
            for (reg, mar), d in zip(t.regions, t.durations):
                fk = "%s/%s" % (t.file_group, t.dst_file)
                key = (fk, tuple(reg), tuple(mar) if mar else None)
                if key not in seen:
                    seen[key] = len(seen) + 1
                    txt = ('[sub_resource type="AtlasTexture" id="AtlasTexture_%d"]\natlas = ExtResource("%d")\n'
                           'region = Rect2(%d, %d, %d, %d)\n' % (seen[key], ext[fk], *reg))
                    if mar:
                        txt += "margin = Rect2(%d, %d, %d, %d)\n" % tuple(mar)
                    txt += "filter_clip = true\n"
                    sub.append(txt)
                frs.append('{\n"duration": %s,\n"texture": SubResource("AtlasTexture_%d")\n}' % (float(d), seen[key]))
            anims.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %s\n}'
                         % (", ".join(frs), "true" if t.loop else "false", t.anim, float(t.fps)))
        head = '[gd_resource type="SpriteFrames" load_steps=%d format=3]\n\n' % (len(files) + len(seen) + 1)
        exts = "".join('[ext_resource type="Texture2D" path="res://assets/anim/%s" id="%d"]\n' % (f, ext[f]) for f in files)
        out = head + exts + "\n" + "\n".join(sub) + "\n[resource]\nanimations = [%s]\n" % ", ".join(anims)
        with open(os.path.join(REPO, "assets", "anim", group, tres), "w", encoding="utf-8") as fh:
            fh.write(out)


def memory():
    """MB nieskompresowanej tekstury (szer×wys×4) per .tres i grupa; tekstura liczona raz na .tres."""
    by = {}
    for t in TAPES:
        p = os.path.join(REPO, "assets", "anim", t.file_group, t.dst_file)
        w, h = png_size(p)
        by.setdefault((t.group, t.tres), {})[p] = w * h * 4 / 1048576.0
    stat = {}
    for s in STATICS:
        w, h = png_size(os.path.join(REPO, "assets", "anim", s["group"], s["dst"]))
        stat.setdefault(s["group"], 0.0)
        stat[s["group"]] += w * h * 4 / 1048576.0
    return by, stat


def entries():
    out = []
    for t in TAPES:
        e = {
            "id": t.aid,
            "file": "assets/anim/%s/%s" % (t.file_group, t.dst_file),
            "category": "Animacje",
            "size": list(t.size),
            "anchor": list(t.anchor),
            "scale": 1,
            "display_scale": t.display_scale,
            "filter": t.filt,
            "frames": len(t.durations),
            "fps": t.fps,
            "loop": t.loop,
            "durations": list(t.durations),
            "hit_frame": t.hit_frame,
            "gore": t.gore,
            "spriteframes": "assets/anim/%s/%s" % (t.group, t.tres),
            "animations": [t.anim],
            "place": t.place,
            "layer": t.layer,
        }
        if t.lang:
            e["lang"] = t.lang
        for k, v in (t.extra or {}).items():
            e[k] = v
        e.update({"status": "placeholder",
                  "source": "v3: szkic %s (animacje rysowane kodem); generator i kontrakt: " % SRC_DATE.get(
                      t.src_group, "bonusu / Wielkiego Strzału 16.12.2026") + SRC_NOTE % SRC_DIR.get(t.src_group, t.src_group),
                  "note": t.note})
        out.append(e)
    for s in STATICS:
        size = s["size"] or list(png_size(os.path.join(REPO, "assets", "anim", s["group"], s["dst"])))
        e = {"id": s["aid"], "file": "assets/anim/%s/%s" % (s["group"], s["dst"]), "category": "Animacje",
             "size": list(size), "anchor": s["anchor"], "scale": 1, "display_scale": s["scale"],
             "filter": s["filt"], "frames": 1, "place": s["place"], "layer": s["layer"]}
        if s["lang"]:
            e["lang"] = s["lang"]
        for k, v in (s.get("extra") or {}).items():
            e[k] = v
        e.update({"status": "placeholder",
                  "source": "v3: szkic %s; " % SRC_DATE.get(s["src_group"], "16.12.2026") + SRC_NOTE % SRC_DIR.get(s["src_group"], s["src_group"]),
                  "note": s["note"]})
        out.append(e)
    return out


def _dump_entry(e):
    """Wpis w stylu pliku: indent 2, zagnieżdżony o 4 spacje (jak wpisy pisane wcześniej tym skryptem)."""
    return json.dumps(e, ensure_ascii=False, indent=2).replace("\n", "\n    ")


def merge_assets(new):
    """Scalanie na tekście: cudze wpisy zostają bajt w bajt; wpisy z PREFIXES – wymiana tylko zmienionych,
    usunięcie nieistniejących, nowe za ostatnim wpisem tej samej grupy (prefiksu)."""
    raw = open(ASSETS, encoding="utf-8").read()
    json.loads(raw)
    start = raw.index("[", raw.index('"assets"')) + 1
    dec = json.JSONDecoder()
    spans = []      # (początek, koniec, obiekt)
    pos = start
    while True:
        while raw[pos] in " \t\r\n,":
            pos += 1
        if raw[pos] == "]":
            end_arr = pos
            break
        obj, end = dec.raw_decode(raw, pos)
        spans.append((pos, end, obj))
        pos = end
    newmap = {e["id"]: e for e in new}
    if len(newmap) != len(new):
        sys.exit("zdublowane id w nowych wpisach")
    pieces = []     # [id, tekst]
    for a, b, obj in spans:
        aid = str(obj.get("id", ""))
        if aid.startswith(PREFIXES):
            if aid not in newmap:
                continue                                    # wpis, którego skrypt już nie tworzy
            txt = raw[a:b] if obj == newmap[aid] else _dump_entry(newmap[aid])
            pieces.append([aid, txt])
        else:
            pieces.append([aid, raw[a:b]])
    have = {p[0] for p in pieces}
    if len(have) != len(pieces):
        sys.exit("zdublowane id w data/assets.json")

    def group_of(aid):
        return max((p for p in PREFIXES if aid.startswith(p)), key=len, default="")

    for e in new:
        if e["id"] in have:
            continue
        g = group_of(e["id"])
        idx = [i for i, p in enumerate(pieces) if group_of(p[0]) == g] or \
              [i for i, p in enumerate(pieces) if p[0].startswith(PREFIXES)] or [len(pieces) - 1]
        pieces.insert(idx[-1] + 1, [e["id"], _dump_entry(e)])
        have.add(e["id"])
    body = ",\n    ".join(p[1] for p in pieces)
    out = raw[:start] + "\n    " + body + "\n  " + raw[end_arr:]
    doc = json.loads(out)
    ids = [a.get("id") for a in doc["assets"]]
    if len(ids) != len(set(ids)):
        sys.exit("zdublowane id po scaleniu")
    with open(ASSETS, "w", encoding="utf-8") as fh:
        fh.write(out)
    return len(new), len(ids)


UNUSED = ("reel_bigshot_coin_spin", "reel_bigshot_glint", "reel_bonus_win_jackpot_coins", "reel_bonus_win_jackpot_big_coins")


def main():
    global PREFIXES, FRAGMENT
    if "--only-plaque" in sys.argv:      # tylko tabliczka: .tres i wpisy reel_plaque_ (reszta bez zmian)
        PREFIXES = ("reel_plaque_",)
        FRAGMENT = os.path.join(SRC, "tabliczka", "out", "_assets_fragment.json")
        load_plaque()
    elif "--only-scrolls" in sys.argv:   # tylko papirusy: .tres i wpisy reel_scroll_ (reszta bez zmian)
        PREFIXES = ("reel_scroll_",)
        FRAGMENT = os.path.join(SRC, "papirusy", "out", "_assets_fragment.json")
        load_scrolls()
    elif "--only-banner" in sys.argv:   # tylko komunikat: v3 (kod gry) + v4 (kartusz) + v5 (cut-in) + v6 (karta); reszta bez zmian
        PREFIXES = ("reel_banner_",)
        FRAGMENT = os.path.join(SRC, "komunikat", "v5", "_assets_fragment.json")
        load_banner()
        load_banner_v4()
        load_banner_v5()
        load_banner_v6()
    elif "--only-prize" in sys.argv:     # tylko nagroda: v1 (piksel) + v2 (ilustracje); reszta bez zmian
        PREFIXES = ("reel_prize_",)
        FRAGMENT = os.path.join(SRC, "nagroda", "out_v2", "_assets_fragment.json")
        load_prize()
        load_prize_v2()
    elif "--only-winfx" in sys.argv:     # tylko wygrane v2: wpisy reel_winfx_ (PNG już w assets – bez .tres)
        PREFIXES = ("reel_winfx_",)
        FRAGMENT = os.path.join(SRC, "wygrane_v2", "_assets_fragment.json")
        load_winfx()
    elif "--only-shouts" in sys.argv:    # tylko okrzyki: .tres i wpisy reel_shout_ (PNG już w assets – bez kopiowania)
        PREFIXES = ("reel_shout_",)
        FRAGMENT = os.path.join(SRC, "okrzyki", "_assets_fragment.json")
        load_shouts()
    else:
        load_all()
    finish()


def load_all():
    load_symbols()
    load_morph()
    load_banner()
    load_banner_v4()
    load_banner_v5()
    load_banner_v6()
    load_bigshot()
    load_bigshot2()
    load_shouts()
    load_prize()
    load_prize_v2()
    load_plaque()
    load_scrolls()
    load_winfx()


def finish():
    copy_files()
    write_tres()
    new = entries()
    for e in new:   # 17.12.2026: monety usunięte z UI – pliki zostają
        if e.get("id") in UNUSED:
            e["note"] = "NIEUŻYWANE (monety usunięte z UI 17.12.2026; plik zostaje). " + e.get("note", "")
    with open(FRAGMENT, "w", encoding="utf-8") as fh:
        json.dump(new, fh, ensure_ascii=False, indent=2)
        fh.write("\n")
    print("%d taśm, %d obrazów statycznych, %d wpisów -> %s" % (len(TAPES), len(STATICS), len(new), os.path.relpath(FRAGMENT, REPO)))
    if "--memory" in sys.argv:
        by, stat = memory()
        groups = {}
        for (g, tres), files in sorted(by.items()):
            mb = sum(files.values())
            groups[g] = groups.get(g, 0.0) + mb
            print("  %-14s %-26s %6.1f MB  (%d tekstur)" % (g, tres, mb, len(files)))
        for g, mb in stat.items():
            groups[g] = groups.get(g, 0.0) + mb
            print("  %-14s %-26s %6.1f MB" % (g, "static/*.png", mb))
        for g, mb in sorted(groups.items()):
            print("  RAZEM %-14s %6.1f MB" % (g, mb))
    if "--assets" in sys.argv:
        merge_assets(new)
        print("data/assets.json: scalone")


if __name__ == "__main__":
    main()
