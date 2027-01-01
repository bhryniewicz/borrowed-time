# Muzyka (`assets/music/`)

Tylko muzyka rozgrywki (Piwnica). Stare pętle (menu, Zaplecze, podsumowanie, dawna Piwnica) usunięte 24.12.2026 na
prośbę autora – te ekrany są na razie ciche: `data/audio.json → screen_music` = `silence`.
Ekran bez wpisu w `screen_music` nie zmienia muzyki (np. Ustawienia).

## Próby (21.12.2026)

`game_loop_a.ogg` (A: klawesyn, kontrabas pizzicato, miotełki, dzwony rurowe; 96 BPM, d-moll, 80 s) i `game_loop_b.ogg`
(B: organy cicho, bas, funk na werblu/hi-hacie, chór „aah”; 100 BPM, c-moll, 76,8 s) – `python3 tools/audio/gen_music.py`.
Gra gra A: `data/audio.json → music.cellar_loop.file`; przełącznik na B – zmiana tej jednej ścieżki na `game_loop_b.ogg`.
Pętla ustawiona w imporcie (`loop=true` w `.ogg.import`).

## Ścieżka dźwiękowa (01.01.2027)

Autor: „może jakiś taki soundtrack trzeba byłoby dodać”. Robocze, nikt ich jeszcze nie odsłuchał.
`python3 tools/audio/gen_soundtrack.py [menu prep battle boss event] [--preview DIR]` (instrumenty z `gen_music.py`):
`menu_loop` (96 s), `prep_loop` (sala / przygotowanie, 80 s), `battle_loop` (fala, 85,7 s), `boss_loop` (83,5 s),
`event_loop` (eventy, Sklep, wybór drzwi, 85,7 s). Po imporcie `loop=true` w `.ogg.import` (domyślnie false!).
Która kiedy: `data/audio.json → phase_music` (faza → pętla, boss) i `screen_music` (menu); `cellar_loop` (próba A)
zostaje jako zapas na wejście do gry poza życiem. Przenikanie: `data/balance.json → audio.crossfade_s` (1,5 s, płynnie).
`event_loop` ma `over_beds` – gra także pod tłem zakładki (Sklep, event); pozostałe pętle zakładka dalej wycisza.
Menu znów ma muzykę (24.12 było wyciszone) – powrót do ciszy: `screen_music.main_menu` = `silence`.
