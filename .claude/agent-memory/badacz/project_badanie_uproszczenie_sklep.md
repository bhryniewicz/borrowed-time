---
name: project-badanie-uproszczenie-sklep
description: Badanie 2026-11-22 – uproszczenie pętli (zlecenie autora „więcej prostoty, sklep z przedmiotami zamiast Kopert/Kart, draft perków, czas zostaje, bez autobattlera”): inwentarz 19 systemów / 12 zasobów / ~14 miejsc; jedna Lada z rotacją 5 + 1 zakryta Koperta + SELL, odświeżana Daniną; warianty U (rekomendacja) / R (dotyka F8); P-108; otwarte pytania
metadata:
  type: project
---

Raport: `docs/research/tematy/2026-11-22_uproszczenie_sklep_przedmioty.md`; propozycja **P-108** w `DECYZJE.md` §7 (otwarta); INDEKS zaktualizowany. Kontynuacja P-106 (draft perków) i P-107 (Analityk: Koperty = 21–73% wydatków Krwi, ~15 zakupów/życie; drzewko 6–17%, wybór martwy; harmonogram draftu 2,4,7,10,14… ≈ 5 wyborów/życie). Równoległa notatka Analityka `docs/balans/raporty/2026-11-22-uproszczenie/notatka.md` – **22.11 jeszcze nie istniała**; §10 raportu czeka na jej liczby.

**Inwentarz (stan 22.11):** 19 systemów `RefCounted` (Chute, Floor, Machine, Resolve, Survivor, Helper, Trophy, Backroom, Counter, Schematic, Envelope, Hand, Years, Demon, Character, Life, Tutorial, UpgradeTree, Tribute), 12 zasobów do nauczenia, ~14 miejsc zakupu, 13 ekranów w życiu, Lada = stały katalog 20 pozycji. Decyzję „co kupić” niosą naprawdę: Koperty, Lada, Stół, Budowa, Danina, karta Ocalonego; reszta to magazyny/konwertery (Złom, kryształy, Alembik, Hakownia, Klucz, Warsztat).

**Rekomendacja (wariant U „Jedna Lada”):** Koperty + Karty + Lada + Stół + Hakownia/Piec + Lombard → jedna Lada `BUY` (5 jawnych slotów: 6 archetypów A zużywalne→Ręka, B pasywne 4 sloty, C celowane w Maszynę, D Schematy, E usługi; F 1 zakryta Koperta za piasek = jedyne E2; G Drobny Druk) + `SELL` (Trofea, części ciała, przedmioty 50%); **odświeżenie z każdą spłaconą Daniną** (metronom: kara, nagroda i towar na jednym zegarze); drzewko → draft perków (perki za Lata, przedmioty za walutę – dwie osie). Wyciąć: Złom, kryształy (albo 2 jako C), Alembik, Klucz, Warsztat, Złomowisko, mapa Zaplecza, cele 30/60, oferta demona. 19 → 14 systemów, 12 → 5 zasobów, ~14 → 6 miejsc. Przepada ~15–20% kodu systemów, 25% ekranów (M4, M8); karty 240×344 do odzysku jako przedmioty; ~8 perków Blizn do przemapowania. Wariant R (jedna waluta Krew, bez Dusz/Trofeów/Szczególnych) = plan B, dotyka F8.

**Wzorce z gier (fakty w raporcie §3):** rytm decyzji robi krzywa cen (Cookie Clicker ×1,15^n, „podwojenie co 5”), nie liczba systemów; sklep 4–5 slotów + 1 usługa rosnąca (StS usunięcie 75 +25, Peglin 30 +15, Balatro reroll $5 +1); zużywalne w 2–3 slotach na klik (StS 3 mikstury, Inscryption 3); jeden element losu z jawną szansą lub jawną ceną (RoR2 Shrine $17 +40%, 55/45; Buckshot Leki 50%); metronom spoza sklepu (CloverPit dług 75 co 3 rundy); sprzedaż domyka ekonomię. George Fan (PvZ): Słonecznik o połowę tańszy, żeby nauczyć zbierania – liczby pod czytelność.

**Why:** autor 22.11 chce „non stop myśleć, co kupować” przy mniejszej liczbie mechanik; P-107 pokazał, że Koperty są dziś głównym „co kupić”, a drzewko martwe – scalenie zakupów w jedno miejsce z rytmem Daniny daje gęstość decyzji bez nowych systemów.
**How to apply:** nie proponować licznika „oferta znika za 10 s” (dark pattern – rotację niesie Danina); nie mieszać perków (Lata) z przedmiotami (waluta); E2 tylko w slocie Koperty i Drobnym Druku; wariant R tylko jako pytanie do autora (F8). Jeśli autor wybierze U: Mechanik `ShopSystem` z odzyskiem `CounterSystem`/`EnvelopeSystem`/`HandSystem`, `FateCardDef` → `ItemDef`; decyzja przed Q-333 i `DraftSystem`. Zrzuty do poproszenia: sklep Brotato/Balatro (pusty slot po zakupie), CloverPit sklep w celi.

**Otwarte (autor, §11):** U/R; Łaski → przedmioty B czy pula draftu; kryształy 0 czy 2; Szczególni zostają?; Koperta za piasek czy Krew; „Ofiara” 55/45 jako 3. miejsce losu; odświeżenie tylko Daniną; 4 sloty pasywne; nazwy `BUY`/`SELL` i „Koperta” jako slot; P12/P14/P25 jako pytania; czy F8 w ogóle do rozważenia.

Powiązane: [[project-badanie-draft-perkow]], [[project-badanie-kopert-m8]], [[project-badanie-style-runu]], [[project-badanie-drzewko-w-runie]], [[reference-zrodla-gier]], [[user-autor]].
