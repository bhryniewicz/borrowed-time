#!/usr/bin/env python3
"""Druga kartka raportu po pierwszym bossie głównym (SummaryBossNote), ROBOCZE. Aneks „postaw premię” usunięty 28.12.2026.
  assets/ui/form/summary_boss_note.png  640×600 – miejsce na wpis, kreska i pole pieczątki.
Użycie: python3 art/v3/gen_summary_gamble.py
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
NOTE = (640, 600)  # SummaryBossNote.SIZE
NOTE_RULE_Y = 378  # SummaryBossNote.RULE_Y
NOTE_FIELD = (330, 398, 618, 556)  # SummaryBossNote.FIELD


def boss() -> None:
    import firm_sheet as fs
    w, h = NOTE

    def ink(d):
        fs.rule(d, 28, w - 22, NOTE_RULE_Y)
        fs.field(d, *NOTE_FIELD)

    img = fs.printed(fs.paper(w, h, 163), 177, ink)
    fs.torn(img, 47).save(ROOT / "assets/ui/form/summary_boss_note.png", optimize=True)


if __name__ == "__main__":
    boss()
