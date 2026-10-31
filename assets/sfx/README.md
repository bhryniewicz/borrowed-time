# Efekty dźwiękowe (`assets/sfx/`)

Generowane – **nie edytuj WAV ręcznie**. Źródło: `tools/audio/src/sfx/<id>.json`, generator: `python3 tools/audio/sfx.py --all` (opis w `tools/audio/README.md`).
Format: WAV mono, 44,1 kHz, 16 bit. Szczyt ustawiony per efekt (`peak_db`): UI ciszej (-9…-15 dBFS), uderzenia -1 dBFS – głośności są już względnie wyrównane, w grze wystarczy wspólna szyna `SFX`.

Tryb „Krew: ograniczona”: zamiast `kill` graj `kill_reduced`, zamiast `sacrifice` – `sacrifice_reduced`.
`alarm` to pętla 0,5 s: w imporcie WAV ustaw *Loop Mode = Forward* (`edit/loop_mode=2`, `loop_begin=0`, `loop_end=-1`). Reszta bez pętli.
`wheel_tick`, `tick`, `demon_speak_*` są krótkie, do wielokrotnego odtwarzania (warto lekko losować `pitch_scale` 0,95–1,05).

| id | długość | szczyt | przeznaczenie |
| --- | --- | --- | --- |
| `alarm` | 0.50 s | -3 dBFS | alarm mało piasku – PĘTLA (loop forward) |
| `backfire` | 0.93 s | -1 dBFS | hazard się mści / pęknięcie klepsydry |
| `build` | 0.80 s | -3 dBFS | zbudowanie pułapki w gnieździe |
| `card_flip` | 0.10 s | -6 dBFS | odkrycie Karty Losu |
| `card_rare` | 2.85 s | -2 dBFS | rzadka Karta Losu (przed odkryciem) |
| `convert` | 2.87 s | -2 dBFS | nawrócenie Ocalałego |
| `death` | 3.66 s | -1 dBFS | koniec piasku → Między życiami |
| `demon_speak_1` | 0.16 s | -6 dBFS | blip tekstu demona (losuj 1–3) |
| `demon_speak_2` | 0.18 s | -6 dBFS | blip tekstu demona |
| `demon_speak_3` | 0.15 s | -6 dBFS | blip tekstu demona |
| `dice_roll` | 0.91 s | -4 dBFS | rzut kośćmi |
| `drum_click` | 0.09 s | -4 dBFS | bęben – pusty klik (ocalał) |
| `drum_spin` | 0.85 s | -5 dBFS | Ruletka/bęben – obrót |
| `envelope_open` | 0.45 s | -5 dBFS | otwarcie Koperty |
| `gunshot` | 1.16 s | -1 dBFS | bęben – strzał |
| `helper_join` | 1.36 s | -3 dBFS | pomocnik (Kat/Spowiednik) dołącza |
| `key_unlock` | 0.54 s | -3 dBFS | klucz / odblokowanie |
| `kill` | 0.67 s | -1 dBFS | zabicie ofiary (krew pełna) |
| `kill_reduced` | 0.29 s | -1 dBFS | zabicie ofiary (krew ograniczona) |
| `lose` | 1.10 s | -2 dBFS | przegrana zakładu |
| `perk_buy` | 0.44 s | -4 dBFS | zakup perka za Blizny |
| `repair` | 0.65 s | -3 dBFS | naprawa pułapki |
| `sacrifice` | 1.63 s | -1 dBFS | ofiara z części (krew pełna) |
| `sacrifice_reduced` | 1.56 s | -1 dBFS | ofiara z części (krew ograniczona) |
| `sand_gain` | 0.30 s | -5 dBFS | zysk piasku |
| `sand_loss` | 0.41 s | -5 dBFS | strata piasku |
| `soul_sell` | 2.45 s | -2 dBFS | sprzedaż duszy |
| `survive` | 1.97 s | -3 dBFS | ocalenie ofiary |
| `tick` | 0.03 s | -6 dBFS | tykanie klepsydry (co sekundę / przy upływie piasku) |
| `trap_pendulum` | 0.72 s | -1 dBFS | Wyrok – wahadło |
| `trap_scale` | 0.94 s | -3 dBFS | Próba – szale |
| `trap_trapdoor` | 1.02 s | -1 dBFS | Wyrok/Próba – zapadnia |
| `tutorial_pop` | 0.09 s | -9 dBFS | podpowiedź samouczka |
| `ui_back` | 0.08 s | -9 dBFS | wstecz / anuluj |
| `ui_click` | 0.04 s | -9 dBFS | przycisk |
| `ui_hover` | 0.04 s | -15 dBFS | najechanie na przycisk |
| `wheel_tick` | 0.02 s | -8 dBFS | koło – jedno tyknięcie (powtarzać) |
| `win` | 1.36 s | -2 dBFS | wygrana zakładu |
