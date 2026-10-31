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
def boxed(w: int, h: int, layers: list, center: str, shadow: bool, bevel_top=None, bevel_bottom=None) -> list:
    """layers: [(token, grubość), …] od zewnątrz; bevel_*: (token, grubość) pas pod obramowaniem."""
    W, H = (w + SH, h + SH) if shadow else (w, h)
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
    if shadow:
        for y in range(SH, H):
            for x in range(SH, W):
                if g[y][x] is None:
                    g[y][x] = "ink"
    return g


def stripes() -> list:  # 24×24, paski 45°: void 18 / pause-stripe 6 (kafelek bezszwowy)
    return [["pause-stripe" if (x + y) % 24 < 6 else "void" for x in range(24)] for y in range(24)]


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
    "frame": (boxed(16, 16, INK4, "panel", True, bevel_top=("ash-light", 4)), (6, 8, 10, 10), (SH, SH),
              "Rama pola gry: ink 4, blik ash-light 4 u góry, środek panel, cień 6"),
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
    "plaque_bone": (boxed(12, 12, INK4, "bone", False), (4, 4, 4, 4), (0, 0), "PausedBadge: bone, ink 4"),
    "stripes_pause": (stripes(), (0, 0, 0, 0), (0, 0), "wzór pauzy 45° – TextureRect Tile"),
    "checker": (checker(), (0, 0, 0, 0), (0, 0), "szachownica pod nakładkami – Tile"),
}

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


def write_fonts() -> None:
    (ROOT / "assets/fonts/silkscreen.tres").write_text(
        '[gd_resource type="FontVariation" load_steps=3 format=3]\n\n'
        '[ext_resource type="FontFile" path="res://assets/fonts/Silkscreen-Regular.ttf" id="1_base"]\n'
        '[ext_resource type="FontFile" path="res://assets/fonts/PixelifySans-Variable.ttf" id="2_fallback"]\n\n'
        "[resource]\n"
        "fallbacks = Array[Font]([ExtResource(\"2_fallback\")])\n"
        'base_font = ExtResource("1_base")\n', encoding="utf-8")
    (ROOT / "assets/fonts/pixelify.tres").write_text(
        '[gd_resource type="FontVariation" load_steps=2 format=3]\n\n'
        '[ext_resource type="FontFile" path="res://assets/fonts/PixelifySans-Variable.ttf" id="1_base"]\n\n'
        "[resource]\n"
        'base_font = ExtResource("1_base")\n', encoding="utf-8")


def write_theme() -> None:
    ext = ['[ext_resource type="FontVariation" path="res://assets/fonts/silkscreen.tres" id="f_silk"]',
           '[ext_resource type="FontVariation" path="res://assets/fonts/pixelify.tres" id="f_body"]']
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
    sbflat("sb_focus", border="bone", bw=3)
    sbflat("sb_field", bg="void-2", border="ink", bw=4)
    sbflat("sb_empty")

    props = [
        "default_font = ExtResource(\"f_silk\")",
        "default_font_size = 16",
        # Label (domyślny = hd-label)
        f"Label/colors/font_color = {col('bone')}",
        f"Label/colors/font_shadow_color = {col('ink')}",
        "Label/constants/shadow_offset_x = 0", "Label/constants/shadow_offset_y = 0",
        "Label/font_sizes/font_size = 16",
        'Label/fonts/font = ExtResource("f_silk")',
        # Style hd-*
        'LabelTimer/base_type = &"Label"', f"LabelTimer/colors/font_color = {col('bone')}",
        f"LabelTimer/colors/font_shadow_color = {col('ink')}",
        "LabelTimer/constants/shadow_offset_x = 4", "LabelTimer/constants/shadow_offset_y = 4",
        "LabelTimer/font_sizes/font_size = 64", 'LabelTimer/fonts/font = ExtResource("f_silk")',
        'LabelPlaque/base_type = &"Label"', f"LabelPlaque/colors/font_color = {col('bone')}",
        "LabelPlaque/font_sizes/font_size = 32", 'LabelPlaque/fonts/font = ExtResource("f_silk")',
        'LabelTitle/base_type = &"Label"', f"LabelTitle/colors/font_color = {col('bone')}",
        "LabelTitle/font_sizes/font_size = 24", 'LabelTitle/fonts/font = ExtResource("f_silk")',
        'LabelLabel/base_type = &"Label"', f"LabelLabel/colors/font_color = {col('bone')}",
        "LabelLabel/font_sizes/font_size = 16", 'LabelLabel/fonts/font = ExtResource("f_silk")',
        'LabelBody/base_type = &"Label"', f"LabelBody/colors/font_color = {col('bone-shade')}",
        "LabelBody/constants/line_spacing = 6",
        "LabelBody/font_sizes/font_size = 22", 'LabelBody/fonts/font = ExtResource("f_body")',
        'LabelMuted/base_type = &"Label"', f"LabelMuted/colors/font_color = {col('flesh')}",
        "LabelMuted/font_sizes/font_size = 16", 'LabelMuted/fonts/font = ExtResource("f_silk")',
        'LabelAlarm/base_type = &"Label"', f"LabelAlarm/colors/font_color = {col('alarm')}",
        "LabelAlarm/font_sizes/font_size = 16", 'LabelAlarm/fonts/font = ExtResource("f_silk")',
        # Panele
        'Panel/styles/panel = SubResource("sb_panel")',
        'PanelContainer/styles/panel = SubResource("sb_panel")',
        'PanelPermanent/base_type = &"PanelContainer"', 'PanelPermanent/styles/panel = SubResource("sb_panel_perm")',
        'PanelDark/base_type = &"PanelContainer"', 'PanelDark/styles/panel = SubResource("sb_panel_dark")',
        'PanelPlaque/base_type = &"PanelContainer"', 'PanelPlaque/styles/panel = SubResource("sb_plaque")',
        'PanelFrame/base_type = &"Panel"', 'PanelFrame/styles/panel = SubResource("sb_frame")',
        'PanelField/base_type = &"Panel"', 'PanelField/styles/panel = SubResource("sb_field")',
        'PausedBadge/base_type = &"PanelContainer"', 'PausedBadge/styles/panel = SubResource("sb_badge")',
        # Przyciski
        f"Button/colors/font_color = {col('bone')}", f"Button/colors/font_hover_color = {col('bone')}",
        f"Button/colors/font_pressed_color = {col('bone')}", f"Button/colors/font_focus_color = {col('bone')}",
        f"Button/colors/font_hover_pressed_color = {col('bone')}",
        f"Button/colors/font_disabled_color = {col('flesh-dark')}",
        "Button/font_sizes/font_size = 24", 'Button/fonts/font = ExtResource("f_silk")',
        'Button/styles/normal = SubResource("sb_btn")', 'Button/styles/hover = SubResource("sb_btn_hover")',
        'Button/styles/pressed = SubResource("sb_btn_pressed")',
        'Button/styles/hover_pressed = SubResource("sb_btn_pressed")',
        'Button/styles/disabled = SubResource("sb_btn_disabled")', 'Button/styles/focus = SubResource("sb_focus")',
        'ButtonPrimary/base_type = &"Button"', 'ButtonPrimary/styles/normal = SubResource("sb_btn")',
        'ButtonSecondary/base_type = &"Button"', 'ButtonSecondary/styles/normal = SubResource("sb_btn2")',
        'ButtonSecondary/styles/hover = SubResource("sb_btn2_hover")',
        'ButtonLg/base_type = &"Button"', "ButtonLg/font_sizes/font_size = 32",
        # Paski
        'ProgressBar/styles/background = SubResource("sb_meter_bg")',
        'ProgressBar/styles/fill = SubResource("sb_fill_sand")',
        f"ProgressBar/colors/font_color = {col('bone')}", "ProgressBar/font_sizes/font_size = 16",
        'MeterSand/base_type = &"ProgressBar"', 'MeterSand/styles/fill = SubResource("sb_fill_sand")',
        'MeterBlood/base_type = &"ProgressBar"', 'MeterBlood/styles/fill = SubResource("sb_fill_blood")',
        'MeterGrace/base_type = &"ProgressBar"', 'MeterGrace/styles/fill = SubResource("sb_fill_grace")',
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
