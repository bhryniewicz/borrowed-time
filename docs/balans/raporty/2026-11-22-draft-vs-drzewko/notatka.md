# Draft perków zamiast drzewka Maszyny – liczby (Analityk, 22.11.2026)

`[sim]` + `[papier]`. Liczby i metoda: `sim/wyniki/2026-11-22-draft-vs-drzewko/podsumowanie.md` (648 żyć, kopia zamrożona HEAD 32064bb + D269 etap 1). Research wzorców (Slotbound, VS, Hades, warianty A/B/C) ma Badacz w `docs/research/tematy/2026-11-22_draft_perkow_zamiast_drzewka.md` i P-106. Tu są tylko liczby do tej propozycji: P-107.

## Werdykt

1. **„Co 10 Lat” (P-106) jest za rzadko.**
   - Typowe życie zbiera 14–17 Lat (1,2–1,35 Lata/min, prawie liniowo – Danina +2 i Naznaczeni). Draft co 10 to **1 wybór na życie**, pierwszy w 6:03–7:47, a 8–16% żyć nie dostaje żadnego.
   - „Co 5” daje 2–3 wybory, pierwszy w 3:36–4:52.
   - Progi Kajdan (20/40/55/70/80/90) dają 0 wyborów w medianie; 67–88% żyć nie dochodzi nawet do 20 Lat.
2. **Drzewko jest dziś słabe, ale za to płatne.**
   - Bot kupuje 9–27 węzłów na życie (pierwszy w 0:52–1:22), a życie z drzewkiem / bez wynosi 0,89 / 1,03 / 0,89 (krwawy / duszny / 50/50).
   - Te same węzły za darmo, ale 1–3 na życie (draft co 5–10), dają ×1,00–1,03 – czyli nic.
   - 7–8 darmowych węzłów (draft co 2 Lata) daje ×1,06 / 1,03 / 0,97. To **już tyle co drzewko albo więcej**, bo nie zabiera walut.
   - Moc „jak dziś” = **5–7 wyborów na życie**.
3. **Wybór jest dziś martwy.** Draft z wyborem pod styl i draft z wyborem losowym dają to samo życie (±0,03) i ten sam dochód. Węzły warte +3–10% statu nie różnicują wyborów. Draft w stylu VS wymaga kart ok. **2–3× mocniejszych** niż węzeł albo poziomów, które się składają (duplikat = mocniej).
4. **Draft sam hamuje 50/50.** Kupując, 50/50 bierze 27 węzłów i Krew ×1,68 (limit +40%), a całe drzewko za darmo daje ×3,98 i 5/24 wygranych. Przy drafcie co 2 Lata to Krew ×1,11 i 1/24 wygranych: bogactwo przestaje kupować moc. Jest to zgodne z decyzją autora z 20.11 („50/50 trudniejszy”).
5. **Rozrzut mocy między runami nie rośnie.** Szerokość IQR życia: draft 0,12–0,32 vs drzewko dziś 0,23–0,54. Losowość draftu przy tej sile węzłów jest mniejsza niż rozrzut seedów.

## Waluty

Drzewko to tylko 6–17% wszystkich wydatków (Krew + Dusze). Waluty więc nie tracą sensu – Koperty, Lada, Danina, Okup i Chór biorą 83–94%.

Drzewko jest jednak **głównym ujściem waluty mniejszościowej stylu czystego**:

| Bot | Waluta | Udział drzewka w jej wydatkach | Bez drzewka |
| --- | --- | --- | --- |
| krwawy | Dusze | 60% | Danina 27% → 88%, niewydane 0,26 → 0,22–0,34 |
| duszny | Krew | 37% | niewydane 0,26 → 0,32–0,38 (+6–12 pp) |

W zamian potrzebne jest ujście dla waluty mniejszościowej. Najtańsze i spójne z draftem:

- **reroll / odrzucenie karty / 4. karta za walutę**, cena rośnie z użyciem (np. 35 → 60 → 100 jak pierścienie Dusz);
- albo wariant B Badacza: poziomy za Krew/Dusze.

Bez tego duszny traci ujście ok. 150–200 Krwi na życie.

## Rekomendacja (do weryfikacji po `DraftSystem`)

- **Harmonogram rosnący zamiast stałego X**, wg `years_peak`: 2, 4, 7, 10, 14, 18, 23, 28, 34, 40, 47, 54, 62, 70, 79, 88, 98 (odstęp +1 co dwa progi).
  - Typowe życie dostaje 5 wyborów [4–7], pierwszy przy pierwszej Daninie (1:30–3:15).
  - Run do 100 Lat dostaje 17 wyborów.
  - Jeśli stały X, to **5, nie 10**.
- **Pula: 12 motywów = 12 torów D269, poziomy = pierścienie 0–4, 4 KEYSTONE osobno** (jak P-106).
  - Pick 1 z 3, **posiadane motywy z wagą ×3, limit 4–6 aktywnych motywów**.
  - [papier] Przy 6 wyborach cel „motyw na poziomie ≥ 3” wychodzi w 17% bez wag i w 41% z limitem 4 i wagą ×3. Przy 17 wyborach – 85–94%.
  - Krótkie życie i tak buduje słabo, więc reroll jest potrzebny (patrz Waluty).
- **Siła karty** ok. 2–3× węzła D269 (np. poziom I = dzisiejszy węzeł, poziom III = ×3 sumarycznie). Limity D269 §5 (podaż ≤ ×1,3, dochód ≤ +40%, wlewy ≤ 3:00) zostają twarde. Zmierzyć po kodzie.

## Ryzyka

| Ryzyko | Liczba | Co z tym |
| --- | --- | --- |
| Martwe wybory | wybór losowy = wybór pod styl (±0,03 życia) | mocniejsze karty, poziomy |
| Dominujące karty | pula „dostępnych przy hubie” – 4 węzły w 86–93% żyć | pula bez sąsiedztwa (kod), wagi stylu |
| Kolizja z Kajdanami | co 5: 6 z 6 progów Kajdan to też draft; co 10: 5 z 6; harmonogram rosnący: 2 (40, 70) | przesunąć na 41/71 albo świadomie „demon daje i bierze” na jednym ekranie |
| Kolizja z Kopertami/Kartami | Koperty to 21–73% wydatków Krwi, ok. 15 zakupów na życie; Kajdany to już „1 z 3” | draft to 3. warstwa losowa: 5 ekranów na życie + Koperty; mierzyć pauzy (A-D2 Badacza) |
| Draft zależny od Daniny | Lata ≈ Danina (+2) + Naznaczeni; niespłacona Danina = brak Lat i brak draftu | podwójna kara – zaakceptować albo dać 1 wybór za czas (np. co 3 min bez draftu) |
| Krótkie życia bez buildu | 6 wyborów → motyw ≥ III w 17–41% | wagi posiadanych, reroll |

Symulacja nie pokazuje frajdy, czytelności ani czasu namysłu. Draft emulowany jest na sąsiedztwie drzewka, a duplikaty liczone tylko na papierze.
