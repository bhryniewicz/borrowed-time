---
name: project-porownanie-wersji-28-11
description: Porównanie 2026-11-28 trzech wersji gry (snapshot-27-11 / dynamika / nowa-gra) w 8 kryteriach 1–5 – suma 17/23/33, rekomendacja „N+” (nowa gra jako rdzeń + transfery ze starej), wariant D1–D7 dla dynamiki, ryzyko refleksu w nowej grze; gdzie leżą liczby
metadata:
  type: project
---

Raport: `docs/research/tematy/2026-11-28_porownanie_wersji.md` w worktree `/Users/bartoszhryniewicz/Downloads/borrowed-time-dynamika` (gałąź `dynamika`; tam też wpis w INDEKS i linia w STAN). Zlecenie autora 28.11 przez Reżysera: „rzetelne porównanie, autor wybierze kierunek”; bez kodu, bez DECYZJE.

**Wynik (1–5; A snapshot / B dynamika / C nowa):** grywalność 2/3/4, regrywalność 2/3/4, hook 2/3/4, głębia vs złożoność 2/2/4, core czas=waluta 3/4/5, gatunek 2/3/4, ryzyko produkcyjne 2/2/4, promo 2/3/4 → **17 / 23 / 33**.

**Liczby, które rozstrzygają:** wygrane A 1/72 (35 min, tylko śnieżka), B 0/90 (Próg 60 wymaga życia 46–55 min przy medianie 8–11; P-118: „problem mechaniki, nie Progu”), C 40 % bot 0,6 s / 23 % bot „ludzki” 1,0–1,5 s / 61 % pełna meta, Kręgi 61→54→47→40→34→29 %. B naprawił rytm (martwe sekundy 41→29 %, czekanie na falę 57→10 %, najdłuższa seria 20→7 s, Kajdany 20/72→44/72), ale życie 50/50 −25 %, Daniny 31–54 %, zakupy w oddechu 0 %, Dźwignia saldo −68…−172 s. C: 25–40 położeń/min (zrzut końca: 206 w 6:50), pula draftu B = stare 64 węzły (+%), C ma 45 przedmiotów / 9 Maszyn / 3 786 linii / 1 test.

**Rekomendacja N+:** nowa gra rdzeniem; transfery ze starej (dane + grafiki, nie systemy): N1 5 postaci jako starty (Maszyna + 1 zasada), N2 Scena Demona r12, N3 Spowiednik + „Passa gracza” dla pomocnika, N4 zakryta Koperta jako 4. slot Lady (E2), N5 wynik = „Lata”, N6 rama panelu/tła, N7 Klauzule, N8 Lustro Blizn później. Jeśli autor wybierze dynamikę: D1 run = 12 Danin z Godziną Demona co 4., D2 Lada z pauzą zamiast oddechu, D3 liczby pod Maszyną, D4 ekran śmierci z przyczyną, D5 pula silników (P-116), D6 depozyt, D7 Kręgi = jedna zasada.

**Why:** tylko C ma osiągalny koniec, drabinę Kręgów i zmierzoną różnorodność buildów; A/B mają problemy strukturalne, których Analityk nie zamyka liczbą (P-111 pkt 1, P-118 pkt 3). Jedyny poważny rozjazd C z gatunkiem (Balatro/CloverPit/LBAL = turowe) to bramkowanie refleksem – 17 pkt proc. między botami z samej reakcji.
**How to apply:** przy kolejnych zleceniach o nowej grze zaczynać od ryzyk R1–R7 (refleks, zmęczenie, długość życia produktu, tożsamość, skok r8, brak testów, brak ludzi) i testu 5 osób z §6; nie proponować przenoszenia systemów A do C (Krew/Dusze, Zaplecze, Złom, drzewko, 83 okna samouczka); transfery tylko jako dane/grafika/nazwy. Jeśli autor zostanie przy B – D1+D2 są warunkiem, reszta później.

Powiązane: [[project-badanie-dynamika-27-11]], [[project-badanie-nowa-gra-tresci]], [[project-badanie-regrywalnosc]], [[project-badanie-uproszczenie-sklep]], [[project-badanie-promo-slotbound]], [[user-autor]].
