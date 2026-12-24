# Muzyka (`assets/music/`)

Tylko muzyka rozgrywki (Piwnica). Stare pętle (menu, Zaplecze, podsumowanie, dawna Piwnica) usunięte 24.12.2026 na
prośbę autora – te ekrany są na razie ciche: `data/audio.json → screen_music` = `silence`.
Ekran bez wpisu w `screen_music` nie zmienia muzyki (np. Ustawienia).

## Próby (21.12.2026)

`game_loop_a.ogg` (A: klawesyn, kontrabas pizzicato, miotełki, dzwony rurowe; 96 BPM, d-moll, 80 s) i `game_loop_b.ogg`
(B: organy cicho, bas, funk na werblu/hi-hacie, chór „aah”; 100 BPM, c-moll, 76,8 s) – `python3 tools/audio/gen_music.py`.
Gra gra A: `data/audio.json → music.cellar_loop.file`; przełącznik na B – zmiana tej jednej ścieżki na `game_loop_b.ogg`.
Pętla ustawiona w imporcie (`loop=true` w `.ogg.import`).
