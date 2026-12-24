# Pokaz wygranej wielkiego bębna (24.12.2026)

three.js jest tylko aparatem poza grą: gra dostaje taśmy `assets/anim/reels_drum_prize/<nagroda>.png` (220×160 komórek,
komórka = 6 px na ekranie, 30 kl./s, tylko tokeny palety, alfa 0/255, Nearest) i `.tres`.

- `models.js` – bryły symboli z bębna (imadło z sercem, teczka, zegarek, Szef, nóż); 2 jednostki = 1 komórka symbolu
  z `art/v3/gen_drum_symbols.py`, te same rampy barw i kierunek światła.
- `prizes.js` – pięć scen: `update(t)` to czysta funkcja czasu. `T` = zdarzenia (s): `hit` kulminacja, `out` wyjście (tu
  skacze klik), `hold` – klatka, na której stoi schemat, gdy gra rysuje na nim Maszynę.
- `kit.js` – „piksel”: shader zapisuje numer barwy z rampy, numer części i głębię; render ×4, komórka = barwa
  większościowa, obrys `void` na sylwetce i tam, gdzie część zasłania inną. Części ≥ `FX` (światło, iskry) bez obrysu.
- `render.mjs` – Chromium przez Playwright; `pack.py` – atlasy, `.tres`, wpisy `reel_drum_prize_*` w `data/assets.json`.

```
THREE_DIR=<pakiet three 0.170> node render.mjs --out=/tmp/raw [--only=jackpot] [--step=3]     # całość ok. 20 s
python3 pack.py /tmp/raw --arkusz=/tmp/arkusz.png --co=3                                       # podgląd klatek
python3 pack.py /tmp/raw --manifest && godot --headless --import
```

W grze: `scripts/ui/j4/reel_bonus_prize.gd` (lot z bębna, światło, tytuł schematu, tusz Maszyny), wołany przez
`reel_bonus_drum.gd`. Taśmy wczytują się po rzucie i zwalniają po pokazie (naraz jedna: 7–11 MB pamięci).
