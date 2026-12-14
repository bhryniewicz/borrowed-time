# Uproszczenie: co jest martwe, rytm decyzji, parametry sklepu – liczby (Analityk, 22.11.2026)

`[sim]` + `[papier]`. Liczby i metoda: `sim/wyniki/2026-11-22-uproszczenie/podsumowanie.md`.

- **Próba:** 1 272 żyć na tej samej zamrożonej kopii co P-107 (HEAD 32064bb + D269 etap 1); krwawy / duszny / 50/50, seedy 8000–15000.
- **A/B:** po jednej wyłączonej mechanice, parami, 16 par na komórkę.
- **Projekt i inwentarz:** Badacz, P-108 (`docs/research/tematy/2026-11-22_uproszczenie_sklep_przedmioty.md`). Ta notatka daje do niego liczby: P-110.

## Werdykt

1. **Dziś „non stop” już jest, ale rozproszone.**
   - Bot ma w każdej sekundzie 10–18 opcji zakupu za walutę.
   - Kupuje 4,4–7,8 razy na minutę (przerwa p50 7–13 s) i robi 56–94 zakupy na życie w 9–11 systemach.
   - W pierwszych 10 min dotyka 4,5–5,4 różnych systemów na minutę.
   - Problemem nie jest brak decyzji, tylko ich **szerokość** (kilkanaście opcji z kilkunastu miejsc) i **drobność**: Szał 16× na życie, Łaska 14× – kliki bez wyboru.
2. **Po 10. minucie rytm siada.** Decyzji jest o 21–44% mniej, a czas w przerwach > 20 s rośnie z 10–41% do 43–60%. Przyczyną nie jest brak opcji, tylko to, że drzewko i Lada są już wykupione. To miejsce dla draftu (P-107) i rotującej oferty.
3. **Martwe albo mało warte** (A/B: życie bez elementu / z nim, mediana):

   | Element | Życie bez / z | Dodatkowo |
   | --- | --- | --- |
   | Klucze (Warsztat, +1 Gniazdo) | 1,00 / 1,00 / 1,00 | – |
   | Alembik | 1,00 / 1,00 / 1,00 | – |
   | Pomocnicy Kat i Spowiednik | 1,08 / 1,01 / 1,00 | – |
   | Szał | 1,01 | bierze 37% Krwi krwawego, a jego Krew/min ×0,99 |
   | Łaska | 0,99 | bierze 11% Dusz dusznego |
   | powieś vs spal | 0,96–1,00 | – |
   | Złom | – | wydane tylko 9–17% zarobionego, leży 4 min |
   | kryształy | 0,93–1,06 | ~70% nieużyte |

4. **Pułapki** (bez nich życie jest dłuższe):

   | Element | Życie bez / z | Przyczyna |
   | --- | --- | --- |
   | **Schematy tier II/III (Stół)** | 1,69 / 1,13 / 1,50 | piasek schematów 89–195 s na życie; **weryfikacja: ceny bez piasku (`schematics.cost.*.sand_s` 75/75/180 → 0) = ×1,28 / 1,06 / 1,10** |
   | Drzewko | 1,12 / 0,93 / 1,30 | P-107 |
   | Danina | 1,10 / 1,05 / 1,55 | dziś nieopłacone 35–70% żądań; kary 96–240 s piasku na życie |

5. **Rdzeń – zostaje** (bez niego życie jest krótsze):
   - Upust (0,89 / 0,92), Okup (0,82 / 0,88), Chór dusznego (0,79);
   - Ostatnia Szansa i kryształy u dusznego (0,91 / 0,93);
   - Koperty u krwawego (0,88).
6. **Koperty są głównie źródłem czasu.**
   - U dusznego i 50/50 ich wycięcie nie skraca życia (1,04 / 1,00).
   - Mimo to biorą 25–47% Krwi i 15–35% Dusz, a karty dają 8–47% życia w piasku.
   - **Emulacja „bez Kopert + czas za walutę z Lady”** (E1) daje 0,98 / 1,13 / 1,23.
   - **Z wyciętymi 5 martwymi elementami** (E2) daje 1,14 / 1,03 / 1,20.
   - Uproszczenie nie skraca więc życia. Pod warunkiem, że sklep ma przedmioty czasu.
7. **Zasoby.**
   - W życiu krąży 7 rodzajów zasobów do wydania (15 pozycji z typami kryształów i części ciała).
   - **Przejściowe:** Krew krwawego (trzymana 10 s, 53% wydane w ≤ 10 s – prosto w Szał), Dusze dusznego (20 s).
   - **Martwy magazyn:** Złom.
   - Do scalenia: Złom i kryształy → przedmioty sklepu, Klucze → usługa.
   - Waluta mniejszościowa (Dusze krwawego, Krew dusznego) żyje dziś tylko dzięki drzewku (37–60% jej wydatków). Po drafcie potrzebuje miejsca w sklepie (P-107 pkt 4).

## Zalecane parametry sklepu `[papier]`

| Parametr | Wartość | Dlaczego |
| --- | --- | --- |
| Oferta | **4 sloty** (w tym 1 zakryty slot na Kopertę – P-108) | dziś 12–18 opcji naraz |
| Rotacja | **taśma: 1 slot wymieniany co 15 s** (sweep 10 / 15 / 20 / 30); pozycja widoczna 60 s | nowość co 15 s; chwila decyzji co ~10 s (6/min); 10 s = za szybko (pozycja widoczna 40 s < 42 s na rzadki); 30 s = 4 chwile/min |
| Danina | **nie jest jedynym odświeżeniem** – opłacona daje premię (pełny reroll albo −20% na 1 pozycję) | dziś opłacone 30–65% żądań → sklep odświeżany co 2,6–6 min (wariant W5 z P-108) |
| Ceny | **w sekundach bieżącego dochodu**, jak kwota Daniny: pospolity 10 s, rzadki 25 s, demoniczny 50 s (wagi 60 / 30 / 10) | dochód rośnie ×2–3 w życiu; średnia cena 18,5 s |
| Budżet sklepu | β ≈ 0,6 dochodu (reszta to Danina 22–42%) | dziś miejsca zastąpione przez sklep biorą 45–75% |
| Zakupy | 1,9 na minutę, czyli co 31 s; **18–23 przedmioty na typowe życie, ~78 w runie 40 min** | dziś 56–94 zakupy na życie |
| Reroll | 5 s dochodu, ×1,5 przy każdym użyciu w obrębie życia; płatny walutą mniejszościową | ujście waluty bez drzewka |
| Lock | 1 slot (perk Blizn albo od startu) | demoniczny (83 s zbierania) mieści się tylko przy locku albo taśmie 20 s |
| Przedmioty czasu | ~20–30% puli, cena ×1,5 za użycie, limit D228 | T1/T2: krwawy ×1,10, ale 50/50 ×1,68 i 4 wygrane na 16 |

## Ryzyka

| Ryzyko | Liczba | Co z tym |
| --- | --- | --- |
| Czas za walutę przyspiesza bogatego | 50/50: T1/T2 ×1,68, E3 ×1,65, Lata ×3,05 | cena przedmiotu czasu rośnie z użyciem; limit na życie |
| Wycięcie elementów, które są rdzeniem jednego stylu | Ostatnia Szansa i kryształy u dusznego 0,91 / 0,93 (E2 1,13 → 1,03) | przenieść je do sklepu jako przedmioty, nie wycinać |
| Danina jako metronom karze podwójnie | nieopłacone 35–70% żądań | odświeżenie niezależne od Daniny; Danina daje premię |
| Spadek rytmu po 10 min | −21–44% decyzji | taśma + draft; mierzyć `decisions_per_min` 5. vs 15. min (A-S1 w P-108) |

Symulacja nie pokazuje frajdy, czytelności ani czasu namysłu – bot ma 0 s pauzy i kupuje zachłannie. Lombard, Godzina na Kredyt, Prasa i +1 SLOT nie mają polityki bota, więc u niego mają udział 0. Lombard ma osobny pomiar w P-096 (×1,6–1,7). Rozdział o sklepie to rachunek papierowy – do weryfikacji po `ShopSystem`.
