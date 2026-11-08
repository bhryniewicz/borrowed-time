"""Generator Theme HD: siatki 9-patchy (art/src/theme_9p_*.json) → PNG (assets/theme/9p_*.png),
fonty (assets/fonts/silkscreen.tres, pixelify.tres) i assets/theme/main_theme.tres.

Kolory WYŁĄCZNIE z art/palette.json (generowany z tokens.json przez tools/sync_palette.py) –
w .tres trafiają dokładne wartości tokenów. Nie edytuj wygenerowanych plików ręcznie: zmień ten skrypt.

ROBOCZE (D53): rozmiary 9-patchy. Ramka 4 px `ink` + wewnętrzna ramka 3 px + środek 4 px,
twardy cień 6 px `ink` wtopiony w teksturę (prawo-dół, `expand_margin` 6) – patrz docs/grafika/typografia.md
i docs/grafika/01_przeniesienie_do_godota.md §3.

Użycie: python3 art/theme/gen_theme.py
"""
from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PAL = json.loads((ROOT / "art/palette.json").read_text(encoding="utf-8"))["colors"]
SH = 6  # twardy cień (shadow-hard-lg)


# ---------------------------------------------------------------- siatki 9-patchy
def boxed(w: int, h: int, layers: list, center: str, shadow, bevel_top=None, bevel_bottom=None) -> list:
    """layers: [(token, grubość), …] od zewnątrz; bevel_*: (token, grubość) pas pod obramowaniem.
    shadow: False / True (SH = 6 px) / liczba px twardego cienia `ink` (prawo-dół)."""
    sh = SH if shadow is True else int(shadow or 0)
    W, H = (w + sh, h + sh)
    g = [[None] * W for _ in range(H)]
    for y in range(h):
        for x in range(w):
            g[y][x] = center
    d = 0
    outer = sum(t for _, t in layers)
    for tok, t in layers:
        for y in range(h):
            for x in range(w):
                if min(x, y, w - 1 - x, h - 1 - y) < d + t and min(x, y, w - 1 - x, h - 1 - y) >= d:
                    g[y][x] = tok
        d += t
    if bevel_top:
        tok, t = bevel_top
        for y in range(outer, outer + t):
            for x in range(outer, w - outer):
                g[y][x] = tok
    if bevel_bottom:
        tok, t = bevel_bottom
        for y in range(h - outer - t, h - outer):
            for x in range(outer, w - outer):
                g[y][x] = tok
    if sh:
        for y in range(sh, H):
            for x in range(sh, W):
                if g[y][x] is None:
                    g[y][x] = "ink"
    return g


def pipe(horizontal: bool) -> list:
    """Rura ramy (makieta .cl-pipe, border-box): 10 px = ink 3, blik flesh 3, flesh-dark 1, ink 3; końce ink 3."""
    n, L = 10, 8
    g = []
    for y in range(n if horizontal else L):
        row = []
        for x in range(L if horizontal else n):
            a, b = (y, x) if horizontal else (x, y)  # a – w poprzek rury, b – wzdłuż
            if a < 3 or a >= n - 3 or b < 3 or b >= L - 3:
                row.append("ink")
            elif a < 6:
                row.append("flesh")
            else:
                row.append("flesh-dark")
        g.append(row)
    return g


def stripes() -> list:
    # Q-039 (D57): wzór makiety ScreenCellar `.cl-hg.paused` – repeating-linear-gradient(45deg, void 0 18px,
    # pause-stripe 18px 36px): paski równej grubości ~18 px w poprzek. Kafel 50×50 bezszwowy: (x+y) mod 50 < 25
    # → void, reszta pause-stripe (okres w poprzek 50/√2 ≈ 35 px ≈ 36 px makiety). Było 24×24, 18/6 (M0).
    return [["void" if (x + y) % 50 < 25 else "pause-stripe" for x in range(50)] for y in range(50)]


def checker() -> list:  # 2×2: void / przezroczyste
    return [["void", None], [None, "void"]]


def fill(w, h, tok, top=None, bottom=None):
    g = [[tok] * w for _ in range(h)]
    if top:
        for y in range(top[1]):
            g[y] = [top[0]] * w
    if bottom:
        for y in range(h - bottom[1], h):
            g[y] = [bottom[0]] * w
    return g


# Uwaga: przy cieniu lewy i górny margines ≥ SH (6) – przezroczysty róg cienia musi leżeć w nierozciąganym rogu.
# id → (siatka, marginesy NinePatch (l, t, r, b), expand (r, b), opis)
INK4 = [("ink", 4)]
NINE = {
    "panel": (boxed(18, 18, INK4 + [("panel", 3)], "void-2", True), (7, 7, 13, 13), (SH, SH),
              "PanelContainer: ink 4, ramka panel 3, środek void-2, cień 6"),
    "panel_permanent": (boxed(18, 18, INK4 + [("scab", 3)], "void-2", True), (7, 7, 13, 13), (SH, SH),
                        "PanelPermanent: ramka scab"),
    "panel_dark": (boxed(12, 12, INK4, "void", False), (4, 4, 4, 4), (0, 0), "PanelDark: ink 4, środek void"),
    "plaque": (boxed(20, 20, INK4 + [("scab", 4)], "void", True), (8, 8, 14, 14), (SH, SH),
               "Tablica stanu: ink 4, scab 4, środek void, cień 6"),
    "frame": (boxed(20, 20, INK4, "panel", True, ("ash-light", 4), ("void-2", 4)), (6, 8, 10, 14), (SH, SH),
              "Rama pola gry (.cl-frame): ink 4, blik ash-light 4 u góry, void-2 4 u dołu, środek panel, cień 6"),
    "frame_alarm": (boxed(20, 20, [("alarm", 4)], "panel", True, ("ash-light", 4), ("void-2", 4)), (6, 8, 10, 14),
                    (SH, SH), "Rama pola gry w alarmie (.cl--alarm .cl-frame): krawędź alarm 4"),
    "pipe_h": (pipe(True), (3, 3, 3, 3), (0, 0), "Rura pozioma ramy (.cl-pipe--h): 10 px"),
    "pipe_v": (pipe(False), (3, 3, 3, 3), (0, 0), "Rura pionowa ramy (.cl-pipe--v): 10 px"),
    "hud_head": (fill(4, 12, "panel", top=("ash-light", 4), bottom=("ink", 4)), (0, 4, 0, 4), (0, 0),
                 "Klepsydra + KILLS w panelu (.cl-hg/.cl-cap): panel, blik ash-light 4, dół ink 4"),
    "section_void": (fill(4, 8, "void", bottom=("ink", 4)), (0, 0, 0, 4), (0, 0),
                     "Sekcja panelu (.cl-cur/.cl-res): void, dół ink 4"),
    "section_dark": (fill(4, 8, "void-2", bottom=("ink", 4)), (0, 0, 0, 4), (0, 0),
                     "Sekcja panelu (.cl-eye): void-2, dół ink 4"),
    "tile": (boxed(10, 10, [("ink", 3)], "void-2", False), (3, 3, 3, 3), (0, 0), "Kafel zasobu (.cl-res>div)"),
    "tile_scab": (boxed(12, 12, [("ink", 3), ("scab", 2)], "void-2", False), (5, 5, 5, 5), (0, 0),
                  "Kafel Krwi / trwały (.cl-wal--blood, .perm): ramka scab 2"),
    "tile_ash": (boxed(12, 12, [("ink", 3), ("ash-light", 2)], "void-2", False), (5, 5, 5, 5), (0, 0),
                 "Kafel Dusz (.cl-wal--souls): ramka ash-light 2"),
    "tab": (boxed(12, 12, [("ink", 3), ("panel", 3)], "void", 3), (6, 6, 9, 9), (3, 3),
            "Zakładka panelu (.cl-tab): void, ink 3, ramka panel 3, cień 3"),
    "tab_active": (boxed(12, 12, [("ink", 3), ("blood", 3)], "panel", 3), (6, 6, 9, 9), (3, 3),
                   "Zakładka aktywna (.cl-tab.on): panel, ramka blood 3"),
    "meter_thin": (boxed(6, 6, [("ink", 2)], "void", False), (2, 2, 2, 2), (0, 0),
                   "Cienki pasek (.cl-cap .bar, .cl-streak): ink 2, tło void"),
    "speech": (boxed(12, 12, INK4, "bone", 4), (4, 4, 8, 8), (4, 4), "Dymek demona (.cl-speech): bone, ink 4, cień 4"),
    "avatar": (boxed(14, 14, INK4 + [("scab", 3)], "void", 4), (7, 7, 11, 11), (4, 4),
               "Awatar demona (.vD .cl-demon): void, ink 4, ramka scab 3, cień 4"),
    "last_chance": (boxed(20, 20, INK4, "alarm", True, None, ("blood", 4)), (6, 6, 10, 14), (SH, SH),
                    "LastChanceButton: alarm, dół blood 4, cień 6"),
    "last_chance_dim": (boxed(20, 20, INK4, "blood", True, None, ("scab", 4)), (6, 6, 10, 14), (SH, SH),
                        "LastChanceButton dim/disabled: blood, dół scab 4"),
    "button_primary": (boxed(20, 20, INK4, "blood", True, ("alarm", 4), ("scab", 4)), (6, 8, 10, 14), (SH, SH),
                       "Button: ink 4, blik alarm 4 / scab 4, środek blood, cień 6"),
    "button_primary_hover": (boxed(20, 20, INK4, "alarm", True, None, ("scab", 4)), (6, 8, 10, 14), (SH, SH),
                             "Button hover: środek alarm"),
    "button_primary_pressed": (boxed(12, 12, INK4, "scab", False), (4, 4, 4, 4), (0, 0),
                               "Button pressed: scab, bez cienia"),
    "button_secondary": (boxed(20, 20, INK4, "panel", True, ("ash-light", 4)), (6, 8, 10, 10), (SH, SH),
                         "ButtonSecondary: środek panel, blik ash-light 4, cień 6"),
    "button_secondary_hover": (boxed(20, 20, INK4 + [("bone", 2)], "panel", True, ("ash-light", 2)), (6, 8, 12, 12),
                               (SH, SH), "ButtonSecondary hover: ramka bone 2"),
    "button_disabled": (boxed(12, 12, INK4, "void-2", False), (4, 4, 4, 4), (0, 0),
                        "Button disabled: ink 4, środek void-2"),
    "meter": (boxed(10, 10, [("ink", 3)], "void", False), (3, 3, 3, 3), (0, 0), "Meter: ink 3, tło void"),
    "meter_fill_sand": (fill(4, 6, "flesh", top=("bone", 2)), (0, 2, 0, 0), (0, 0), "fill flesh + 2 px bone u góry"),
    "meter_fill_blood": (fill(4, 6, "blood", top=("alarm", 2)), (0, 2, 0, 0), (0, 0), "fill blood + 2 px alarm"),
    "meter_fill_grace": (fill(4, 6, "grace", bottom=("grace-dark", 2)), (0, 0, 0, 2), (0, 0),
                         "fill grace + 2 px grace-dark u dołu"),
    "plaque_bone": (boxed(12, 12, INK4, "bone", 4), (4, 4, 8, 8), (4, 4), "PausedBadge (.ov-badge): bone, ink 4, cień 4"),
    # ---- M2: Piwnica (ściana, posadzka, Maszyny) – CSS makiety ScreenCellar / bundle.css systemu
    "pull": (boxed(10, 10, [("ink", 3)], "bone", 3), (3, 3, 6, 6), (3, 3),
             "Dymek PULL! / etykieta celu (.cl-pull, .cl-tgtlbl): bone, ink 3, cień 3"),
    "wave": (boxed(12, 12, [("ink", 3), ("panel", 2)], "void", 3), (5, 5, 8, 8), (3, 3),
             "Pasek fali NEXT WAVE (.cl-wave) i plakietka wyceny (.cl-val): void, ink 3, ramka panel 2, cień 3"),
    "val_innocent": (boxed(12, 12, [("ink", 3), ("bone", 2)], "void", 3), (5, 5, 8, 8), (3, 3),
                     "Plakietka wyceny Niewinnego (.cl-val.inn): ramka bone 2"),
    "val_special": (boxed(12, 12, [("ink", 3), ("flesh", 2)], "void", 3), (5, 5, 8, 8), (3, 3),
                    "Plakietka wyceny Szczególnego (.cl-val.spc): ramka flesh 2"),
    "meter_thin_dark": (boxed(6, 6, [("ink", 2)], "void-2", False), (2, 2, 2, 2), (0, 0),
                        "Pasek fali (.cl-wave .bar): ink 2, tło void-2"),
    "ring_lock": (boxed(8, 8, [("ink", 2)], "void", False), (2, 2, 2, 2), (0, 0),
                  "Plakietka pustego mocowania RING 40 (.cl-ringlock): void, ink 2"),
    "tag_sin": (boxed(8, 8, [("ash-light", 3)], "void-2", False), (3, 3, 3, 3), (0, 0),
                "Plakietka grzechu bez dopasowania (Tag – w grze): void-2, obrys ash-light 3"),
    "tag_sin_match": (boxed(8, 8, [("alarm", 3)], "blood", False), (3, 3, 3, 3), (0, 0),
                      "Plakietka grzechu z dopasowaniem (Tag sin – w grze): blood, obrys alarm 3"),
    "tag_match": (boxed(8, 8, [("blood", 3)], "void", False), (3, 3, 3, 3), (0, 0),
                  "Tag match SIN MATCH +50% (.bt-tag--match): obrys blood 3, tekst alarm"),
    "mcard_verdict": (boxed(24, 24, INK4 + [("blood", 4)], "void-2", 4), (8, 8, 12, 12), (4, 4),
                      "MachineCard Wyrok: void-2, ink 4, ramka rodziny blood 4, cień 4"),
    "mcard_penance": (boxed(24, 24, INK4 + [("bone-shade", 4)], "void-2", 4), (8, 8, 12, 12), (4, 4),
                      "MachineCard Pokuta: ramka bone-shade 4"),
    "mcard_trial": (boxed(24, 24, INK4 + [("flesh", 4)], "void-2", 4), (8, 8, 12, 12), (4, 4),
                    "MachineCard Próba: ramka flesh 4"),
    "mcard_art": (boxed(10, 10, [("ink", 2), ("panel", 2)], "void", False), (4, 4, 4, 4), (0, 0),
                  "MachineCard pole grafiki (.bt-mcard__art): void, ink 2, frame-neutral 2"),
    "fam_verdict": (boxed(6, 6, [("ink", 2)], "blood", False), (2, 2, 2, 2), (0, 0),
                    "Plakietka rodziny VERDICT · I (.bt-mcard__fam) i kwadracik rodziny: blood, ink 2"),
    "fam_penance": (boxed(6, 6, [("ink", 2)], "bone-shade", False), (2, 2, 2, 2), (0, 0),
                    "Plakietka rodziny PENANCE: bone-shade, ink 2 (tekst void)"),
    "fam_trial": (boxed(6, 6, [("ink", 2)], "flesh", False), (2, 2, 2, 2), (0, 0),
                  "Plakietka rodziny TRIAL: flesh, ink 2 (tekst void)"),
    "pip": (boxed(10, 10, [("panel", 2)], "void", False), (2, 2, 2, 2), (0, 0),
            "Gniazdo (SlotPips) puste: 10×10 void, ramka panel 2"),
    "pip_on": (boxed(10, 10, [("ink", 2)], "bone-shade", False), (2, 2, 2, 2), (0, 0),
               "Gniazdo (SlotPips) zajęte: bone-shade, ink 2"),
    # ---- M3: Koniec życia (ScreenLifeSummary) i Drzewo Blizn (ScreenScarTree) – CSS makiet systemu
    "card_summary": (boxed(28, 28, INK4 + [("scab", 4), ("ink", 4)], "void-2", 8), (12, 12, 20, 20), (8, 8),
                     "Karta podsumowania 1424×880 (.ls-card): void-2, ink 4, scab 4, ink 4, cień 8"),
    "modal_scab": (boxed(24, 24, INK4 + [("scab", 4)], "void-2", 8), (8, 8, 16, 16), (8, 8),
                   "Okno resetu drzewa (.st-modal .box): void-2, ink 4, ramka scab 4, cień 8"),
    "score_scab": (boxed(18, 18, INK4 + [("scab", 4)], "void", False), (8, 8, 8, 8), (0, 0),
                   "Wynik Blizn / saldo (.ls-score, .st-scars): void, ink 4, ramka scab 4"),
    "section_inset": (boxed(16, 16, INK4 + [("panel", 3)], "void", False), (7, 7, 7, 7), (0, 0),
                      "Lista wierszy, czas, kafel statystyki, pole ikony tooltipa (.ls-rows, .ls-time, .ls-stat, "
                      ".st-tip .ib): void, ink 4, ramka panel 3"),
    "tooltip": (boxed(16, 16, INK4 + [("panel", 3)], "void", 8), (7, 7, 15, 15), (8, 8),
                "PerkTooltip 520 (.st-tip): void, ink 4, ramka panel 3, cień 8 (pasek gałęzi rysuje scena)"),
    "price_scab": (boxed(14, 14, [("ink", 3), ("scab", 3)], "void-2", False), (6, 6, 6, 6), (0, 0),
                   "Cena Paktu w tooltipie (.st-tip .price): void-2, ink 3, ramka scab 3"),
    "button_warn": (boxed(16, 16, INK4 + [("scab", 3)], "void", 4), (7, 7, 11, 11), (4, 4),
                    "RESET TREE (.st-btn--warn): void, ink 4, ramka scab 3, cień 4, tekst alarm"),
    "pill": (boxed(10, 10, [("ink", 2), ("flesh-dark", 2)], "void", False), (4, 4, 4, 4), (0, 0),
             "Pigułka ceny węzła (.st-pill): void, ink 2, ramka flesh-dark 2"),
    "pill_scab": (boxed(10, 10, [("ink", 2), ("scab", 2)], "void", False), (4, 4, 4, 4), (0, 0),
                  "Pigułka za droga (.st-pill.poor) i nazwa Paktu (.st-goal): ramka scab 2"),
    "pill_blood": (boxed(10, 10, [("ink", 2), ("blood", 2)], "void", False), (4, 4, 4, 4), (0, 0),
                   "Nazwa wyrytego Paktu (.st-goal.on): ramka blood 2"),
    "check": (boxed(14, 14, [("ink", 3), ("flesh-dark", 2)], "void", False), (5, 5, 5, 5), (0, 0),
              "Kwadracik wymagania niespełnionego (.st-tip .ck): void, ink 3, ramka flesh-dark 2"),
    "check_on": (boxed(14, 14, [("ink", 3)], "bone", False), (3, 3, 3, 3), (0, 0),
                 "Kwadracik wymagania spełnionego (.st-tip .ck.on): bone, ink 3"),
    "top_bar_scab": ([["void-2"] * 4 for _ in range(5)] + [["scab"] * 4 for _ in range(3)]
                     + [["ink"] * 4 for _ in range(4)], (0, 0, 0, 7), (0, 0),
                     "Górny pasek Drzewa Blizn 104 px (.st-top): void-2, dół scab 3 + ink 4"),
    # M4 – Lada, Zaplecze, kryształy, chipy, kary (CSS makiet ScreenDemonCounter/ScreenBackroom, bundle.css)
    "room_wall": (boxed(12, 12, [("ink", 3), ("scab", 2)], "void", 3), (5, 5, 8, 8), (3, 3),
                  "Napis działu na ścianie (.rm-wall: PAID IN BLOOD, THE ALEMBIC): void, ink 3, scab 2, cień 3"),
    "crystal_tile": (boxed(14, 14, [("ink", 3), ("panel", 3)], "void", False), (6, 6, 6, 6), (0, 0),
                     "CrystalTile (.bt-crystal): void, ink 3, wewn. panel 3"),
    "crystal_gem_quartz": (boxed(14, 14, [("ink", 2), ("flesh-dark", 4)], "void", False), (6, 6, 6, 6), (0, 0),
                           "Pole kryształu 64×64 – Kwarc (rzadkość 2): ramka flesh-dark 4 + ink 2"),
    "crystal_gem_garnet": (boxed(14, 14, [("ink", 2), ("flesh", 4)], "void", False), (6, 6, 6, 6), (0, 0),
                           "Pole kryształu – Granat (rz. 3): ramka flesh 4 + ink 2"),
    "crystal_gem_onyx": (boxed(14, 14, [("ink", 2), ("blood", 4)], "void", False), (6, 6, 6, 6), (0, 0),
                         "Pole kryształu – Onyks (rz. 4): ramka blood 4 + ink 2"),
    "crystal_gem_opal": (boxed(14, 14, [("ink", 2), ("alarm", 4)], "scab", False), (6, 6, 6, 6), (0, 0),
                         "Pole kryształu – Opal (rz. 5): ramka alarm 4 na scab + ink 2"),
    "chip_good": (boxed(12, 12, [("ink", 3), ("bone-shade", 2)], "void", False), (5, 5, 5, 5), (0, 0),
                  "EffectChip dobry (.bt-chip): void, ink 3, wewn. bone-shade 2"),
    "chip_bad": (boxed(12, 12, [("ink", 3), ("alarm", 2)], "void", False), (5, 5, 5, 5), (0, 0),
                 "EffectChip zły (.bt-chip--bad): void, ink 3, wewn. alarm 2"),
    "penalty": (boxed(8, 8, [("void", 2)], "scab", False), (2, 2, 2, 2), (0, 0),
                "PenaltyBadge – plakietka kary w HUD (RoomsPanel): scab z obrysem void 2 (12×10 ×2)"),
    # M4 faza B – sceny Lady, Zaplecza i Kaplicy (CSS makiet: .rm-ptag, .rm-offer, .rm-part.given, .stamp, .ov-badge--run)
    "ptag": (boxed(10, 10, [("ink", 3)], "bone", 3), (3, 3, 6, 6), (3, 3),
             "Cena pod towarem Lady (.rm-ptag): bone, ink 3, cień 3"),
    "offer": (boxed(24, 24, INK4 + [("scab", 3)], "void-2", True), (7, 7, 13, 13), (SH, SH),
              "Karta towaru Lady / okno Klucza (.rm-offer): void-2, ink 4, wewn. scab 3, cień 6"),
    "part_given": (boxed(18, 18, INK4 + [("flesh-dark", 3)], "void", True), (7, 7, 13, 13), (SH, SH),
                   "Oddana część ciała (.rm-part.given): void, ink 4, wewn. flesh-dark 3, cień 6"),
    "stamp": (boxed(8, 8, [("bone-shade", 2)], "scab", False), (2, 2, 2, 2), (0, 0),
              "Pieczęć GIVEN (.rm-part .stamp): scab, wewn. bone-shade 2"),
    "badge_run": (boxed(16, 16, INK4 + [("flesh-dark", 3)], "void", 4), (7, 7, 11, 11), (4, 4),
                  "THE SAND STILL FALLS (.ov-badge--run): void, ink 4, wewn. flesh-dark 3, cień 4"),
    "select": (boxed(8, 8, [("bone", 3)], None, False), (3, 3, 3, 3), (0, 0),
               "Obrys wybranej opcji / towaru: bone 3, środek pusty"),
    # M6 – Ocaleni, Chór, Alembik, pomocnicy (karta SURVIVOR .cl-surv, nagłówek grace .rm-wall--grace)
    "survivor": (boxed(18, 18, INK4 + [("grace", 3)], "void-2", True), (7, 7, 13, 13), (SH, SH),
                 "Karta Ocalonego przy Maszynie (.cl-surv): void-2, ink 4, ramka grace 3, cień 6"),
    "survivor_rare": (boxed(18, 18, INK4 + [("alarm", 3)], "void-2", True), (7, 7, 13, 13), (SH, SH),
                      "Karta rzadkiego Ocalonego (puls alarm ↔ scab = PanelPermanent): ramka alarm 3"),
    "tag_grace": (boxed(12, 12, [("ink", 3), ("grace", 2)], "void", 3), (5, 5, 8, 8), (3, 3),
                  "Nagłówek Chóru/Alembiku SOULS ONLY (.rm-wall ramka grace): void, ink 3, grace 2, cień 3"),
    # M7 – Hakownia i Piec (.rm-card.tro, .rm-card.rare/.on, .rm-sum, .rm-drop, .rm-bang – makieta ScreenHooks)
    "trophy_card_rare": (boxed(12, 12, [("ink", 3), ("alarm", 2)], "void", 3), (5, 5, 8, 8), (3, 3),
                         "Karta specjalnego Trofeum / +1 TROPHY ! (.rm-card.rare, .rm-drop.sp): void, ink 3, alarm 2, cień 3"),
    "trophy_card_on": (boxed(14, 14, [("ink", 3), ("bone", 3)], "panel", 3), (6, 6, 9, 9), (3, 3),
                       "Wybrana karta Trofeum (.rm-card.on): panel, ink 3, bone 3, cień 3"),
    "sum_blood": (boxed(12, 12, [("ink", 3), ("blood", 2)], "void", 3), (5, 5, 8, 8), (3, 3),
                  "Suma Haków KILLS GIVE +n% / +1 TROPHY (.rm-sum, .rm-drop): void, ink 3, blood 2, cień 3"),
    "bang": (boxed(8, 8, [("ink", 3)], "alarm", False), (3, 3, 3, 3), (0, 0),
             "Wykrzyknik specjalnego Trofeum (.rm-bang): alarm, ink 3, tekst void"),
    # M11 – Postacie i wybór Paktu (bundle.css .bt-ch*, makiety ScreenCharacterSelect/Unlock/PactChoice)
    "char_win": (boxed(28, 28, INK4 + [("panel", 4), ("ink", 4)], "void-2", 8), (12, 12, 20, 20), (8, 8),
                 "Okno postaci 1260×884 / panel planszy (.cs-win, .cu-panel): void-2, ink 4, panel 4, ink 4, cień 8"),
    "char_side": (boxed(20, 20, INK4 + [("panel", 4)], "void-2", 8), (8, 8, 16, 16), (8, 8),
                  "CharacterSidePanel 520×884 (.bt-chside): void-2, ink 4, panel 4, cień 8"),
    "chip_scab": (boxed(10, 10, [("ink", 3), ("scab", 2)], "void", False), (5, 5, 5, 5), (0, 0),
                  "Żeton górnego paska (.cs-chip, .pc-chip): void, ink 3, scab 2"),
    "chip_panel": (boxed(10, 10, [("ink", 3), ("panel", 2)], "void", False), (5, 5, 5, 5), (0, 0),
                   "Tag postaci / warunek / żeton neutralny (.bt-chtag, .bt-chgoal, .pc-chip.neutral): void, ink 3, panel 2"),
    "slot_dark": (boxed(10, 10, [("ink", 3), ("panel", 2)], "void-2", False), (5, 5, 5, 5), (0, 0),
                  "Pole ikony plusa/minusa, kwadrat warunku, miniatura (.bt-chmod__ic, .bt-chgoal__box, .bt-chthumb)"),
    "thumb_on": (boxed(12, 12, [("ink", 3), ("blood", 3)], "panel", False), (6, 6, 6, 6), (0, 0),
                 "Wybrana miniatura (.bt-chthumb--on): panel, ink 3, blood 3"),
    "count": (boxed(12, 12, [("ink", 3), ("panel", 2)], "void", 4), (5, 5, 9, 9), (4, 4),
              "Licznik CHARACTER n / 5 (.cs-count): void, ink 3, panel 2, cień 4"),
    "badge_bone": (boxed(8, 8, [("ink", 3)], "bone", 4), (3, 3, 7, 7), (4, 4),
                   "Plakietka NEW (.cs-new): bone, ink 3, cień 4"),
    "box_bone": (boxed(8, 8, [("ink", 3)], "bone", False), (3, 3, 3, 3), (0, 0),
                 "Kwadrat spełnionego warunku, znak plusa (.bt-chgoal__box--ok, .bt-chmod--boon .sg): bone, ink 3"),
    "box_scab": (boxed(8, 8, [("ink", 3)], "scab", False), (3, 3, 3, 3), (0, 0),
                 "Znak minusa (.bt-chmod--bane .sg): scab, ink 3"),
    "box_ink_void2": (boxed(8, 8, [("ink", 3)], "void-2", False), (3, 3, 3, 3), (0, 0),
                      "Pasek postępu warunku (.bt-chgoal__meter): void-2, ink 3 (wypełnienie flesh – scena)"),
    "box_ink_void": (boxed(8, 8, [("ink", 3)], "void", False), (3, 3, 3, 3), (0, 0),
                     "Plakietka gałęzi na karcie Paktu (.c-br): void, ink 3"),
    "arrow": (boxed(18, 18, INK4 + [("panel", 3)], "void", True), (7, 7, 13, 13), (SH, SH),
              "SelectArrow 84×140 (.bt-charrow): void, ink 4, panel 3, cień 6"),
    "arrow_hover": (boxed(18, 18, INK4 + [("blood", 3)], "void", True), (7, 7, 13, 13), (SH, SH),
                    "SelectArrow – najechanie: ramka blood 3"),
    "banner": (boxed(12, 12, INK4, "bone", 8), (4, 4, 12, 12), (8, 8),
               "UnlockBanner (.bt-chbanner): bone, ink 4, cień 8"),
    "plinth": (boxed(20, 20, INK4, "panel", True, ("ash-light", 4)), (4, 8, 10, 10), (SH, SH),
               "Podest postaci (.bt-chp__plinth): panel, blik ash-light 4, ink 4, cień 6"),
    "pact_card": (boxed(20, 20, INK4 + [("panel", 3)], "void-2", 8), (7, 7, 15, 15), (8, 8),
                  "PactCard 480×600 (.card): void-2, ink 4, panel 3, cień 8"),
    "pact_card_hover": (boxed(20, 20, INK4 + [("blood", 3)], "void-2", 8), (7, 7, 15, 15), (8, 8),
                        "PactCard najechana (.card:hover): ramka blood 3"),
    "pact_card_sel": (boxed(24, 24, INK4 + [("alarm", 3), ("scab", 3)], "void-2", 8), (10, 10, 18, 18), (8, 8),
                      "PactCard wybrana (.card.sel): alarm 3 + scab 3 (kropkowana obwódka alarm – scena)"),
    "keycap": (boxed(8, 8, [("ink", 2)], "void-2", False), (2, 2, 2, 2), (0, 0),
               "Klawisz podpowiedzi (.pc-keys kbd): void-2, ink 2"),
    "stripes_pause": (stripes(), (0, 0, 0, 0), (0, 0), "wzór pauzy 45° – TextureRect Tile"),
    "checker": (checker(), (0, 0, 0, 0), (0, 0), "szachownica pod nakładkami – Tile"),
}

# ---------------------------------------------------------------- M12: kontrolki ustawień
def check_icon(on: bool) -> list:
    """CheckBox 28×28 (makieta Ustawień: kwadrat ink 3 + ramka flesh-dark 2, środek void; zaznaczony – środek bone
    i schodkowy „ptaszek” void 3 px)."""
    g = boxed(28, 28, [("ink", 3), ("flesh-dark" if not on else "bone", 2)], "void" if not on else "bone", False)
    if on:
        # ptaszek schodkami (łuki/ukosy tylko schodkami – bez AA)
        pts = [(7, 13), (8, 14), (9, 15), (10, 16), (11, 17), (12, 18), (13, 17), (14, 16), (15, 15), (16, 14),
               (17, 13), (18, 12), (19, 11), (20, 10)]
        for x, y in pts:
            for dy in range(3):
                g[y + dy - 1][x] = "void"
    return g


def grabber(hot: bool) -> list:
    """Uchwyt suwaka 16×32: ink 3, środek bone; hover/fokus – dodatkowa ramka scab 2."""
    return boxed(16, 32, [("ink", 3)] + ([("scab", 2)] if hot else []), "bone", False)


def arrow_down() -> list:
    """Strzałka OptionButton 14×8 bone z obrysem void (schodki)."""
    g = [[None] * 14 for _ in range(8)]
    for y in range(8):
        for x in range(14):
            if y <= x <= 13 - y:
                g[y][x] = "void" if (y == 0 or x in (y, 13 - y)) else "bone"
    g[7] = [None] * 14
    g[6][6] = g[6][7] = "void"
    return g


NINE.update({
    "check_box": (check_icon(False), (0, 0, 0, 0), (0, 0), "CheckBox wyłączony 28×28 (Ustawienia M12)"),
    "check_box_on": (check_icon(True), (0, 0, 0, 0), (0, 0), "CheckBox włączony 28×28: bone + ptaszek void"),
    "slider_grabber": (grabber(False), (0, 0, 0, 0), (0, 0), "Uchwyt HSlider 16×32: ink 3, bone"),
    "slider_grabber_hot": (grabber(True), (0, 0, 0, 0), (0, 0), "Uchwyt HSlider (hover/fokus): ink 3, scab 2, bone"),
    "slider_track": (boxed(10, 24, [("ink", 3)], "void", False), (3, 3, 3, 3), (0, 0),
                     "Tor HSlider: ink 3, środek void (wys. 24)"),
    "slider_fill": (fill(4, 24, "bone-shade", top=("ink", 3), bottom=("ink", 3)), (0, 3, 0, 3), (0, 0),
                    "Wypełnienie HSlider: bone-shade (celowo nie piasek), krawędzie ink 3"),
    "option_arrow": (arrow_down(), (0, 0, 0, 0), (0, 0), "Strzałka OptionButton 14×8 bone"),
    "popup": (boxed(16, 16, INK4 + [("panel", 3)], "void-2", 6), (7, 7, 13, 13), (6, 6),
              "PopupMenu OptionButton: ink 4, ramka panel 3, void-2, cień 6"),
    "popup_hover": (boxed(8, 8, [("bone", 3)], "panel", False), (3, 3, 3, 3), (0, 0),
                    "Wiersz PopupMenu pod kursorem: panel z ramką bone 3"),
    "menu_window": (boxed(28, 28, INK4 + [("panel", 4), ("ink", 4)], "void-2", 8), (12, 12, 20, 20), (8, 8),
                    "Okno menu (pauza, ustawienia, ostrzeżenie): ink 4, panel 4, ink 4, void-2, cień 8"),
    "menu_alarm": (boxed(20, 20, INK4 + [("alarm", 4)], "void", False), (8, 8, 8, 8), (0, 0),
                   "Znak „18” ostrzeżenia: ink 4, alarm 4, środek void"),
    "choice": (boxed(20, 20, INK4 + [("panel", 3)], "void", False), (7, 7, 7, 7), (0, 0),
               "Karta wyboru krwi (ostrzeżenie): ink 4, panel 3, void"),
    "choice_on": (boxed(20, 20, INK4 + [("bone", 3)], "void-2", False), (7, 7, 7, 7), (0, 0),
                  "Wybrana karta krwi: ink 4, bone 3, void-2"),
})


LETTERS = json.loads((ROOT / "art/palette.json").read_text(encoding="utf-8"))["letters"]
TOK2L = {v: k for k, v in LETTERS.items()}


def write_grids() -> list:
    srcs = []
    for nid, (grid, _m, _e, desc) in NINE.items():
        used = sorted({c for row in grid for c in row if c})
        legend = {".": None}
        legend.update({TOK2L[t]: t for t in used})
        rows = ["".join("." if c is None else TOK2L[c] for c in row) for row in grid]
        src = {"id": f"theme_9p_{nid}", "out": f"assets/theme/9p_{nid}.png", "note": desc + " (ROBOCZE, D53)",
               "legend": legend, "frames": [rows]}
        p = ROOT / f"art/src/theme_9p_{nid}.json"
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(json.dumps(src, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
        srcs.append(p)
    return srcs


# ---------------------------------------------------------------- .tres
def col(tok: str) -> str:
    h = PAL[tok].lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
    return f"Color({r:.6g}, {g:.6g}, {b:.6g}, 1)"


# Interlinia jak w tokenach systemu (hd-timer/hd-plaque 1.0, hd-title/hd-label 1.1): Godot daje wysokość linii
# ascent+descent (Silkscreen 16 → 22 px), CSS – line-height. spacing_top/bottom = połowa (L − (A + D)) na stronę,
# osobny FontVariation na rozmiar (spacing jest w px). A/D zmierzone w Godocie 4 (M1): 16→17/5, 24→25/7,
# 32→33/9, 64→66/18.
SILK_TIGHT = {16: (-2, -2), 24: (-3, -3), 32: (-5, -5), 64: (-10, -10)}


def write_fonts() -> None:
    # Silkscreen: baza BTSilkscreenPL.ttf = Silkscreen + glify PL (Q-004, D83 – art/fonts/gen_silkscreen_pl.py),
    # fallback Pixelify Sans tylko dla znaków spoza Silkscreen
    for size, (top, bottom) in SILK_TIGHT.items():
        (ROOT / f"assets/fonts/silkscreen_{size}.tres").write_text(
            '[gd_resource type="FontVariation" load_steps=3 format=3]\n\n'
            '[ext_resource type="FontFile" path="res://assets/fonts/BTSilkscreenPL.ttf" id="1_base"]\n'
            '[ext_resource type="FontFile" path="res://assets/fonts/PixelifySans-Variable.ttf" id="2_fallback"]\n\n'
            "[resource]\n"
            "fallbacks = Array[Font]([ExtResource(\"2_fallback\")])\n"
            'base_font = ExtResource("1_base")\n'
            f"spacing_top = {top}\n"
            f"spacing_bottom = {bottom}\n", encoding="utf-8")
    (ROOT / "assets/fonts/silkscreen.tres").write_text(
        '[gd_resource type="FontVariation" load_steps=3 format=3]\n\n'
        '[ext_resource type="FontFile" path="res://assets/fonts/BTSilkscreenPL.ttf" id="1_base"]\n'
        '[ext_resource type="FontFile" path="res://assets/fonts/PixelifySans-Variable.ttf" id="2_fallback"]\n\n'
        "[resource]\n"
        "fallbacks = Array[Font]([ExtResource(\"2_fallback\")])\n"
        'base_font = ExtResource("1_base")\n', encoding="utf-8")
    # hd-body: cyfry z Silkscreen (BTBodyDigits.ttf – art/fonts/gen_body_digits.py, F9), reszta Pixelify Sans
    (ROOT / "assets/fonts/pixelify.tres").write_text(
        '[gd_resource type="FontVariation" load_steps=3 format=3]\n\n'
        '[ext_resource type="FontFile" path="res://assets/fonts/BTBodyDigits.ttf" id="1_base"]\n'
        '[ext_resource type="FontFile" path="res://assets/fonts/PixelifySans-Variable.ttf" id="2_fallback"]\n\n'
        "[resource]\n"
        "fallbacks = Array[Font]([ExtResource(\"2_fallback\")])\n"
        'base_font = ExtResource("1_base")\n', encoding="utf-8")


def write_theme() -> None:
    ext = ['[ext_resource type="FontVariation" path="res://assets/fonts/silkscreen.tres" id="f_silk"]',
           '[ext_resource type="FontVariation" path="res://assets/fonts/pixelify.tres" id="f_body"]']
    for size in SILK_TIGHT:
        ext.append(f'[ext_resource type="FontVariation" path="res://assets/fonts/silkscreen_{size}.tres" id="f_s{size}"]')
    for nid in NINE:
        ext.append(f'[ext_resource type="Texture2D" path="res://assets/theme/9p_{nid}.png" id="t_{nid}"]')
    subs = []

    def sbt(sid, nid, content=(0, 0, 0, 0)):
        _g, (ml, mt, mr, mb), (er, eb), _d = NINE[nid]
        lines = [f'[sub_resource type="StyleBoxTexture" id="{sid}"]']
        for k, v in zip(("left", "top", "right", "bottom"), content):
            lines.append(f"content_margin_{k} = {float(v)}")
        lines.append(f'texture = ExtResource("t_{nid}")')
        for k, v in zip(("left", "top", "right", "bottom"), (ml, mt, mr, mb)):
            lines.append(f"texture_margin_{k} = {float(v)}")
        if er:
            lines.append(f"expand_margin_right = {float(er)}")
        if eb:
            lines.append(f"expand_margin_bottom = {float(eb)}")
        subs.append("\n".join(lines))
        return sid

    def sbflat(sid, bg=None, border=None, bw=0, content=(0, 0, 0, 0)):
        lines = [f'[sub_resource type="StyleBoxFlat" id="{sid}"]']
        for k, v in zip(("left", "top", "right", "bottom"), content):
            lines.append(f"content_margin_{k} = {float(v)}")
        lines.append(f"bg_color = {col(bg)}" if bg else "draw_center = false")
        if border:
            for k in ("left", "top", "right", "bottom"):
                lines.append(f"border_width_{k} = {bw}")
            lines.append(f"border_color = {col(border)}")
        lines.append("anti_aliasing = false")
        subs.append("\n".join(lines))
        return sid

    P16 = (16, 16, 16, 16)
    BTN = (16, 12, 16, 12)
    BTN_P = (18, 14, 14, 10)  # wciśnięty: treść +2,+2
    sbt("sb_panel", "panel", P16)
    sbt("sb_panel_perm", "panel_permanent", P16)
    sbt("sb_panel_dark", "panel_dark", P16)
    sbt("sb_plaque", "plaque", (24, 12, 24, 12))
    sbt("sb_frame", "frame")
    sbt("sb_frame_alarm", "frame_alarm")
    sbt("sb_pipe_h", "pipe_h")
    sbt("sb_pipe_v", "pipe_v")
    sbt("sb_hud_head", "hud_head", (18, 16, 18, 16))
    sbt("sb_section_void", "section_void", (14, 12, 14, 16))
    sbt("sb_section_dark", "section_dark", (14, 8, 14, 14))
    sbt("sb_tile", "tile", (9, 3, 9, 3))
    sbt("sb_tile_perm", "tile_scab", (9, 3, 9, 3))
    sbt("sb_side", "panel", (4, 4, 4, 4))
    sbt("sb_tile_scab", "tile_scab", (13, 11, 13, 13))
    sbt("sb_tile_ash", "tile_ash", (13, 11, 13, 13))
    sbt("sb_tab", "tab")
    sbt("sb_tab_active", "tab_active")
    sbt("sb_meter_thin", "meter_thin")
    sbt("sb_speech", "speech", (18, 12, 18, 12))
    sbt("sb_avatar", "avatar")
    sbt("sb_last_chance", "last_chance", (16, 16, 16, 16))
    sbt("sb_last_chance_dim", "last_chance_dim", (16, 16, 16, 16))
    sbt("sb_btn", "button_primary", BTN)
    sbt("sb_btn_hover", "button_primary_hover", BTN)
    sbt("sb_btn_pressed", "button_primary_pressed", BTN_P)
    sbt("sb_btn_disabled", "button_disabled", BTN)
    sbt("sb_btn2", "button_secondary", BTN)
    sbt("sb_btn2_hover", "button_secondary_hover", BTN)
    sbt("sb_meter_bg", "meter")
    sbt("sb_fill_sand", "meter_fill_sand")
    sbt("sb_fill_blood", "meter_fill_blood")
    sbt("sb_fill_grace", "meter_fill_grace")
    sbt("sb_badge", "plaque_bone", (16, 8, 16, 8))
    # M2: Piwnica (ściana, posadzka, Maszyny, ekran Budowy)
    sbt("sb_pull", "pull", (8, 4, 8, 4))
    sbt("sb_wave", "wave", (8, 4, 8, 6))
    sbt("sb_val", "wave", (6, 2, 6, 2))
    sbt("sb_val_innocent", "val_innocent", (6, 2, 6, 2))
    sbt("sb_val_special", "val_special", (6, 2, 6, 2))
    sbt("sb_ring_lock", "ring_lock", (6, 2, 6, 2))
    sbt("sb_tag_sin", "tag_sin", (6, 2, 6, 2))
    sbt("sb_tag_sin_match", "tag_sin_match", (6, 2, 6, 2))
    sbt("sb_tag_match", "tag_match", (6, 2, 6, 2))
    sbt("sb_mcard_verdict", "mcard_verdict", (12, 10, 12, 10))
    sbt("sb_mcard_penance", "mcard_penance", (12, 10, 12, 10))
    sbt("sb_mcard_trial", "mcard_trial", (12, 10, 12, 10))
    sbt("sb_mcard_art", "mcard_art", (4, 4, 4, 4))
    sbt("sb_fam_verdict", "fam_verdict", (6, 2, 6, 2))
    sbt("sb_fam_penance", "fam_penance", (6, 2, 6, 2))
    sbt("sb_fam_trial", "fam_trial", (6, 2, 6, 2))
    sbt("sb_pip", "pip")
    sbt("sb_pip_on", "pip_on")
    sbt("sb_tip", "panel", (14, 12, 14, 12))
    sbt("sb_meter_dark", "meter_thin_dark")
    # M3: Koniec życia i Drzewo Blizn (content = padding CSS makiet + krawędzie)
    sbt("sb_card_summary", "card_summary", (56, 48, 56, 44))
    sbt("sb_modal_scab", "modal_scab", (36, 32, 36, 32))
    sbt("sb_score_scab", "score_scab", (30, 22, 30, 22))
    sbt("sb_score_scab_sm", "score_scab", (22, 8, 22, 8))
    sbt("sb_inset", "section_inset", (24, 12, 24, 12))
    sbt("sb_inset_time", "section_inset", (28, 16, 28, 16))
    sbt("sb_inset_stat", "section_inset", (18, 14, 18, 14))
    sbt("sb_inset_bare", "section_inset", (7, 7, 7, 7))
    sbt("sb_tooltip", "tooltip", (4, 0, 4, 4))
    sbt("sb_price_scab", "price_scab", (17, 12, 17, 12))
    sbt("sb_btn_warn", "button_warn", (24, 14, 24, 14))
    sbt("sb_pill", "pill", (4, 3, 8, 3))
    sbt("sb_pill_poor", "pill_scab", (4, 3, 8, 3))
    sbt("sb_goal", "pill_scab", (10, 6, 10, 6))
    sbt("sb_goal_on", "pill_blood", (10, 6, 10, 6))
    sbt("sb_check", "check")
    sbt("sb_check_on", "check_on")
    sbt("sb_top_bar_scab", "top_bar_scab", (28, 0, 28, 7))
    # M4: Lada, Zaplecze, Kaplica, kryształy, żetony, kary
    sbt("sb_room_wall", "room_wall", (17, 11, 17, 11))
    sbt("sb_crystal_tile", "crystal_tile", (12, 8, 12, 8))
    for _c in ("quartz", "garnet", "onyx", "opal"):
        sbt(f"sb_gem_{_c}", f"crystal_gem_{_c}", (6, 6, 6, 6))
    sbt("sb_chip_good", "chip_good", (11, 5, 11, 5))
    sbt("sb_chip_bad", "chip_bad", (11, 5, 11, 5))
    sbt("sb_penalty", "penalty", (6, 4, 6, 4))
    sbt("sb_ptag", "ptag", (11, 5, 11, 5))
    sbt("sb_ptag_done", "wave", (11, 5, 11, 5))
    sbt("sb_offer", "offer", (23, 21, 23, 21))
    sbt("sb_offer_help", "panel", (23, 21, 23, 21))
    sbt("sb_map_label", "wave", (15, 9, 15, 9))
    sbt("sb_badge_run", "badge_run", (23, 10, 23, 10))
    sbt("sb_part", "panel", (19, 21, 19, 23))
    sbt("sb_part_given", "part_given", (19, 21, 19, 23))
    sbt("sb_stamp", "stamp", (14, 6, 14, 6))
    sbt("sb_select", "select")
    sbt("sb_survivor", "survivor", (14, 12, 14, 12))
    sbt("sb_survivor_rare", "survivor_rare", (14, 12, 14, 12))
    sbt("sb_tag_grace", "tag_grace", (17, 11, 17, 11))
    sbt("sb_icon_box", "mcard_art", (8, 8, 8, 8))
    sbt("sb_trophy_card", "wave", (15, 10, 15, 12))
    sbt("sb_trophy_card_rare", "trophy_card_rare", (15, 10, 15, 12))
    sbt("sb_trophy_card_on", "trophy_card_on", (15, 10, 15, 12))
    sbt("sb_sum_blood", "sum_blood", (17, 8, 17, 8))
    sbt("sb_bang", "bang", (5, 0, 5, 0))
    # M11 – Postacie, wybór Paktu
    sbt("sb_char_win", "char_win", (12, 12, 12, 12))
    sbt("sb_char_side", "char_side", (8, 8, 8, 8))
    sbt("sb_chip_scab", "chip_scab", (14, 6, 14, 6))
    sbt("sb_chip_panel", "chip_panel", (10, 4, 10, 4))
    sbt("sb_slot_dark", "slot_dark", (5, 5, 5, 5))
    sbt("sb_thumb_on", "thumb_on", (3, 3, 3, 3))
    sbt("sb_count", "count", (12, 6, 12, 6))
    sbt("sb_badge_bone", "badge_bone", (12, 6, 12, 6))
    sbt("sb_box_bone", "box_bone", (0, 0, 0, 0))
    sbt("sb_box_scab", "box_scab", (0, 0, 0, 0))
    sbt("sb_box_ink_void2", "box_ink_void2", (3, 3, 3, 3))
    sbt("sb_box_ink_void", "box_ink_void", (10, 4, 10, 4))
    sbt("sb_arrow", "arrow", (4, 4, 4, 4))
    sbt("sb_arrow_hover", "arrow_hover", (4, 4, 4, 4))
    sbt("sb_banner", "banner", (22, 12, 22, 12))
    sbt("sb_plinth", "plinth", (0, 0, 0, 0))
    sbt("sb_pact_card", "pact_card", (0, 0, 0, 0))
    sbt("sb_pact_card_hover", "pact_card_hover", (0, 0, 0, 0))
    sbt("sb_pact_card_sel", "pact_card_sel", (0, 0, 0, 0))
    sbt("sb_pact_price", "score_scab", (16, 12, 16, 12))
    sbt("sb_char_mod", "section_inset", (14, 12, 14, 12))
    sbt("sb_goal_row", "chip_panel", (14, 14, 14, 14))
    sbt("sb_keycap", "keycap", (6, 0, 6, 0))
    sbflat("sb_focus", border="bone", bw=3)
    sbflat("sb_field", bg="void-2", border="void", bw=4)
    sbflat("sb_empty")
    # M12 – menu, ustawienia, intro, pauza, ostrzeżenie
    sbt("sb_slider_track", "slider_track", (0, 12, 0, 12))  # wys. widżetu = content top+bottom (24)
    sbt("sb_slider_fill", "slider_fill", (0, 12, 0, 12))
    sbt("sb_popup", "popup", (8, 8, 8, 8))
    sbt("sb_popup_hover", "popup_hover", (12, 4, 12, 4))
    sbt("sb_menu_window", "menu_window", (40, 32, 40, 32))
    sbt("sb_menu_alarm", "menu_alarm", (14, 6, 14, 6))
    sbt("sb_choice", "choice", (22, 18, 22, 18))
    sbt("sb_choice_on", "choice_on", (22, 18, 22, 18))
    sbt("sb_opt", "button_secondary", (16, 10, 16, 10))
    sbt("sb_opt_hover", "button_secondary_hover", (16, 10, 16, 10))

    props = [
        "default_font = ExtResource(\"f_silk\")",
        "default_font_size = 16",
        # Label (domyślny = hd-label)
        f"Label/colors/font_color = {col('bone')}",
        # Domyślny Label bez cienia (offset 0) – bez koloru cienia (uwaga Recenzenta M12)
        "Label/constants/shadow_offset_x = 0", "Label/constants/shadow_offset_y = 0",
        "Label/font_sizes/font_size = 16",
        'Label/fonts/font = ExtResource("f_s16")',
        # Style hd-*
        'LabelTimer/base_type = &"Label"', f"LabelTimer/colors/font_color = {col('bone')}",
        f"LabelTimer/colors/font_shadow_color = {col('void')}",
        "LabelTimer/constants/shadow_offset_x = 4", "LabelTimer/constants/shadow_offset_y = 4",
        "LabelTimer/font_sizes/font_size = 64", 'LabelTimer/fonts/font = ExtResource("f_s64")',
        'LabelPlaque/base_type = &"Label"', f"LabelPlaque/colors/font_color = {col('bone')}",
        "LabelPlaque/font_sizes/font_size = 32", 'LabelPlaque/fonts/font = ExtResource("f_s32")',
        'LabelTitle/base_type = &"Label"', f"LabelTitle/colors/font_color = {col('bone')}",
        "LabelTitle/font_sizes/font_size = 24", 'LabelTitle/fonts/font = ExtResource("f_s24")',
        'LabelLabel/base_type = &"Label"', f"LabelLabel/colors/font_color = {col('bone')}",
        "LabelLabel/font_sizes/font_size = 16", 'LabelLabel/fonts/font = ExtResource("f_s16")',
        'LabelBody/base_type = &"Label"', f"LabelBody/colors/font_color = {col('bone-shade')}",
        "LabelBody/constants/line_spacing = 0",
        "LabelBody/font_sizes/font_size = 22", 'LabelBody/fonts/font = ExtResource("f_body")',
        'LabelMuted/base_type = &"Label"', f"LabelMuted/colors/font_color = {col('flesh')}",
        "LabelMuted/font_sizes/font_size = 16", 'LabelMuted/fonts/font = ExtResource("f_s16")',
        'LabelSpeech/base_type = &"Label"', f"LabelSpeech/colors/font_color = {col('void')}",
        "LabelSpeech/constants/line_spacing = 0",
        "LabelSpeech/font_sizes/font_size = 22", 'LabelSpeech/fonts/font = ExtResource("f_body")',
        'LabelSpeechWho/base_type = &"Label"', f"LabelSpeechWho/colors/font_color = {col('blood')}",
        "LabelSpeechWho/font_sizes/font_size = 16", 'LabelSpeechWho/fonts/font = ExtResource("f_s16")',
        'LabelBadge/base_type = &"Label"', f"LabelBadge/colors/font_color = {col('void')}",
        "LabelBadge/font_sizes/font_size = 24", 'LabelBadge/fonts/font = ExtResource("f_s24")',
        'LabelAlarm/base_type = &"Label"', f"LabelAlarm/colors/font_color = {col('alarm')}",
        "LabelAlarm/font_sizes/font_size = 16", 'LabelAlarm/fonts/font = ExtResource("f_s16")',
        # Panele
        'Panel/styles/panel = SubResource("sb_panel")',
        'PanelContainer/styles/panel = SubResource("sb_panel")',
        'PanelPermanent/base_type = &"PanelContainer"', 'PanelPermanent/styles/panel = SubResource("sb_panel_perm")',
        'PanelDark/base_type = &"PanelContainer"', 'PanelDark/styles/panel = SubResource("sb_panel_dark")',
        'PanelPlaque/base_type = &"PanelContainer"', 'PanelPlaque/styles/panel = SubResource("sb_plaque")',
        'PanelFrame/base_type = &"Panel"', 'PanelFrame/styles/panel = SubResource("sb_frame")',
        'PanelField/base_type = &"Panel"', 'PanelField/styles/panel = SubResource("sb_field")',
        'PausedBadge/base_type = &"PanelContainer"', 'PausedBadge/styles/panel = SubResource("sb_badge")',
        'PanelFrameAlarm/base_type = &"Panel"', 'PanelFrameAlarm/styles/panel = SubResource("sb_frame_alarm")',
        'PipeH/base_type = &"Panel"', 'PipeH/styles/panel = SubResource("sb_pipe_h")',
        'PipeV/base_type = &"Panel"', 'PipeV/styles/panel = SubResource("sb_pipe_v")',
        'PanelHudHead/base_type = &"PanelContainer"', 'PanelHudHead/styles/panel = SubResource("sb_hud_head")',
        'PanelSectionVoid/base_type = &"PanelContainer"',
        'PanelSectionVoid/styles/panel = SubResource("sb_section_void")',
        'PanelSectionDark/base_type = &"PanelContainer"',
        'PanelSectionDark/styles/panel = SubResource("sb_section_dark")',
        'PanelTile/base_type = &"PanelContainer"', 'PanelTile/styles/panel = SubResource("sb_tile")',
        'PanelTilePerm/base_type = &"PanelContainer"', 'PanelTilePerm/styles/panel = SubResource("sb_tile_perm")',
        'PanelSide/base_type = &"PanelContainer"', 'PanelSide/styles/panel = SubResource("sb_side")',
        'PanelTileScab/base_type = &"PanelContainer"', 'PanelTileScab/styles/panel = SubResource("sb_tile_scab")',
        'PanelTileAsh/base_type = &"PanelContainer"', 'PanelTileAsh/styles/panel = SubResource("sb_tile_ash")',
        'PanelSpeech/base_type = &"PanelContainer"', 'PanelSpeech/styles/panel = SubResource("sb_speech")',
        'PanelAvatar/base_type = &"PanelContainer"', 'PanelAvatar/styles/panel = SubResource("sb_avatar")',
        'PanelBare/base_type = &"PanelContainer"', 'PanelBare/styles/panel = SubResource("sb_empty")',
        # Przyciski
        f"Button/colors/font_color = {col('bone')}", f"Button/colors/font_hover_color = {col('bone')}",
        f"Button/colors/font_pressed_color = {col('bone')}", f"Button/colors/font_focus_color = {col('bone')}",
        f"Button/colors/font_hover_pressed_color = {col('bone')}",
        f"Button/colors/font_disabled_color = {col('flesh-dark')}",
        "Button/font_sizes/font_size = 24", 'Button/fonts/font = ExtResource("f_s24")',
        'Button/styles/normal = SubResource("sb_btn")', 'Button/styles/hover = SubResource("sb_btn_hover")',
        'Button/styles/pressed = SubResource("sb_btn_pressed")',
        'Button/styles/hover_pressed = SubResource("sb_btn_pressed")',
        'Button/styles/disabled = SubResource("sb_btn_disabled")', 'Button/styles/focus = SubResource("sb_focus")',
        'ButtonPrimary/base_type = &"Button"', 'ButtonPrimary/styles/normal = SubResource("sb_btn")',
        'ButtonSecondary/base_type = &"Button"', 'ButtonSecondary/styles/normal = SubResource("sb_btn2")',
        'ButtonSecondary/styles/hover = SubResource("sb_btn2_hover")',
        'ButtonLg/base_type = &"Button"', "ButtonLg/font_sizes/font_size = 32", 'ButtonLg/fonts/font = ExtResource("f_s32")',
        'TabButton/base_type = &"Button"', 'TabButton/styles/normal = SubResource("sb_tab")',
        'TabButton/styles/hover = SubResource("sb_tab")', 'TabButton/styles/pressed = SubResource("sb_tab_active")',
        'TabButton/styles/hover_pressed = SubResource("sb_tab_active")',
        'TabButton/styles/disabled = SubResource("sb_tab")', 'TabButton/styles/focus = SubResource("sb_focus")',
        'ButtonLastChance/base_type = &"Button"', 'ButtonLastChance/styles/normal = SubResource("sb_last_chance")',
        'ButtonLastChance/styles/hover = SubResource("sb_last_chance")',
        'ButtonLastChance/styles/pressed = SubResource("sb_last_chance_dim")',
        'ButtonLastChance/styles/disabled = SubResource("sb_last_chance_dim")',
        f"ButtonLastChance/colors/font_disabled_color = {col('bone')}",
        # Paski
        'ProgressBar/styles/background = SubResource("sb_meter_bg")',
        'ProgressBar/styles/fill = SubResource("sb_fill_sand")',
        f"ProgressBar/colors/font_color = {col('bone')}", "ProgressBar/font_sizes/font_size = 16",
        'MeterSand/base_type = &"ProgressBar"', 'MeterSand/styles/fill = SubResource("sb_fill_sand")',
        'MeterBlood/base_type = &"ProgressBar"', 'MeterBlood/styles/fill = SubResource("sb_fill_blood")',
        'MeterGrace/base_type = &"ProgressBar"', 'MeterGrace/styles/fill = SubResource("sb_fill_grace")',
        'MeterThin/base_type = &"ProgressBar"', 'MeterThin/styles/background = SubResource("sb_meter_thin")',
        'MeterThin/styles/fill = SubResource("sb_fill_sand")',
        'MeterStreak/base_type = &"ProgressBar"', 'MeterStreak/styles/background = SubResource("sb_meter_thin")',
        'MeterStreak/styles/fill = SubResource("sb_fill_blood")',
        # M2: pasek fali (.cl-wave .bar) i pasek cyklu Maszyny (.cl-cyc)
        'MeterWave/base_type = &"ProgressBar"', 'MeterWave/styles/background = SubResource("sb_meter_dark")',
        'MeterWave/styles/fill = SubResource("sb_fill_sand")',
        'MeterCycle/base_type = &"ProgressBar"', 'MeterCycle/styles/background = SubResource("sb_meter_bg")',
        'MeterCycle/styles/fill = SubResource("sb_fill_sand")',
        # M2: plakietki i panele Piwnicy
        'PanelPull/base_type = &"PanelContainer"', 'PanelPull/styles/panel = SubResource("sb_pull")',
        'PanelWave/base_type = &"PanelContainer"', 'PanelWave/styles/panel = SubResource("sb_wave")',
        'PanelVal/base_type = &"PanelContainer"', 'PanelVal/styles/panel = SubResource("sb_val")',
        'PanelValInnocent/base_type = &"PanelContainer"', 'PanelValInnocent/styles/panel = SubResource("sb_val_innocent")',
        'PanelValSpecial/base_type = &"PanelContainer"', 'PanelValSpecial/styles/panel = SubResource("sb_val_special")',
        'PanelRingLock/base_type = &"PanelContainer"', 'PanelRingLock/styles/panel = SubResource("sb_ring_lock")',
        'PanelTagSin/base_type = &"PanelContainer"', 'PanelTagSin/styles/panel = SubResource("sb_tag_sin")',
        'PanelTagSinMatch/base_type = &"PanelContainer"', 'PanelTagSinMatch/styles/panel = SubResource("sb_tag_sin_match")',
        'PanelTagMatch/base_type = &"PanelContainer"', 'PanelTagMatch/styles/panel = SubResource("sb_tag_match")',
        'PanelMCardVerdict/base_type = &"PanelContainer"', 'PanelMCardVerdict/styles/panel = SubResource("sb_mcard_verdict")',
        'PanelMCardPenance/base_type = &"PanelContainer"', 'PanelMCardPenance/styles/panel = SubResource("sb_mcard_penance")',
        'PanelMCardTrial/base_type = &"PanelContainer"', 'PanelMCardTrial/styles/panel = SubResource("sb_mcard_trial")',
        'PanelMCardArt/base_type = &"PanelContainer"', 'PanelMCardArt/styles/panel = SubResource("sb_mcard_art")',
        'PanelFamVerdict/base_type = &"PanelContainer"', 'PanelFamVerdict/styles/panel = SubResource("sb_fam_verdict")',
        'PanelFamPenance/base_type = &"PanelContainer"', 'PanelFamPenance/styles/panel = SubResource("sb_fam_penance")',
        'PanelFamTrial/base_type = &"PanelContainer"', 'PanelFamTrial/styles/panel = SubResource("sb_fam_trial")',
        'PanelPip/base_type = &"Panel"', 'PanelPip/styles/panel = SubResource("sb_pip")',
        'PanelPipOn/base_type = &"Panel"', 'PanelPipOn/styles/panel = SubResource("sb_pip_on")',
        'PanelTip/base_type = &"PanelContainer"', 'PanelTip/styles/panel = SubResource("sb_tip")',
        'ButtonMachine/base_type = &"Button"', 'ButtonMachine/styles/normal = SubResource("sb_empty")',
        'ButtonMachine/styles/hover = SubResource("sb_empty")', 'ButtonMachine/styles/pressed = SubResource("sb_empty")',
        'ButtonMachine/styles/hover_pressed = SubResource("sb_empty")',
        'ButtonMachine/styles/disabled = SubResource("sb_empty")', 'ButtonMachine/styles/focus = SubResource("sb_empty")',
        # M3: Koniec życia (ScreenLifeSummary) i Drzewo Blizn (ScreenScarTree)
        'PanelCardSummary/base_type = &"PanelContainer"', 'PanelCardSummary/styles/panel = SubResource("sb_card_summary")',
        'PanelModalScab/base_type = &"PanelContainer"', 'PanelModalScab/styles/panel = SubResource("sb_modal_scab")',
        'PanelScoreScab/base_type = &"PanelContainer"', 'PanelScoreScab/styles/panel = SubResource("sb_score_scab")',
        'PanelScoreScabSm/base_type = &"PanelContainer"',
        'PanelScoreScabSm/styles/panel = SubResource("sb_score_scab_sm")',
        'PanelInset/base_type = &"PanelContainer"', 'PanelInset/styles/panel = SubResource("sb_inset")',
        'PanelInsetTime/base_type = &"PanelContainer"', 'PanelInsetTime/styles/panel = SubResource("sb_inset_time")',
        'PanelInsetStat/base_type = &"PanelContainer"', 'PanelInsetStat/styles/panel = SubResource("sb_inset_stat")',
        'PanelInsetBare/base_type = &"PanelContainer"', 'PanelInsetBare/styles/panel = SubResource("sb_inset_bare")',
        'PanelTooltip/base_type = &"PanelContainer"', 'PanelTooltip/styles/panel = SubResource("sb_tooltip")',
        'PanelPriceScab/base_type = &"PanelContainer"', 'PanelPriceScab/styles/panel = SubResource("sb_price_scab")',
        'PanelPill/base_type = &"PanelContainer"', 'PanelPill/styles/panel = SubResource("sb_pill")',
        'PanelPillPoor/base_type = &"PanelContainer"', 'PanelPillPoor/styles/panel = SubResource("sb_pill_poor")',
        'PanelGoal/base_type = &"PanelContainer"', 'PanelGoal/styles/panel = SubResource("sb_goal")',
        'PanelGoalOn/base_type = &"PanelContainer"', 'PanelGoalOn/styles/panel = SubResource("sb_goal_on")',
        'PanelCheck/base_type = &"Panel"', 'PanelCheck/styles/panel = SubResource("sb_check")',
        'PanelCheckOn/base_type = &"Panel"', 'PanelCheckOn/styles/panel = SubResource("sb_check_on")',
        'PanelTopBarScab/base_type = &"PanelContainer"', 'PanelTopBarScab/styles/panel = SubResource("sb_top_bar_scab")',
        'ButtonWarn/base_type = &"Button"', 'ButtonWarn/styles/normal = SubResource("sb_btn_warn")',
        'ButtonWarn/styles/hover = SubResource("sb_btn_warn")', 'ButtonWarn/styles/pressed = SubResource("sb_btn_warn")',
        'ButtonWarn/styles/hover_pressed = SubResource("sb_btn_warn")',
        f"ButtonWarn/colors/font_color = {col('alarm')}", f"ButtonWarn/colors/font_hover_color = {col('alarm')}",
        f"ButtonWarn/colors/font_pressed_color = {col('alarm')}",
        f"ButtonWarn/colors/font_hover_pressed_color = {col('alarm')}",
        # M4 – Lada, Zaplecze, Kaplica
        'PanelRoomWall/base_type = &"PanelContainer"', 'PanelRoomWall/styles/panel = SubResource("sb_room_wall")',
        'PanelCrystalTile/base_type = &"PanelContainer"', 'PanelCrystalTile/styles/panel = SubResource("sb_crystal_tile")',
        'PanelGemQuartz/base_type = &"PanelContainer"', 'PanelGemQuartz/styles/panel = SubResource("sb_gem_quartz")',
        'PanelGemGarnet/base_type = &"PanelContainer"', 'PanelGemGarnet/styles/panel = SubResource("sb_gem_garnet")',
        'PanelGemOnyx/base_type = &"PanelContainer"', 'PanelGemOnyx/styles/panel = SubResource("sb_gem_onyx")',
        'PanelGemOpal/base_type = &"PanelContainer"', 'PanelGemOpal/styles/panel = SubResource("sb_gem_opal")',
        'PanelChipGood/base_type = &"PanelContainer"', 'PanelChipGood/styles/panel = SubResource("sb_chip_good")',
        'PanelChipBad/base_type = &"PanelContainer"', 'PanelChipBad/styles/panel = SubResource("sb_chip_bad")',
        'PanelPenalty/base_type = &"PanelContainer"', 'PanelPenalty/styles/panel = SubResource("sb_penalty")',
        'PanelPtag/base_type = &"PanelContainer"', 'PanelPtag/styles/panel = SubResource("sb_ptag")',
        'PanelPtagDone/base_type = &"PanelContainer"', 'PanelPtagDone/styles/panel = SubResource("sb_ptag_done")',
        'PanelOffer/base_type = &"PanelContainer"', 'PanelOffer/styles/panel = SubResource("sb_offer")',
        'PanelOfferHelp/base_type = &"PanelContainer"', 'PanelOfferHelp/styles/panel = SubResource("sb_offer_help")',
        'PanelMapLabel/base_type = &"PanelContainer"', 'PanelMapLabel/styles/panel = SubResource("sb_map_label")',
        'PanelBadgeRun/base_type = &"PanelContainer"', 'PanelBadgeRun/styles/panel = SubResource("sb_badge_run")',
        'PanelPart/base_type = &"PanelContainer"', 'PanelPart/styles/panel = SubResource("sb_part")',
        'PanelPartGiven/base_type = &"PanelContainer"', 'PanelPartGiven/styles/panel = SubResource("sb_part_given")',
        'PanelStamp/base_type = &"PanelContainer"', 'PanelStamp/styles/panel = SubResource("sb_stamp")',
        'PanelSelect/base_type = &"PanelContainer"', 'PanelSelect/styles/panel = SubResource("sb_select")',
        'PanelIconBox/base_type = &"PanelContainer"', 'PanelIconBox/styles/panel = SubResource("sb_icon_box")',
        'PanelSurvivor/base_type = &"PanelContainer"', 'PanelSurvivor/styles/panel = SubResource("sb_survivor")',
        'PanelSurvivorRare/base_type = &"PanelContainer"',
        'PanelSurvivorRare/styles/panel = SubResource("sb_survivor_rare")',
        'PanelTagGrace/base_type = &"PanelContainer"', 'PanelTagGrace/styles/panel = SubResource("sb_tag_grace")',
        'PanelTrophyCard/base_type = &"PanelContainer"', 'PanelTrophyCard/styles/panel = SubResource("sb_trophy_card")',
        'PanelTrophyCardRare/base_type = &"PanelContainer"',
        'PanelTrophyCardRare/styles/panel = SubResource("sb_trophy_card_rare")',
        'PanelTrophyCardOn/base_type = &"PanelContainer"',
        'PanelTrophyCardOn/styles/panel = SubResource("sb_trophy_card_on")',
        'PanelSumBlood/base_type = &"PanelContainer"', 'PanelSumBlood/styles/panel = SubResource("sb_sum_blood")',
        'PanelBang/base_type = &"PanelContainer"', 'PanelBang/styles/panel = SubResource("sb_bang")',
        # M11 – Postacie, wybór Paktu
        'PanelCharWin/base_type = &"PanelContainer"', 'PanelCharWin/styles/panel = SubResource("sb_char_win")',
        'PanelCharSide/base_type = &"PanelContainer"', 'PanelCharSide/styles/panel = SubResource("sb_char_side")',
        'PanelChipScab/base_type = &"PanelContainer"', 'PanelChipScab/styles/panel = SubResource("sb_chip_scab")',
        'PanelChipPanel/base_type = &"PanelContainer"', 'PanelChipPanel/styles/panel = SubResource("sb_chip_panel")',
        'PanelSlotDark/base_type = &"PanelContainer"', 'PanelSlotDark/styles/panel = SubResource("sb_slot_dark")',
        'PanelThumbOn/base_type = &"PanelContainer"', 'PanelThumbOn/styles/panel = SubResource("sb_thumb_on")',
        'PanelCount/base_type = &"PanelContainer"', 'PanelCount/styles/panel = SubResource("sb_count")',
        'PanelBadgeBone/base_type = &"PanelContainer"', 'PanelBadgeBone/styles/panel = SubResource("sb_badge_bone")',
        'PanelBoxBone/base_type = &"PanelContainer"', 'PanelBoxBone/styles/panel = SubResource("sb_box_bone")',
        'PanelBoxScab/base_type = &"PanelContainer"', 'PanelBoxScab/styles/panel = SubResource("sb_box_scab")',
        'PanelMeterBox/base_type = &"PanelContainer"', 'PanelMeterBox/styles/panel = SubResource("sb_box_ink_void2")',
        'PanelBranchTag/base_type = &"PanelContainer"', 'PanelBranchTag/styles/panel = SubResource("sb_box_ink_void")',
        'PanelArrow/base_type = &"PanelContainer"', 'PanelArrow/styles/panel = SubResource("sb_arrow")',
        'PanelArrowHover/base_type = &"PanelContainer"', 'PanelArrowHover/styles/panel = SubResource("sb_arrow_hover")',
        'PanelBanner/base_type = &"PanelContainer"', 'PanelBanner/styles/panel = SubResource("sb_banner")',
        'PanelPlinth/base_type = &"PanelContainer"', 'PanelPlinth/styles/panel = SubResource("sb_plinth")',
        'PanelPactCard/base_type = &"PanelContainer"', 'PanelPactCard/styles/panel = SubResource("sb_pact_card")',
        'PanelPactCardHover/base_type = &"PanelContainer"', 'PanelPactCardHover/styles/panel = SubResource("sb_pact_card_hover")',
        'PanelPactCardSel/base_type = &"PanelContainer"', 'PanelPactCardSel/styles/panel = SubResource("sb_pact_card_sel")',
        'PanelPactPrice/base_type = &"PanelContainer"', 'PanelPactPrice/styles/panel = SubResource("sb_pact_price")',
        'PanelCharMod/base_type = &"PanelContainer"', 'PanelCharMod/styles/panel = SubResource("sb_char_mod")',
        'PanelGoalRow/base_type = &"PanelContainer"', 'PanelGoalRow/styles/panel = SubResource("sb_goal_row")',
        'PanelKeycap/base_type = &"PanelContainer"', 'PanelKeycap/styles/panel = SubResource("sb_keycap")',
        # tekst ciemny na jasnych plakietkach (PULL!, rodzina Pokuta/Próba)
        'LabelDark/base_type = &"Label"', f"LabelDark/colors/font_color = {col('void')}",
        # M12 – OptionButton, PopupMenu, HSlider, CheckBox, okna menu
        f"OptionButton/colors/font_color = {col('bone')}", f"OptionButton/colors/font_hover_color = {col('bone')}",
        f"OptionButton/colors/font_pressed_color = {col('bone')}", f"OptionButton/colors/font_focus_color = {col('bone')}",
        f"OptionButton/colors/font_disabled_color = {col('flesh-dark')}",
        "OptionButton/constants/arrow_margin = 16", "OptionButton/constants/h_separation = 12",
        "OptionButton/font_sizes/font_size = 24", 'OptionButton/fonts/font = ExtResource("f_s24")',
        'OptionButton/icons/arrow = ExtResource("t_option_arrow")',
        'OptionButton/styles/normal = SubResource("sb_opt")', 'OptionButton/styles/hover = SubResource("sb_opt_hover")',
        'OptionButton/styles/pressed = SubResource("sb_opt_hover")',
        'OptionButton/styles/hover_pressed = SubResource("sb_opt_hover")',
        'OptionButton/styles/disabled = SubResource("sb_btn_disabled")',
        'OptionButton/styles/focus = SubResource("sb_focus")',
        f"PopupMenu/colors/font_color = {col('bone-shade')}", f"PopupMenu/colors/font_hover_color = {col('bone')}",
        f"PopupMenu/colors/font_disabled_color = {col('flesh-dark')}",
        f"PopupMenu/colors/font_separator_color = {col('flesh')}",
        "PopupMenu/constants/v_separation = 12", "PopupMenu/constants/item_start_padding = 12",
        "PopupMenu/constants/item_end_padding = 12",
        "PopupMenu/font_sizes/font_size = 24", 'PopupMenu/fonts/font = ExtResource("f_s24")',
        'PopupMenu/styles/panel = SubResource("sb_popup")', 'PopupMenu/styles/hover = SubResource("sb_popup_hover")',
        'PopupMenu/icons/radio_checked = ExtResource("t_check_box_on")',
        'PopupMenu/icons/radio_unchecked = ExtResource("t_check_box")',
        'PopupMenu/icons/checked = ExtResource("t_check_box_on")',
        'PopupMenu/icons/unchecked = ExtResource("t_check_box")',
        "HSlider/constants/center_grabber = 0", "HSlider/constants/grabber_offset = 0",
        'HSlider/icons/grabber = ExtResource("t_slider_grabber")',
        'HSlider/icons/grabber_highlight = ExtResource("t_slider_grabber_hot")',
        'HSlider/icons/grabber_disabled = ExtResource("t_slider_grabber")',
        'HSlider/styles/slider = SubResource("sb_slider_track")',
        'HSlider/styles/grabber_area = SubResource("sb_slider_fill")',
        'HSlider/styles/grabber_area_highlight = SubResource("sb_slider_fill")',
        'HSlider/styles/focus = SubResource("sb_focus")',
        f"CheckBox/colors/font_color = {col('bone')}", f"CheckBox/colors/font_hover_color = {col('bone')}",
        f"CheckBox/colors/font_pressed_color = {col('bone')}", f"CheckBox/colors/font_focus_color = {col('bone')}",
        f"CheckBox/colors/font_hover_pressed_color = {col('bone')}",
        f"CheckBox/colors/font_disabled_color = {col('flesh-dark')}",
        "CheckBox/constants/h_separation = 16",
        "CheckBox/font_sizes/font_size = 24", 'CheckBox/fonts/font = ExtResource("f_s24")',
        'CheckBox/icons/checked = ExtResource("t_check_box_on")',
        'CheckBox/icons/unchecked = ExtResource("t_check_box")',
        'CheckBox/icons/checked_disabled = ExtResource("t_check_box_on")',
        'CheckBox/icons/unchecked_disabled = ExtResource("t_check_box")',
        'CheckBox/styles/normal = SubResource("sb_empty")', 'CheckBox/styles/hover = SubResource("sb_empty")',
        'CheckBox/styles/pressed = SubResource("sb_empty")', 'CheckBox/styles/hover_pressed = SubResource("sb_empty")',
        'CheckBox/styles/disabled = SubResource("sb_empty")', 'CheckBox/styles/focus = SubResource("sb_focus")',
        'PanelMenuWindow/base_type = &"PanelContainer"', 'PanelMenuWindow/styles/panel = SubResource("sb_menu_window")',
        'PanelMenuAlarm/base_type = &"PanelContainer"', 'PanelMenuAlarm/styles/panel = SubResource("sb_menu_alarm")',
        'PanelChoice/base_type = &"PanelContainer"', 'PanelChoice/styles/panel = SubResource("sb_choice")',
        'PanelChoiceOn/base_type = &"PanelContainer"', 'PanelChoiceOn/styles/panel = SubResource("sb_choice_on")',
        'ButtonMenu/base_type = &"Button"', "ButtonMenu/font_sizes/font_size = 24",
        'ButtonMenu/fonts/font = ExtResource("f_s24")',
        'ButtonMenu/styles/normal = SubResource("sb_btn2")', 'ButtonMenu/styles/hover = SubResource("sb_btn2_hover")',
        'ButtonMenu/styles/pressed = SubResource("sb_btn_pressed")',
        'ButtonMenu/styles/hover_pressed = SubResource("sb_btn_pressed")',
        'ButtonMenu/styles/disabled = SubResource("sb_btn_disabled")', 'ButtonMenu/styles/focus = SubResource("sb_focus")',
        "LabelDark/font_sizes/font_size = 16", 'LabelDark/fonts/font = ExtResource("f_s16")',
    ]
    n = len(ext) + len(subs) + 1
    out = [f'[gd_resource type="Theme" load_steps={n} format=3]', "",
           "; GENEROWANY przez art/theme/gen_theme.py – nie edytuj ręcznie. Kolory = tokeny (art/palette.json).", ""]
    out += ext + [""] + ["\n".join([s, ""]) for s in subs] + ["[resource]"] + props + [""]
    (ROOT / "assets/theme/main_theme.tres").write_text("\n".join(out), encoding="utf-8")


def main() -> int:
    (ROOT / "assets/theme").mkdir(parents=True, exist_ok=True)
    for p in write_grids():
        r = subprocess.run([sys.executable, str(ROOT / "tools/art/grid_to_png.py"), str(p), "--preview", "8"],
                           capture_output=True, text=True)
        if r.returncode:
            print(r.stderr, file=sys.stderr)
            return 1
    write_fonts()
    write_theme()
    print(f"Theme HD: {len(NINE)} 9-patchy, main_theme.tres, fonty silkscreen/pixelify.tres")
    return 0


if __name__ == "__main__":
    sys.exit(main())
