# Postacie – nowa mechanika

Oct 26, 2026 · @Barti

## 1. Co się zmienia

Gracz gra **postacią**, a postacie odblokowuje się w trakcie kolejnych gier. Ekran wyboru pojawia się **dopiero od startu po pierwszym odblokowaniu** – wcześniej gracz w ogóle nie wie, że są inne postacie.

- **Pierwszy start gry:** bez ekranu wyboru, automatycznie **Skazaniec** (Waga, bez plusa i minusa). Nic w interfejsie nie zapowiada innych postaci.
- **Kolejne starty:** dopóki nic nie odblokowano, dalej Skazaniec bez ekranu. Po pierwszym odblokowaniu każdy start zaczyna się od ekranu wyboru (sekcja 4).
- **Odblokowanie** ogłasza pełnoekranowa plansza na koniec życia (sekcja 5).
- **MVP:** każda postać ma **jeden plus i jeden minus**. Przy balansie będziemy to zmieniać, raczej dodając więcej rzeczy niż je zabierając. Postacie MVP mogą być pod typowy run (Krew / Dusze).
- Postać nie zmienia zasad Maszyn, Kopert ani Drzewka – tylko modyfikatory z tabeli w sekcji 2.

**Po MVP:** kolejne postacie mają być po prostu **różne** (inna zasada, inne ograniczenie, inny sposób grania), niekoniecznie pod konkretny styl runu.

&#91;embedded content: przepływ startu gry · 2 decyzje\]

Dopóki warunki żadnej postaci nie są spełnione, gra zawsze zaczyna się od Skazańca bez ekranu wyboru.

## 2. Postacie

Pięć postaci w MVP, rozpiska robocza – na razie zostaje, zmienimy ją przy balansie (raczej dokładając kolejne plusy i minusy). Balans: średni czas życia każdej postaci ma być w granicach ±10% od Skazańca.

| Postać (EN w grze) | Styl | Maszyna startowa | Plus | Minus |
| --- | --- | --- | --- | --- |
| Skazaniec (THE CONDEMNED) | czysty los | Waga | brak | brak |
| Rzeźnik (THE BUTCHER) | Wyroki | Zapadnia | Wyroki −15% ceny | Pokuta +15% ceny |
| Pokutnik (THE PENITENT) | Pokuta | Dyby | Pokuta −15% ceny | Wyroki +15% ceny |
| Hazardzista (THE GAMBLER) | szczęście | Waga | +5% szansy na Ocalałego | Klepsydra 5% szybciej |
| Zegarmistrz (THE CLOCKMAKER) | automatyzacja | Dyby (Samoczynne) | Samoczynne bez kary −30% łupu | Ręczne pociągnięcie 20% wolniej |

W danych: `CharacterDef` (`id`, `start_machine`, `modifiers[]`, `unlock`, `background`), modyfikatory jako zwykłe efekty z katalogu (`cost_mult` per rodzina, `survivor_chance_add`, `sand_rate_mult`, `auto_loot_penalty`, `pull_time_mult`).

## 3. Odblokowanie

Postacie odblokowuje się na dwa sposoby, a postać **nie musi mieć obu**: może mieć jeden albo oba, a przy obu na MVP wystarczy spełnić jeden.

- **Po liczbie gier** – postać dołącza po określonej liczbie rozegranych żyć.
- **Po wymaganiach** – postać dołącza po spełnieniu celu z gry (czas przetrwania, nawróceni, Lata…).
- **Oba naraz** – możliwe, nieobowiązkowe; w danych `unlock.mode` = `any` (wystarczy jeden, domyślnie) albo `all` (oba).

Na MVP cele są **proste**, tylko żeby sprawdzić całą mechanikę postaci; właściwe cele ustalimy później.

| Postać | Po liczbie gier | Wymaganie |
| --- | --- | --- |
| Skazaniec | od startu | – |
| Rzeźnik | po 2 życiach | – |
| Pokutnik | – | 5 nawróconych łącznie |
| Hazardzista | po 4 życiach | przetrwać 8:00 w jednym życiu |
| Zegarmistrz | – | odzyskać 25 Lat |

**Zasady:**

- Warunki sprawdza się na koniec życia (`life_settled`); kilka odblokowań naraz = kilka plansz po kolei (sekcja 5).
- Postęp celów liczy się łącznie ze wszystkich żyć, nie przepada.
- Na ekranie wyboru każda zablokowana postać to **czarna sylwetka** i nazwa `???`; zamiast opisu widać jej warunki (sekcja 4).

## 4. Ekran wyboru postaci

Ekran pojawia się od startu po pierwszym odblokowaniu (sekcja 1). Postać wybiera się w **dużym oknie** strzałkami lewo/prawo, a **po prawej** jest jej opis albo – gdy jest zablokowana – warunki odblokowania. Demona na tym ekranie nie ma. Makieta 1920×1080: [Ekrany postaci](https://claude.ai/artifact/2BAN6n1XNSoTPf5viNX1g8).

&#91;image: Wybór postaci – odblokowana postać\]

**Układ (1920×1080):**

- **Tło całego ekranu** = tło wybranej postaci (×3), przyciemnione ditherem; zmienia się razem z postacią.
- **Górny pasek:** `CHOOSE YOUR CHARACTER`, po prawej numer życia, Blizny i Lata.
- **Okno z postacią (1260×884)** na całą wysokość: wycinek tła, postać na podeście (×3 = 384×600), licznik `CHARACTER 3 / 5`, plakietka `NEW`, strzałki po bokach (klik, ← →, Q / E). Pas pod postacią zostaje **wolny** na coś, co dojdzie później.
- **Prawy panel (520 px), postać odblokowana:** nazwa, motto, tagi stylu i Maszyny startowej, karta **plusa** i karta **minusa** z małą ikoną, na dole `BEGIN`.
- **Prawy panel, postać zablokowana:** `???`, krótka linijka i **warunki odblokowania** – każdy z rodzajem (`AFTER LIVES` / `REQUIREMENT`), kwadratem i paskiem postępu; przy dwóch warunkach nagłówek mówi, czy wystarczy jeden (`ANY ONE OF`). Na dole nieaktywny `LOCKED`.
- **Pod oknem:** miniatury głów wszystkich postaci (zablokowane czarne) i podpowiedzi klawiszy.

&#91;image: Wybór postaci – zablokowana postać\]

## 5. Ekran odblokowania po grze

Gdy na koniec życia spełnione są warunki postaci, po rozliczeniu (przed ekranem Między życiami) wchodzi **pełnoekranowa plansza** z całą postacią i informacją, że jest już dostępna.

&#91;image: Plansza odblokowania – Rzeźnik\]

- **Tło** postaci na cały ekran (odbite w poziomie, żeby postać stała po lewej), przyciemnione ditherem, snop światła z góry na postać.
- **Postać w ×4** (512×800) na podeście, wjeżdża z ciemności (sylwetka → kolor, 7 klatek).
- **Okno po prawej:** plakietka `NEW CHARACTER UNLOCKED`, nazwa 96 px, motto, `GOALS MET` z odhaczonymi celami, Maszyna startowa i styl, karty plusa i minusa, `NOW AVAILABLE IN CHARACTER SELECT`.
- **Przyciski:** `PLAY AS <NAZWA>` (od razu do wyboru postaci z nią zaznaczoną) i `CONTINUE` (dalej do Między życiami).
- Kilka odblokowań naraz = kilka plansz po kolei. Plansza nie daje nagrody, tylko ogłasza.

Koncept planszy zostaje. Styl i rozmieszczenie elementów będą jeszcze inne – makieta pokazuje tylko, co ma się na niej znaleźć.

## 6. Grafiki

Grafiki postaci i tła są w systemie designu (grupy Characters i Backgrounds), a komponenty i oba ekrany – w jego sekcji **Postacie**. To robocze szkice w palecie systemu: docelowe postacie i tła muszą być **o wiele dokładniejsze**.

**Rozmiary:** Rozważane zmniejszenie elementów odrzucone – rozmiary zostają jak na zrzucie w sekcji 4, dokładniejsze mają być same grafiki.

&#91;image: Postacie grywalne 128×200\]

&#91;image: Tła postaci 640×360 i tło zablokowane\]

| Grafika | Rozmiar | Skala w grze | Plik w systemie |
| --- | --- | --- | --- |
| Postać (5×) | 128×200 | ×3 wybór, ×4 odblokowanie | `char-<id>.png` |
| Sylwetka zablokowana (5×) | 128×200, `void` + krawędź `panel` | jak postać | `char-<id>-locked.png` |
| Miniatura głowy | 60×60, wycięta z postaci | 42 px w pasku, 60 px w celach | z tych samych plików |
| Tło postaci (5×) + tło zablokowane | 640×360, podłoga od y=292 | ×3 = 1920×1080 | `bg-<id>.png`, `bg-locked.png` |
| Ikony plusa/minusa | sprite'y systemu (`mach*`, `hourglass`, `victim`, `cursor`) + kółko zębate | ×2–×4 | z bundla |

Tła: Skazaniec – cela, Rzeźnik – rzeźnia, Pokutnik – kaplica z witrażem, Hazardzista – jaskinia hazardu, Zegarmistrz – warsztat z tarczą zegara. Zasady: tylko kolory palety, bez przezroczystości (przyciemnienie i światło ditherem), światło z góry-lewej, obrys 1 px `void`.

## 7. Plan wdrożenia w aplikacji

Sześć etapów, ok. 7–9 dni. Zaczyna się po Maszynach v3 (T3), bo postacie modyfikują ich ceny i Maszynę startową.

1. **T0 – Dokumenty i słownik (0,5 dnia).** Sekcja Postacie w `docs/KONCEPT.md`. `SLOWNIK.md`: `character`, `character_id` (`condemned`, `butcher`, `penitent`, `gambler`, `clockmaker`), `boon`, `bane`, `unlock_goal`.
   - **AC:** nazwy postaci PL/EN spójne w kodzie, danych i `locale/strings.csv`.
2. **T1 – Model danych (1 dzień).** `CharacterDef` (`start_machine`, `modifiers[]`, `unlock {life, goal}`, `background`, `portrait`, `silhouette`) w `data/characters/*.tres`. Modyfikatory i cele jako efekty/zdarzenia w `data/effects_catalog.json`. Zapis: odblokowane postacie, ostatnio wybrana, postęp celów.
   - **AC:** walidator: każda postać poza Skazańcem ma dokładnie 1 plus i 1 minus; stary zapis się wczytuje (Skazaniec domyślny).
3. **T2 – Logika (1–2 dni).** `CharacterSystem`: nakłada modyfikatory na start życia, stawia Maszynę startową, liczy postęp celów i rozegrane życia (liczba gier i/lub wymagania), na `life_settled` sprawdza odblokowania i emituje `character_unlocked(id)`.
   - **AC:** testy GUT: każdy modyfikator zmienia właściwą wartość; cel spełniony w trakcie życia odblokowuje dopiero na jego końcu.
4. **T3 – Ekran wyboru (2 dni).** Wg sekcji 4: okno z postacią i strzałkami, prawy panel z opisem albo celami, tło postaci na całym ekranie, miniatury, klawiatura i pad. Ekran pokazuje się dopiero, gdy odblokowana jest co najmniej jedna postać poza Skazańcem.
   - **AC:** ← → przewija w kółko; zablokowana postać nie startuje; tło zmienia się bez mignięcia.
5. **T4 – Plansza odblokowania (1 dzień).** Wg sekcji 5, między rozliczeniem a Między życiami; kolejka plansz.
   - **AC:** dwa odblokowania naraz = dwie plansze; `PLAY AS` otwiera wybór z tą postacią.
6. **T5 – Grafiki i balans (2 dni).** Grafik: docelowe postacie i tła. Symulator: każda postać × 3 style gry.
   - **AC:** średni czas życia każdej postaci ±10% od Skazańca. **Test z autorem** po T3 i T5.
