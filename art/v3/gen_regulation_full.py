#!/usr/bin/env python3
"""MAKIETA: druki ROZPORZĄDZEŃ na cały ekran (Grafik, 24.12.2026 – ROBOCZE, nie wpięte w grę).

Wyjście: assets/ui/form/regulation_full_{1,2,3}.png 600×840, bez tekstów i cienia – papier, bordowy pasek, wyrwana góra
i dół jak druki rodziny (gen_machine_sheet); po lewej przezroczyste okno na zdjęcie, dwie kreski działów z pionową
między TRACISZ | ZYSKUJESZ i przerywane pole pieczątki. Współrzędne = scripts/ui/regulation_sheet.gd.
Użycie: python3 art/v3/gen_regulation_full.py
"""
import gen_fate_decree as fd
import gen_level_orders as lo
import gen_machine_sheet as ms
import gen_work_form as wf

W, H = 600, 840  # = RegulationSheet.SIZE
PHOTO = (28, 72, 300, 354)  # = RegulationSheet.PHOTO
FIELD = (170, 656, 430, 790)  # = RegulationSheet.FIELD
RULES = (368, 636)
MID = (300, 382, 624)  # pionowa kreska między kolumnami: x, y od–do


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
        d.rectangle([MID[0], MID[1], MID[0] + 1, MID[2]], fill=wf.PRINT + (150,))
        wf.Form._dashes(d, *FIELD)

    for n in (1, 2, 3):
        seed = 900 + n * 23
        paper = Sheet(seed).paper(H)
        ms.worn(paper, marks, seed + 9)
        fd.window(paper, seed + 11)
        lo.torn_ends(paper, seed % 97 + 10, 0.7).save(fd.OUT / f"regulation_full_{n}.png", optimize=True)
        print(f"regulation_full_{n}.png")


if __name__ == "__main__":
    main()
