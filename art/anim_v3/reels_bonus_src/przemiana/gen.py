#!/usr/bin/env python3
"""Generator animacji PRZEMIANY maszyny (zwykła <-> bonusowa B „Krwawy ołtarz”). Odtwarza wszystko od zera:
  python3 gen.py            – taśmy (tasmy/*.png + tasmy.json), README.md, preview.mp4, sheet.png
  python3 gen.py bez_podgladu
Wejścia (tylko do odczytu): repo /home/user/borrowed-time (art/boczny.png, art/v3/gen_side_panel_v6.py, assets/ui/side_panel/v6,
assets/ui/reels, kit rysunkowy art/anim_v3/reels_src/symbols/kit.py), bonus_art/ (best/side-panel-frame.png, sym_*.png),
klatka gry gra_v3/probny_spin_z_wygrana.mp4. lib/base.py i lib/panels.py to kopie z bonus_art (panel B) z dwiema poprawkami ścieżek."""
import os, sys, shutil
HERE = os.path.dirname(os.path.abspath(__file__))
os.chdir(HERE); sys.path.insert(0, HERE)
args = sys.argv[1:]; sys.argv = sys.argv[:1]
for p in ('tasmy.json',):
    if os.path.exists(p): os.remove(p)
shutil.rmtree('tasmy', ignore_errors=True)
for p in ('tmp/base.npz', 'tmp/elem_frames.npz'):
    if os.path.exists(p): os.remove(p)
import g_common
import g_elem; g_elem.run()          # korona, krata, tabliczka, łańcuchy, idle_medalion (łatki na ramie bonusowej)
import g_cgrid; g_cgrid.run()        # kurtyna_we, kurtyna_wy, pekniecia, final, poswiata (siatka 1/3)
import g_small; g_small.run()        # czaszka_oczy, luk_czaszka, zar_lot, idle_galka, idle_blysk, idle_kropla
import g_readme; g_readme.run()
if 'bez_podgladu' not in args:
    import g_preview; g_preview.render()
