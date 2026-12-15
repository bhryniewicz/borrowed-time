---
name: project-badanie-pierwsze-10-minut
description: Badanie 2026-11-28 (worktree `dynamika`) – jak 8 gier wprowadza mechaniki w 1. runie i 3 pierwszych runach; diagnoza naszego wejścia (INTRO 14 okien, brak bramkowania w kodzie), P1–P8, P-121; otwarte pytania
metadata:
  type: project
---

Raport: `docs/research/tematy/2026-11-28_pierwsze_10_minut.md` (worktree `/Users/bartoszhryniewicz/Downloads/borrowed-time-dynamika`, gałąź `dynamika`); nowa karta `gry/cookie-clicker.md`; sekcje „Pierwsze 10 minut (2026-11-28)” w `balatro`, `cloverpit`, `luck-be-a-landlord`, `vampire-survivors`, `brotato`, `peglin`, `dome-keeper`; INDEKS; linia w STAN; **P-121** w `DECYZJE.md` §7 (po P-119; P-120 zarezerwowane przez innego agenta). Zlecenie autora 28.11 przez Reżysera: kolejność odkrywania mechanik w 3 pierwszych życiach, cele czasowe, 5–8 propozycji, bez grafik.

**Kluczowe ustalenie o naszej grze:** harmonogram odsłaniania z `mechaniki/14` §2.2 (`ui_unlocked` / `tab_unlocked`) **nie istnieje w kodzie** – grep `scripts/` pusty; jedyne bramki to `envelopes.fine_print_first_s` 300 i cele postaci; INTRO (D250) = 14 okien modalnych, ~15 systemów przed pierwszym kliknięciem; 90 wpisów / 158 kroków okien; nowicjusz może zobaczyć 40–60 kroków w życiu 1; symulator ma `skip_tutorial = true`, więc wejście nie było mierzone.

**Gatunek:** start = 1 czasownik + 1 waluta + 1 licznik końca; pierwsza decyzja w sekundach, 1 z N ≤ 60 s (LBAL spin 1, Brotato 20 s, VS ≈ 23 s); Balatro 105/150 Jokerów + Red Deck, Blue Deck za 20 odkryć; Brotato 5 postaci + Danger 0, elity od Danger 2, **Chunky za pierwszą śmierć**; CloverPit telefon od 2. terminu, Ankh „die 3 times”, Memory Cards po szufladzie #2; VS etapy za poziom 20/40/60, odblokowanie zaliczane przy śmierci; Dome Keeper Zlecenia po 1. wygranej; LBAL wszystko od startu (skarga o pamięć), Esencje po 7 wygranych; Peglin Cruciball po wygranej (skarga „boring start”); Cookie Clicker Cursor 15 / Grandma 100, Golden Cookie 5–15 min / 13 s. LocalThunk: „extended low-calorie tutorial”, Four Fingers „first moment people understood hook”, Amber Acorn „way too early”; George Fan: 8 słów, „do it once”, pieniądze po 10 poziomach; Kasavin: śmierć „almost look forward to”.

**P1–P8:** INTRO 14 → 4 (wysoki × niski); odsłanianie panelu/pokoi po pierwszym zdarzeniu lub numerze życia, tylko UI (wysoki × średni); „demon otwiera drzwi” – śmierć 1 → Zaplecze, 2 → Lada i pomocnicy, 3 → postać (wysoki × niski); cele życia 1 do pomiaru botem z samouczkiem ON (decyzja ≤ 15 s po INTRO, łup ≤ 0:30, Danina ≥ 70 %, draft ≤ 2:30, śmierć 6–10 min, ≤ 20 kroków okien); `FIRST_TRIAL_RESULT`/`FIRST_LOOT`/`FIRST_PLACE` okno → dymek; Podsumowanie z `NOWE: …`; okna ≤ 2 kroki / 1 zdanie; cel życia 1–3 wypowiedziany przez demona (lekka R3). Kolejność P1+P5+P7 → P4 → P2+P3+P6 (po P-112) → P8.

**Why:** autor po paczce DYNAMIKA chce, by gra z wieloma mechanikami była czytelna od pierwszego życia; P-112 („za dużo mechanik”) i D250 (modalny samouczek) spotykają się właśnie na wejściu.
**How to apply:** przy pytaniach o samouczek/onboarding odsyłać do §2 (4 tabele) i §5; nie proponować nagród mocy za śmierć ani ustawianych pierwszych wyników (F9); odsłanianie = widoczność UI, nigdy `available_actions()`; Rejestr odblokowań (R4) wycofany przez autora – nie wracać; lista życia 1/2/3 zależy od decyzji P-112, co zostaje.

**Otwarte (autor, §9):** INTRO 14 → 4; wdrożyć §2.2; drzwi po śmierci; życie 1 10:00 (D238) czy krótsze (T2 „ok. 3 min” w napięciu z D238); pierwsza Danina 1:30/2:00 po pomiarze; cel wypowiedziany czy cisza; zrzuty: Balatro Game Over, Brotato odblokowania po runie, CloverPit pierwsze 2 min, Peglin pierwsza walka, Cookie Clicker sklep w 1. minucie, VS wybór postaci u nowego gracza. Do Mechanika/Analityka: czy `available_actions()` zawiera zamknięcie okna samouczka (bot z tutorialem ON).

Powiązane: [[project-badanie-dynamika-27-11]], [[project-badanie-notatki-autora-22-11]], [[project-badanie-regrywalnosc]], [[project-badanie-draft-perkow]], [[reference-zrodla-gier]], [[user-autor]].
