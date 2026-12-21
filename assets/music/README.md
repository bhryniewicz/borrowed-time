# Muzyka (`assets/music/`)

Robocze (M12, Animator – Q-216/Q-223). 4 pętle per ekran, generowane: `python3 art/audio/gen_sfx.py --music` (koder: natywny Vorbis z `ffmpeg`; lepszy koder – Q-009).
Format: OGG Vorbis stereo (kanały identyczne), 44,1 kHz, szczyt −12 dBFS, 12–16 s. Pętla ustawiona w imporcie (`loop=true` w `.ogg.import`); szew policzony w generatorze (bufor kołowy, całkowite okresy dronów).

Ekran → pętla: `data/audio.json → screen_music` (`AudioHub.music_for`). Lista: `docs/grafika/dzwiek.md`.

| id | długość | ekrany |
| --- | --- | --- |
| `menu_loop` | 16 s | ostrzeżenie, intro, menu główne, napisy |
| `cellar_loop` | 12 s | Piwnica |
| `backroom_loop` | 14 s | Zaplecze, Lada, Haki, Kaplica, Chór, Alembik |
| `summary_loop` | 16 s | podsumowanie życia, Drzewo Blizn, odblokowanie/wybór postaci, Pakt |

## Muzyka rozgrywki – próby (21.12.2026)

`game_loop_a.ogg` (A: klawesyn, kontrabas pizzicato, miotełki, dzwony rurowe; 96 BPM, d-moll, 80 s) i `game_loop_b.ogg`
(B: organy cicho, bas, funk na werblu/hi-hacie, chór „aah”; 100 BPM, c-moll, 76,8 s) – `python3 tools/audio/gen_music.py`.
Gra gra A: `data/audio.json → music.cellar_loop.file`; przełącznik na B – zmiana tej jednej ścieżki na `game_loop_b.ogg`.
Stara `cellar_loop.ogg` zostaje na dysku.
