"""Generator Theme HD: siatki 9-patchy (art/src/theme_9p_*.json) → PNG (assets/theme/9p_*.png),
fonty (assets/fonts/silkscreen.tres, pixelify.tres) i assets/theme/main_theme.tres.

Kolory WYŁĄCZNIE z assets/palette/palette.json (generowany z tokens.json przez tools/sync_palette.py) –
w .tres trafiają dokładne wartości tokenów. Nie edytuj wygenerowanych plików ręcznie: zmień ten skrypt.

ROBOCZE (D53): rozmiary 9-patchy. Ramka 4 px `ink` + wewnętrzna ramka 3 px + środek 4 px,
twardy cień 6 px `ink` wtopiony w teksturę (prawo-dół, `expand_margin` 6) – patrz docs/grafika/typografia.md
i docs/grafika/01_przeniesienie_do_godota.md §3.

Użycie: python3 art/theme/gen_theme.py   (potem: godot --headless --import)
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
PAL = json.loads((ROOT / "assets/palette/palette.json").read_text(encoding="utf-8"))["colors"]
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
    "meter_thin": (boxed(6, 6, [("ink", 2)], "void", False), (2, 2, 2, 2), (0, 0),
                   "Cienki pasek (.cl-cap .bar, .cl-streak): ink 2, tło void"),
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
    # ---- M2: Piwnica (ściana, posadzka, Maszyny) – CSS makiety ScreenCellar / bundle.css systemu
    "wave": (boxed(12, 12, [("ink", 3), ("panel", 2)], "void", 3), (5, 5, 8, 8), (3, 3),
             "Pasek fali NEXT WAVE (.cl-wave) i plakietka wyceny (.cl-val): void, ink 3, ramka panel 2, cień 3"),
    "meter_thin_dark": (boxed(6, 6, [("ink", 2)], "void-2", False), (2, 2, 2, 2), (0, 0),
                        "Pasek fali (.cl-wave .bar): ink 2, tło void-2"),
    # ---- M3: Koniec życia (ScreenLifeSummary) i Drzewo Blizn (ScreenScarTree) – CSS makiet systemu
    "tip": (boxed(18, 18, [("void", 3)], "bone", 3, bevel_top=("scab", 3), bevel_bottom=("bone-shade", 3)),
            (3, 6, 6, 9), (3, 3),
            "Dymki Piwnicy i panelu (24.12.2026): karteczka jak druki firmy – papier bone, pasek scab u góry"),
    # M4 – Lada, Zaplecze, kryształy, chipy, kary (CSS makiet ScreenDemonCounter/ScreenBackroom, bundle.css)
    "penalty": (boxed(8, 8, [("void", 2)], "scab", False), (2, 2, 2, 2), (0, 0),
                "PenaltyBadge – plakietka kary w HUD (RoomsPanel): scab z obrysem void 2 (12×10 ×2)"),
    # M4 faza B – sceny Lady, Zaplecza i Kaplicy (CSS makiet: .rm-ptag, .rm-offer, .rm-part.given, .stamp, .ov-badge--run)
    "offer": (boxed(24, 24, INK4 + [("scab", 3)], "void-2", True), (7, 7, 13, 13), (SH, SH),
              "Karta towaru Lady / okno Klucza (.rm-offer): void-2, ink 4, wewn. scab 3, cień 6"),
    # M6 – Ocaleni, Chór, Alembik, pomocnicy (karta SURVIVOR .cl-surv, nagłówek grace .rm-wall--grace)
    # M7 – Hakownia i Piec (.rm-card.tro, .rm-card.rare/.on, .rm-sum, .rm-drop, .rm-bang – makieta ScreenHooks)
    # M11 – Postacie i wybór Paktu (bundle.css .bt-ch*, makiety ScreenCharacterSelect/Unlock/PactChoice)
    "chip_scab": (boxed(10, 10, [("ink", 3), ("scab", 2)], "void", False), (5, 5, 5, 5), (0, 0),
                  "Żeton górnego paska (.cs-chip, .pc-chip): void, ink 3, scab 2"),
    "chip_panel": (boxed(10, 10, [("ink", 3), ("panel", 2)], "void", False), (5, 5, 5, 5), (0, 0),
                   "Tag postaci / warunek / żeton neutralny (.bt-chtag, .bt-chgoal, .pc-chip.neutral): void, ink 3, panel 2"),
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
})


LETTERS = json.loads((ROOT / "assets/palette/palette.json").read_text(encoding="utf-8"))["letters"]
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


def write_png(src: dict) -> None:
    rows = src["frames"][0]
    im = Image.new("RGBA", (len(rows[0]), len(rows)))
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if src["legend"][c]:
                h = PAL[src["legend"][c]].lstrip("#")
                im.putpixel((x, y), (*(int(h[i:i + 2], 16) for i in (0, 2, 4)), 255))
    out = ROOT / src["out"]
    if out.exists() and Image.open(out).convert("RGBA").tobytes() == im.tobytes():
        return  # bez zmian – nie ruszaj pliku
    im.save(out)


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


def label_tip(name: str, px: int) -> list:
    """Tekst dymku: krój druków (Special Elite) tuszem na papierze; nagłówek – gruby odcisk."""
    font = "f_type_bold" if name.endswith("Head") else "f_type"
    return [f'{name}/base_type = &"Label"', f"{name}/colors/font_color = {col('void')}",
            f"{name}/colors/font_shadow_color = Color(0, 0, 0, 0)",
            f"{name}/constants/line_spacing = 0", f"{name}/constants/outline_size = 0",
            f"{name}/font_sizes/font_size = {px}", f'{name}/fonts/font = ExtResource("{font}")']


def write_theme() -> None:
    ext = ['[ext_resource type="FontVariation" path="res://assets/fonts/silkscreen.tres" id="f_silk"]',
           '[ext_resource type="FontVariation" path="res://assets/fonts/pixelify.tres" id="f_body"]',
           '[ext_resource type="FontVariation" path="res://assets/fonts/typewriter.tres" id="f_type"]',
           '[ext_resource type="FontVariation" path="res://assets/fonts/typewriter_bold.tres" id="f_type_bold"]']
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

    def sbflat(sid, bg=None, border=None, bw=0, content=(0, 0, 0, 0), widths=None):
        # widths = (left, top, right, bottom) – krawędź tylko z wybranych stron (domyślnie bw z każdej)
        lines = [f'[sub_resource type="StyleBoxFlat" id="{sid}"]']
        for k, v in zip(("left", "top", "right", "bottom"), content):
            lines.append(f"content_margin_{k} = {float(v)}")
        lines.append(f"bg_color = {col(bg)}" if bg else "draw_center = false")
        if border:
            for k, w in zip(("left", "top", "right", "bottom"), widths or (bw, bw, bw, bw)):
                lines.append(f"border_width_{k} = {w}")
            lines.append(f"border_color = {col(border)}")
        lines.append("anti_aliasing = false")
        subs.append("\n".join(lines))
        return sid

    P16 = (16, 16, 16, 16)
    BTN = (16, 12, 16, 12)
    BTN_P = (18, 14, 14, 10)  # wciśnięty: treść +2,+2
    sbt("sb_panel", "panel", P16)
    sbt("sb_meter_thin", "meter_thin")
    sbt("sb_btn", "button_primary", BTN)
    sbt("sb_btn_hover", "button_primary_hover", BTN)
    sbt("sb_btn_pressed", "button_primary_pressed", BTN_P)
    sbt("sb_btn_disabled", "button_disabled", BTN)
    sbt("sb_meter_bg", "meter")
    sbt("sb_fill_sand", "meter_fill_sand")
    sbt("sb_fill_blood", "meter_fill_blood")
    sbt("sb_fill_grace", "meter_fill_grace")
    # M2: Piwnica (ściana, posadzka, Maszyny, ekran Budowy)
    sbt("sb_pull", "tip", (9, 7, 9, 6))
    sbt("sb_wave", "wave", (8, 4, 8, 6))
    sbt("sb_meter_dark", "meter_thin_dark")
    # M3: Koniec życia i Drzewo Blizn (content = padding CSS makiet + krawędzie)
    sbt("sb_tooltip", "tip", (14, 13, 14, 12))  # jeden styl wszystkich dymków
    # M4: Lada, Zaplecze, Kaplica, kryształy, żetony, kary
    sbt("sb_penalty", "penalty", (6, 4, 6, 4))
    sbt("sb_offer", "offer", (23, 21, 23, 21))
    # M11 – Postacie, wybór Paktu
    sbt("sb_chip_scab", "chip_scab", (14, 6, 14, 6))
    sbt("sb_chip_panel", "chip_panel", (10, 4, 10, 4))
    sbflat("sb_focus", border="bone", bw=3)
    sbflat("sb_empty")
    # D239 (14.11): pasek cyklu Maszyny 64×3 – tor `panel` / wypełnienie `flesh`, 1 px cienia `void` u dołu,
    # bez ramki 9-patch (ta wymuszała min. 6 px, a ProgressBar rósł do wysokości fontu)
    sbflat("sb_cycle_bg", bg="panel", border="void", widths=(0, 0, 0, 1))
    sbflat("sb_cycle_fill", bg="flesh", border="void", widths=(0, 0, 0, 1))
    # M12 – menu, ustawienia, intro, pauza, ostrzeżenie
    sbt("sb_slider_track", "slider_track", (0, 12, 0, 12))  # wys. widżetu = content top+bottom (24)
    sbt("sb_slider_fill", "slider_fill", (0, 12, 0, 12))
    sbt("sb_popup", "popup", (8, 8, 8, 8))
    sbt("sb_popup_hover", "popup_hover", (12, 4, 12, 4))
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
        # Panele
        'Panel/styles/panel = SubResource("sb_panel")',
        'PanelContainer/styles/panel = SubResource("sb_panel")',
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
        'MeterCycle/base_type = &"ProgressBar"', 'MeterCycle/styles/background = SubResource("sb_cycle_bg")',
        'MeterCycle/styles/fill = SubResource("sb_cycle_fill")',
        # M2: plakietki i panele Piwnicy
        'PanelPull/base_type = &"PanelContainer"', 'PanelPull/styles/panel = SubResource("sb_pull")',
        'PanelWave/base_type = &"PanelContainer"', 'PanelWave/styles/panel = SubResource("sb_wave")',
        # M3: Koniec życia (ScreenLifeSummary) i Drzewo Blizn (ScreenScarTree)
        'PanelTooltip/base_type = &"PanelContainer"', 'PanelTooltip/styles/panel = SubResource("sb_tooltip")',
        # dymki silnika (`tooltip_text`) – ta sama karteczka
        'TooltipPanel/base_type = &"PopupPanel"', 'TooltipPanel/styles/panel = SubResource("sb_tooltip")',
        *label_tip("TooltipLabel", 20), *label_tip("LabelTip", 20), *label_tip("LabelTipHead", 22),
        # M4 – Lada, Zaplecze, Kaplica (ButtonWarn, ButtonMenu, ButtonPrimary, ButtonLg usunięte 15.11 – przyciski
        # tekstowe to PlaqueButton z tekstur assets/ui/buttons, scripts/ui/plaque_button.gd)
        'PanelPenalty/base_type = &"PanelContainer"', 'PanelPenalty/styles/panel = SubResource("sb_penalty")',
        'PanelOffer/base_type = &"PanelContainer"', 'PanelOffer/styles/panel = SubResource("sb_offer")',
        # M11 – Postacie, wybór Paktu
        'PanelChipScab/base_type = &"PanelContainer"', 'PanelChipScab/styles/panel = SubResource("sb_chip_scab")',
        'PanelChipPanel/base_type = &"PanelContainer"', 'PanelChipPanel/styles/panel = SubResource("sb_chip_panel")',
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
        write_png(json.loads(p.read_text(encoding="utf-8")))
    write_fonts()
    write_theme()
    print(f"Theme HD: {len(NINE)} 9-patchy, main_theme.tres, fonty silkscreen/pixelify.tres")
    return 0


if __name__ == "__main__":
    sys.exit(main())
