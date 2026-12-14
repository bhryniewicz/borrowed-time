---
name: project-badanie-draft-perkow
description: Badanie 2026-11-22 – draft perków „co ileś Lat” zamiast drzewka Maszyny (zlecenie autora, konwencja „slot bound”): czym jest Slotbound, wzorce level-up draftu, 3 warianty A/B/C (rekomendacja B hybryda), P-106; otwarte pytania
metadata:
  type: project
---

Raport: `docs/research/tematy/2026-11-22_draft_perkow_zamiast_drzewka.md`; propozycja **P-106** w `DECYZJE.md` §7 (status otwarta); INDEKS zaktualizowany. Zlecenie autora 22.11: „co ileś lat możliwość wybrania losowych perków, zbieramy je, możemy dostać ulepszone” – autor woli tę konwencję od drzewka D269 (64 węzły, etap 1 wdrożony, etap 2 Q-333).

**Slotbound** (Optima Arch, Steam 4459590, 12.11.2026, 78%/1 799): automat 3×3 (8 linii, 6 spinów/falę) przyzywa jednostki; **wchłanianie** = Absorb LV → gwiazdki (LV 5 / LV 12) → wybór podklasy; Random Stats przy spawnie; Prism 1 : 620 000. To kolekcja rosnąca w głąb przez duplikaty, nie draft 1 z 3. Nie potwierdzone: wybory/sklep między falami (prośba o zrzut od autora).

**Wzorce W1–W10:** 3–4 opcje bierzesz 1; rzadkość = ten sam perk z większą liczbą (Hades, Brotato tiery); duplikat = poziom wyżej (Brotato łączenie broni, Slotbound absorb, VS poziomy); rzadkość rośnie z postępem z gwarancjami (Brotato co 5 poziomów); reroll skończony/drożejący (Hades 4, Balatro $5+1); skip coś daje (StS Singing Bowl); martwy wybór wycinają wymagania wstępne (Hades Duo) i zawężenie puli (VS pełne sloty); Legendarne poza pulą (KEYSTONE); gęstość przerw zależy od gatunku (u nas pauza Klepsydry → rzadziej, Hades nie VS).

**Warianty:** A czysty draft co 10 Lat `years_peak` (Krew/Dusze tracą 12–22% ujścia – P-105); **B hybryda „draft daje, Stół wyostrza”** (wejście do perku tylko draftem, poziomy płaskich za waluty przy Stole, duplikat = darmowy poziom) – **rekomendacja**, wpływ wysoki × koszt średni; C sklep 3 karty z cenami (Balatro) – sprzyja bogatemu 50/50. Wspólne: oferta z profilu jak Kajdany (2 styl + 1 ogólna) + premia rzadkości tylko dla czystego stylu = hamulec 50/50; rzadkość = pierścień 0–4 z wagami od % Progu, liczby na ekranie (F9); Ostatnie Wspomnienie = KEYSTONE 1 z 4 przy Scenie; reroll za walutę stylu; skip +3 Złom; wymagania-obiekty zamiast `requires`/D241; Kodeks = dzisiejsza plansza read-only; kolejność nakładek Kajdany → Wspomnienie → Scena; 0 kart z Latami (pętla Lata → perki → Lata). Nazwa robocza: **Wspomnienia** (alt. Aneksy) – Kustosz/SLOWNIK.

**Why:** pomiary P-102/P-105 – drzewko nie buduje stylu, 50/50 bierze najwięcej, KEYSTONE < 5%; Lata od D227 = zasługa (Danina, Naznaczeni), więc draft co 10 Lat nagradza to, co Kajdany karzą – para na jednym pasku (unikalne wobec gatunku).
**How to apply:** Koperty = krótkie, ukryte (E2), hazard; draft = długie, jawne (F9), build – nie mieszać; Popielata (1 z 3 Łask na życie) konkuruje o rolę – w pierwszym teście bez zmian, scalenie = zmiana E3 (tylko autor). Etap 2 drzewka (N1–N11) potrzebny w każdym wariancie; wstrzymać tylko Q-330 (szlif planszy) i P-105 pkt 3 (ceny). Sąsiaduje z Q12 „perki związane z latami – nie w MVP” (draft nie daje Lat, jest Latami wyzwalany) – wymaga wyraźnej decyzji. Nie ruszać STAN/KOLEJKA (polecenie Reżysera 22.11: tylko raport, P-106, INDEKS).

**Otwarte (autor, §11):** A/B/C; zegar co 10 Lat vs między progami Kajdan (7 draftów) vs co N Danin; hamulec 50/50 przez ofertę z profilu; Ostatnie Wspomnienie przy Scenie czy po 70%; reroll waluta / Lata 3+1 / ładunki z Blizn; nazwa; Popielata; los ekranu drzewka; kiedy decydować (przed etapem 2); Q12.

Powiązane: [[project-badanie-drzewko-w-runie]], [[project-badanie-kopert-m8]], [[project-badanie-style-runu]], [[reference-zrodla-gier]], [[user-autor]].
