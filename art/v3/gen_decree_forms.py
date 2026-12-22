#!/usr/bin/env python3
"""Druki ROZPORZĄDZEŃ (dawny wybór Kajdan, autor 23.12.2026) – części, których nie ma druk wyboru losu Ocalonego.
ROBOCZE, proceduralnie; papier i strona druku = gen_work_form.py (`form_choice_page`).

Wynik:
  assets/ui/form/form_decree_foot.png         – stopka 430×160 jak `form_choice_foot`, z węższym polem pieczątki
                                               (mieści się obok niego „PRZYJĘTO DO WIADOMOŚCI” / „ACKNOWLEDGED”),
  assets/ui/form/form_photo_decree_frame.png  – sama odbitka 346×290: ramka, winieta i zszywki z pustym oknem;
                                               gra wkłada pod nią wycinek ikony rozporządzenia.

Uruchom: python3 art/v3/gen_decree_forms.py
"""
import numpy as np
from PIL import Image, ImageDraw

import gen_work_form as wf


class DecreeForm(wf.Form):
    FIELD = (196, 124)  # DecreeForm.FIELD_SIZE (scripts/ui/decree_form.gd)

    def save_foot(self):
        h = self.HT + self.ROWS * self.HM + self.HB
        full = self.paper(h)
        foot = full.crop((0, h - self.HB + self.SEAM, self.W, h))
        self._match(Image.open(wf.FORM / "form_choice_page.png"), foot)
        foot.save(wf.FORM / "form_decree_foot.png", optimize=True)


def frame():
    """Odbitka jak gen_work_form.photo(), okno przezroczyste; winieta = czerń z alfą."""
    (w, h), b = wf.PHOTO, wf.BORDER
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    vig = np.clip(np.hypot((xx / w - 0.5) * 1.5, (yy / h - 0.5) * 1.5) - 0.45, 0, 1)
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = (10, 8, 12)
    out[..., 3] = (vig * 0.75 * 255).astype(np.uint8)
    img = Image.fromarray(out, "RGBA")
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, w - 1, h - 1], outline=(222, 208, 200, 255), width=b)
    d.rectangle([0, 0, w - 1, h - 1], outline=(120, 96, 90, 255), width=1)
    d.rectangle([b, b, w - 1 - b, h - 1 - b], outline=(10, 8, 12, 255), width=1)
    for sx in (w * 0.22, w * 0.78):
        d.line([(sx - 9, 4), (sx + 9, 3)], fill=(60, 60, 70, 255), width=3)
        d.line([(sx - 8, 3), (sx + 8, 2)], fill=(200, 200, 212, 255), width=1)
    img.save(wf.FORM / "form_photo_decree_frame.png", optimize=True)


if __name__ == "__main__":
    DecreeForm(430, 73, True).save_foot()
    frame()
