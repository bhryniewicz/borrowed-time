#!/usr/bin/env python3
"""WIZYTA KONTROLERA – druk (Grafik, 24.12.2026 – ROBOCZE).

  form   assets/ui/form/controller_form.png 1040×800 – protokół (wersja B): papier, pasek i brzegi druków wyboru
         (gen_choice_sheet), okno na zdjęcie, duże pole pieczątki. Bez tekstów. Współrzędne = scripts/ui/controller_form.gd.
Odcisk (melonik i okulary): gen_stamp_signs.py.

Użycie: python3 art/v3/gen_controller_visit.py
"""
W, H = 1040, 800  # = ControllerForm.SIZE
PHOTO = (28, 72, 300, 354)  # jak ChoiceSheet.PHOTO
FIELD = (170, 392, 870, 752)  # = ControllerForm.FIELD
RULE = 372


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
    build_form()
