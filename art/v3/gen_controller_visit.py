#!/usr/bin/env python3
"""WIZYTA KONTROLERA – stempel i druk (Grafik, 24.12.2026 – ROBOCZE).

  stamp  assets/ui/stamp/controller_stamp_{pl,en}.png 960×474 – „KONTROLA” / „AUDIT”: ramka, krój szablonowy, przetarcia
         i podwójna linia jak `undevil_stamp` i `report_torn_stamp` (pod słowem bez „INC.”), tusz na ciemne tło (logo w menu).
  form   assets/ui/form/controller_form.png 1040×800 – protokół (wersja B): papier, pasek i brzegi druków wyboru
         (gen_choice_sheet), okno na zdjęcie, duże pole pieczątki. Bez tekstów. Współrzędne = scripts/ui/controller_form.gd.

Użycie: python3 art/v3/gen_controller_visit.py [stamp form]
"""
import sys

import numpy as np

W, H = 1040, 800  # = ControllerForm.SIZE
PHOTO = (28, 72, 300, 354)  # jak ChoiceSheet.PHOTO
FIELD = (170, 392, 870, 752)  # = ControllerForm.FIELD
RULE = 372
WORDS = {"pl": "KONTROLA", "en": "AUDIT"}


def build_stamp():
    import gen_undevil_stamp as g

    def mask(word, cw, ch, box):
        x0, y0, x1, y1 = box
        h = y1 - y0
        m = g._text(word, "BlackOpsOne-Regular.ttf", (x0, y0, x1, y0 + h * 0.69), cw, ch, 14)
        for t, b in ((0.80, 0.875), (0.915, 0.94)):  # linie jak w gen_summary_art.build_torn
            m = np.maximum(m, g._poly([(x0, y0 + h * t), (x1, y0 + h * t), (x1, y0 + h * b), (x0, y0 + h * b)], cw, ch))
        return m

    w, h = 960, 474
    for loc, word in WORDS.items():
        g.sign_mask = lambda cw, ch, box, t=word: mask(t, cw, ch, box)
        rgb, a = g.imprint(w, h, (8, 8, w - 8, h - 8), True, 47, g.INK_DARK)
        g.save(f"controller_stamp_{loc}.png", rgb, a)


def build_form():
    import gen_fate_decree as fd
    import gen_level_orders as lo
    import gen_machine_sheet as ms
    import gen_work_form as wf

    class Sheet(ms.Sheet):
        def __init__(self, seed):
            super(ms.Sheet, self).__init__(W, seed, False)
            self.HT, self.HB = H, -60

    wf.XM = 22
    fd.PHOTO = PHOTO

    def marks(d):
        d.rectangle([wf.XM + 6, RULE, W - 22, RULE + 1], fill=wf.PRINT + (210,))
        wf.Form._dashes(d, *FIELD)

    paper = Sheet(1013).paper(H)
    ms.worn(paper, marks, 1022)
    fd.window(paper, 1024)
    lo.torn_ends(paper, 53, 0.7).save(fd.OUT / "controller_form.png", optimize=True)
    print("controller_form.png")


if __name__ == "__main__":
    for k in sys.argv[1:] or ["stamp", "form"]:
        {"stamp": build_stamp, "form": build_form}[k]()
