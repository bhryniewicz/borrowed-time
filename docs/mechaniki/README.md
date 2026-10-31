# Specyfikacje mechanik

Właściciel: Mechanik. Jeden plik na mechanikę: `<id>.md` (id ze słownika), szablon w skillu `projekt-mechaniki`. Kontrakty: `API.md` (sygnały i metody), `STATY.md` (pola `Balance`), `EFEKTY.md` (podklasy `CardEffect`).

| Plik | Mechanika | Kamień | Status |
| --- | --- | --- | --- |
| `hourglass.md` | Klepsydra: piasek, pauzy, mnożniki czasowe, alarm, koniec życia | M1 | zaimplementowana |
| `trap_verdict.md` | Gniazda, budowa, zużycie, rozbiórka, kolejka ofiar, Wyrok, SELL A SOUL | M2 | zaimplementowana |
| `trap_trial.md` | Grzechy, SIN MATCH, Próba (Waga), Ocaleni i nawrócenie, nastrój i dymek demona | M3 | zaimplementowana (logika; UI po stronie Grafika) |
| `envelopes.md` | Koperty, Karty Losu, ręka, Kronika, Pakt | M4 | zaimplementowana (logika; UI po stronie Grafika) |
| `between_lives.md` | Rozliczenie życia (Blizny, Lata), perki `PerkDef` przez modyfikatory, zapis `Save` | M5 | zaimplementowana (logika; ekran 09 po stronie Grafika) |
| `helpers.md` | Pomocnicy: Kat, Spowiednik, utrzymanie, przestój, nierównowaga demona; Próba prowadzona bez pauzy (D-051) | M6 | zaimplementowana (logika; UI po stronie Grafika) |
| `automation.md` | Etapy automatyzacji 1–7, naprawa, Warsztat, Konstruktor, Kolejka, zsyp demona | M6 | zaimplementowana (logika; UI po stronie Grafika) |
| `rooms.md` | Klucze i pomieszczenia (Warsztat, Kaplica, Sala Prób, Archiwum), Pokój Ofiary, perki z kluczami i odnogi drzewka | M8 | zaimplementowana (logika; UI po stronie Grafika) |
| `game_flow.md` | Przepływ gry (menu, nowa gra, kontynuuj, intro, wyjście do menu), ustawienia, perki z menu | M9 | zaimplementowana (logika; sceny po stronie Grafika) |
| `audio.md` | Dźwięk i muzyka: szyny, mapa sygnał → SFX, stan → muzyka, krew ograniczona | M9 | zaimplementowana |
| `tutorial.md` | Samouczki w głosie demona (TutorialDef, raz, pauza, pomiń) | M9 | zaimplementowana (logika; dymek po stronie Grafika) |
| `gamble.md` | Hazard: Ruletka (Bęben, Trzy Fiolki, Koło Demona), Zakład o Próbę, Czarna i Lakowa Koperta, Gra z Demonem, Ostatnia Szansa | M7 | zaimplementowana (logika; UI po stronie Grafika) |
