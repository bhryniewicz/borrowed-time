#!/usr/bin/env python3
"""MAKIETA: wspólny druk wyboru na cały ekran – perk, Ocalony, rozporządzenie, piętro (Grafik, 24.12.2026 – ROBOCZE).

Wyjście: assets/ui/form/choice_sheet_{1,2,3}.png 600×840, bez tekstów i cienia – papier, bordowy pasek, wyrwana góra
i dół jak druki rodziny (gen_machine_sheet); po lewej przezroczyste okno na zdjęcie, dwie kreski działów i przerywane
pole pieczątki; `choice_sheet_fog.png` – mgła pod pikselową ikonę. Współrzędne = scripts/ui/choice_sheet.gd.
Użycie: python3 art/v3/gen_choice_sheet.py
"""
import numpy as np
from PIL import Image

import gen_fate_decree as fd
import gen_level_orders as lo
import gen_machine_sheet as ms
import gen_perk_pick as pp
import gen_work_form as wf

W, H = 600, 840  # = ChoiceSheet.SIZE
PHOTO = (28, 72, 300, 354)  # = ChoiceSheet.PHOTO
FIELD = (170, 656, 430, 790)  # = ChoiceSheet.FIELD
RULES = (368, 636)


class Sheet(ms.Sheet):
    def __init__(self, seed):
        super(ms.Sheet, self).__init__(W, seed, False)
        self.HT, self.HB = H, -60  # bez linijek i stopki


def main():
    wf.XM = 22
    fd.PHOTO = PHOTO  # wydarte okno liczy ta sama funkcja co na drukach 13-n

    def marks(d):
        for y in RULES:
            d.rectangle([wf.XM + 6, y, W - 22, y + 1], fill=wf.PRINT + (210,))
        wf.Form._dashes(d, *FIELD)

    for n in (1, 2, 3):
        seed = 900 + n * 23
        paper = Sheet(seed).paper(H)
        ms.worn(paper, marks, seed + 9)
        fd.window(paper, seed + 11)
        lo.torn_ends(paper, seed % 97 + 10, 0.7).save(fd.OUT / f"choice_sheet_{n}.png", optimize=True)
        print(f"choice_sheet_{n}.png")
    fog = pp.backdrop(PHOTO[2] - PHOTO[0], PHOTO[3] - PHOTO[1], 907)
    Image.fromarray((fog * 255 + 0.5).astype(np.uint8), "RGB").save(fd.OUT / "choice_sheet_fog.png", optimize=True)


if __name__ == "__main__":
    main()
