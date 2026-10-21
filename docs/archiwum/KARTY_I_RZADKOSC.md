# Karty i rzadkość – specyfikacja dla implementacji

Specyfikacja systemu kart dla serii **Klatka Chaosu** (marka TOPLINE, odpowiednik Topps UFC). Ten sam wzorzec obowiązuje później dla pozostałych serii. Dokument jest pisany dla LLM (Claude Code) i dla człowieka: najpierw zasady, potem model danych, algorytmy, testy.

Uzupełnia i **zastępuje** w zakresie rzadkości sekcję 4 `GDD.md` (rzadkości, budowa boostera, warianty). Pozostałe sekcje GDD bez zmian.

---

## 1. Zasady w skrócie

1. Każdy **zawodnik** ma kartę w **5 wersjach** (poziomy 1–5). To ta sama osoba, ale wersja wyżej = rzadsza karta, inna grafika i ramka.
2. **Poziom 6 i 7** to **karty specjalne**, które nie są wersjami zawodników z rosteru: momenty i eventy (6) oraz legendy i starcia (7).
3. Każda seria ma jedną kartę **Unikat**, która istnieje w całym świecie gry w **dokładnie 10 numerowanych egzemplarzach** (01/10 … 10/10). Każdy numer istnieje tylko raz. Jeśli gracz ma 07/10, egzemplarz 07/10 nie może pojawić się nigdzie indziej (rynek, aukcja, NPC).
4. Rzadkość losuje się na każdy slot boostera łańcuchem awansów; dopiero potem wybiera się konkretną kartę z puli tego poziomu.

## 2. Poziomy rzadkości

| Poziom | Nazwa | Co to za karta | Ramka (kolor) | Folia (shader) | PK za pierwszą kopię |
| --- | --- | --- | --- | --- | --- |
| 1 | Pospolita | Zawodnik – wersja 1 | szara `#9aa0a6` | brak | 0 |
| 2 | Niepospolita | Zawodnik – wersja 2 | zielona `#5cc46a` | brak | 0 |
| 3 | Rzadka | Zawodnik – wersja 3 | niebieska `#4a8fe7` | brak | 1 |
| 4 | Epicka | Zawodnik – wersja 4 | fioletowa `#a45ee5` | HOLO | 3 |
| 5 | Legendarna | Zawodnik – wersja 5 | pomarańczowa `#f29e38` + złote narożniki | GOLD | 10 |
| 6 | Mityczna | Karta specjalna: Moment / Event | różowa `#ff5d8f` + złote narożniki | CHROME | 20 |
| 7 | Ikoniczna | Karta specjalna: Legenda / Starcie | tęczowa (animowana) | HOLO, silniejsza | 40 |
| U | Unikat (x/10) | Jedna karta na serię, 10 egzemplarzy w świecie | czarna ze złotem + tabliczka „07/10” | GOLD + osobna animacja | 100 |

Punkty Kolekcjonera (PK) tylko za **pierwszą kopię danej karty zdobytą z własnej paczki** (nie z rynku, wymiany czy aukcji).

### Czym różnią się wersje 1–5 zawodnika (grafika)

| Wersja | Grafika |
| --- | --- |
| 1 | Portret na prostym tle |
| 2 | Portret na tle w barwach zawodnika + pasek z ksywką |
| 3 | Poza akcji (cios, kopnięcie) |
| 4 | Poza akcji na tle holo |
| 5 | Poza zwycięzcy z pasem; 10% szans na autograf |

Każda wersja to **osobny wpis w albumie** i osobna pozycja na rynku.

## 3. Karty specjalne (poziom 6 i 7)

Nie są wersjami zawodników z rosteru, ale mogą się do nich odwoływać.

| Typ | Poziom | Opis | Powiązanie z zawodnikami |
| --- | --- | --- | --- |
| Moment | 6 | Słynna chwila: nokaut roku, debiut roku, walka wieczoru | 0–1 zawodnik z rosteru |
| Event | 6 | Gala w konkretnym mieście (np. „Gala w Gdańsku”) z zawodnikiem jako twarzą wydarzenia | 1 zawodnik z rosteru |
| Legenda | 7 | Zawodnik z przeszłości, **którego nie ma w rosterze** | brak |
| Starcie | 7 | Dwóch wielkich zawodników twarzą w twarz | 2 zawodników z rosteru |

Hype zawodnika wpływa na ceny jego wersji 1–5 oraz kart 6–7, które go dotyczą (Event, Moment, Starcie). Legenda ma własny, stabilny hype (wolno rosnący „vintage”).

## 4. Unikat (10 egzemplarzy w świecie)

### Zasady

- Jedna karta Unikat na serię, np. w Klatce Chaosu: **„Pas Wszechczasów”**.
- W świecie istnieje **dokładnie 10 egzemplarzy**, numerowanych `01/10` … `10/10`. Liczba nigdy się nie zmienia.
- Każdy egzemplarz ma **dokładnie jedno** miejsce w danej chwili:

| Stan | Znaczenie |
| --- | --- |
| `SEALED` | jeszcze nie wylosowany – „siedzi” w niewydrukowanych/nieotwartych paczkach świata |
| `PLAYER` | ma go gracz |
| `NPC` | ma go kolekcjoner NPC (znany z nazwy) |
| `LISTED` | NPC wystawił go na aukcję lub rynek (nadal należy do NPC) |

- **Inwariant:** suma egzemplarzy we wszystkich stanach = 10; żaden numer nie występuje dwa razy. Egzemplarz w stanie `PLAYER` nie może zostać wystawiony przez nikogo poza graczem.

### Jak zdobyć Unikat

1. **Z paczki:** przy otwieraniu każdego boostera danej serii osobny rzut:
   - `p = base_unique_chance × (liczba egzemplarzy SEALED / 10)`, gdzie `base_unique_chance` np. `1 / 40 000` (Normalny).
   - Gdy `SEALED = 0`, Unikatu nie da się już wylosować.
   - Numer egzemplarza: losowy spośród numerów w stanie `SEALED`.
   - Wylosowany Unikat zastępuje kartę w slocie 5.
2. **Od NPC:** NPC-y czasem wystawiają swój egzemplarz na aukcję (rzadko, bardzo drogo) albo proponują wymianę w evencie przy ladzie.
3. Gracz może sprzedać swój egzemplarz: przechodzi do NPC i kiedyś może wrócić na rynek.

### Symulacja świata

Raz na dzień gry (`WorldRegistry.tick_day()`):

- każdy egzemplarz `SEALED` ma szansę `world_pull_chance` (np. 1% Normalny), że **wyciągnie go NPC** → stan `NPC`, wiadomość na pasku hype'u („Kolekcjoner z Krakowa wyciągnął 03/10 Pasa Wszechczasów!”), skok hype'u serii;
- każdy egzemplarz `NPC` ma szansę `npc_list_chance` (np. 3%), że trafi na aukcję (`LISTED`) na kilka dni; niesprzedany wraca do `NPC`.

Dzięki temu Unikaty „uciekają” z puli także bez gracza, a gracz czuje, że gra w żywym świecie.

### Prestiż i nowa gra

- `WorldRegistry` **nie resetuje się przy prestiżu** (Nowy sezon). Egzemplarz gracza zostaje w albumie, egzemplarze NPC zostają u NPC.
- Reset tylko przy nowej grze (nowy zapis).

## 5. Skład serii Klatka Chaosu – Sezon 1 (propozycja)

### Roster (12 zawodników, 4 kategorie wagowe)

| Kategoria | Zawodnicy |
| --- | --- |
| Lekka | Igor „Iskra”, Ola „Gilotyna”, Rudy Rafa |
| Średnia | Kasia „Młot”, Nina „Nokaut”, Tomasz Taran |
| Półciężka | Wiktor Stal, Zenek „Zapaśnik”, Bartek „Beton” |
| Ciężka | Żelazny Bogdan, Marek „Mur”, Mistrz Grom |

### Numeracja i lista kart

| Numery | Co | Liczba |
| --- | --- | --- |
| 001–060 | 12 zawodników × wersje 1–5 (zawodnik n ma numery od 5n−4 do 5n) | 60 |
| 061 | Moment: Nokaut Roku – Nina „Nokaut” (6) | 1 |
| 062 | Moment: Debiut Roku – Igor „Iskra” (6) | 1 |
| 063 | Event: Gala w Gdańsku – Kasia „Młot” (6) | 1 |
| 064 | Event: Gala w Łodzi – Marek „Mur” (6) | 1 |
| 065 | Legenda: Stary Wilk (7) | 1 |
| 066 | Starcie: Grom vs Żelazny Bogdan (7) | 1 |
| 067 | Starcie: Kasia vs Nina (7) | 1 |
| 000 | Unikat: Pas Wszechczasów (10 egz.) | 1 wpis w albumie |

**Razem 68 wpisów w albumie.** MVP może zacząć od 6 zawodników (30 kart) + 2 specjalnych + Unikat.

Dodatki (Pasy Mistrzowskie, Debiutanci, Nokauty Roku) mają własne mniejsze pule tego samego typu: wersje zawodników plus więcej kart 6–7. Unikat jest **jeden na serię**, nie na dodatek.

### Album

- Strona = kategoria wagowa: wiersz na zawodnika, 5 slotów na wersje 1–5.
- Osobna strona „Specjalne” (061–067) i osobne miejsce na Unikat (pokazuje wszystkie posiadane numery, np. „03/10, 07/10”).
- Cele albumowe (przykłady):

| Cel | Nagroda |
| --- | --- |
| Wersja 1 wszystkich zawodników kategorii | $ + perk z GDD sekcja 5 |
| **Komplet zawodnika** (wersje 1–5) | Stały +10% do ceny bazowej kart tego zawodnika i +hype |
| Wszystkie Eventy | Diamentowa paczka ulepszeń |
| Wszystkie karty 1–7 serii | Duża nagroda + Renoma przy zamknięciu sezonu |

## 6. Losowanie boostera

### Łańcuch awansu

Każdy slot ma poziom startowy, a potem rzuca w górę, dopóki rzut się udaje:

| Krok | Szansa awansu (zwykły booster) |
| --- | --- |
| 1 → 2 | 12% (tylko sloty 1–4) |
| 2 → 3 | 20% |
| 3 → 4 | 20% |
| 4 → 5 | 15% |
| 5 → 6 | 15% |
| 6 → 7 | 20% |

- Sloty 1–4: start z poziomu 1.
- Slot 5: start z poziomu 2 (gwarancja „co najmniej Niepospolita”).

### Wynikowe szanse (zwykły booster)

| Poziom | Slot 5 | Każdy ze slotów 1–4 | Średnio kart na booster | Mniej więcej 1 na |
| --- | --- | --- | --- | --- |
| 1 | – | 88% | 3,52 | – |
| 2 | 80% | 9,6% | 1,18 | – |
| 3 | 16% | 1,92% | 0,237 | 4 boostery |
| 4 | 3,4% | 0,41% | 0,050 | 20 boosterów |
| 5 | 0,51% | 0,061% | 0,0075 | 132 boostery |
| 6 | 0,072% | 0,0086% | 0,0011 | 938 boosterów |
| 7 | 0,018% | 0,0022% | 0,00027 | 3 754 boostery |
| U | `1/40 000 × SEALED/10` na booster | – | – | ≥ 40 000 boosterów |

### Wybór karty po poziomie

- Poziom 1–5: losowy zawodnik z rosteru (równe wagi), wersja = poziom.
- Poziom 6: losowa karta z puli Momentów i Eventów.
- Poziom 7: losowa karta z puli Legend i Starć.
- Pule i wagi są danymi (`.tres`), żeby dało się je balansować bez kodu.

### Produkty

| Produkt | Zawartość | Modyfikacja łańcucha |
| --- | --- | --- |
| Booster | 5 kart | brak |
| Pack | 6 boosterów | brak |
| Pack Premium | 6 boosterów | wszystkie szanse awansu ×1,5; jeden losowy booster ma slot 5 startujący od poziomu 3 |
| Pack Kolekcjonerski | 4 boostery | szanse ×2; jeden losowy booster ma slot 5 startujący od poziomu 4 |

Mnożnik nigdy nie podnosi pojedynczej szansy awansu powyżej 60%. Ulepszenia i drzewko też działają jako mnożniki na wybrane kroki łańcucha.

### Pseudokod

```
func roll_booster(product, set):
    cards = []
    for slot in 1..5:
        start = 2 if slot == 5 else 1
        if slot == 5 and booster.boosted_start: start = booster.boosted_start
        tier = start
        while tier < 7 and rng.randf() < min(0.6, BASE_UP[tier] * product.mult * player_mods(tier)):
            tier += 1
        cards.append(pick_card(set, tier))
    # Unikat – osobny rzut, zastępuje slot 5
    sealed = world.sealed_count(set.unique_id)
    if sealed > 0 and rng.randf() < BASE_UNIQUE * difficulty.unique_mult * sealed / 10.0:
        serial = world.take_random_sealed(set.unique_id, owner = PLAYER)
        cards[4] = make_unique_instance(set.unique_id, serial)
    for c in cards: c.condition = roll_condition(opener_care)
    return cards
```

## 7. Ceny bazowe i ekonomia

| Poziom | Cena bazowa |
| --- | --- |
| 1 | $0,10 |
| 2 | $0,40 |
| 3 | $2 |
| 4 | $10 |
| 5 | $60 |
| 6 | $400 |
| 7 | $2 000 |
| U | $100 000 |

```
cena = cena_bazowa × hype_zawodnika_lub_karty × mnożnik_stanu × mnożnik_wariantu × bonus_kompletu
```

- Wartość oczekiwana zwykłego boostera po cenach bazowych (bez Unikatu) ≈ **$3,21**, przy cenie boostera **$5**. Zgodnie z GDD: na początku otwieranie samo w sobie nie jest opłacalne; zysk dają cele albumowe, a później hype, stan i grading.
- Unikat: cena rośnie, gdy w stanie `SEALED` zostaje mniej egzemplarzy (`× (1 + (10 − SEALED) × 0,1)`).

## 8. Warianty (aktualizacja względem GDD)

Wersje 1–5 i poziomy 6–7 to **rzadkość**. Warianty to rzadkie dodatki na konkretnym egzemplarzu:

| Wariant | Gdzie | Szansa | Efekt |
| --- | --- | --- | --- |
| Autograf | tylko wersja 5 | 10% | cena ×3, osobna ikona |
| Błąd druku | dowolna karta 1–7 | 0,1% | cena ×10, osobne miejsce w albumie |
| Refraktor kolorowy | wersje 1–3 | 1% | cena ×2, folia CHROME |

Numeracja `x/N` jest zarezerwowana **wyłącznie dla Unikatów**, żeby gracz kojarzył numer z limitem w świecie.

## 9. Model danych (Godot)

```
RarityTier (Resource)    id: int 1..7 | 99 (Unikat), name, frame_color, foil_type, pk_value, base_price
FighterDef (Resource)    id, name, nickname, weight_class, hype_base, art_versions: Array[Texture2D] (5)
CardDef (Resource)       id ("kc_s1_012"), set_id, number, kind (FIGHTER_VERSION | MOMENT | EVENT | LEGEND | CLASH | UNIQUE),
                         tier, fighter_ids: Array[String] (0–2), version (1..5 lub 0), title, art, base_price_override
SetDef (Resource)        id, series_id, fighters: Array[FighterDef], cards: Array[CardDef], unique_card: CardDef,
                         pools_by_tier: Dictionary[int, Array[CardDef]] (budowane przy starcie)
ProductDef (Resource)    id, boosters: int, up_multiplier: float, boosted_start: int (0 = brak), price
CardInstance (zapis)     uid, card_id, condition (1–10), variant, serial (tylko Unikat, 1–10), source (PULLED | BOUGHT | TRADED), graded
WorldRegistry (autoload) unique_copies[set_id] = [ {serial, state, owner_name, listed_until} × 10 ]
```

Zapis gry: `WorldRegistry` w osobnej sekcji `world`, która nie jest czyszczona przy prestiżu.

## 10. Kryteria akceptacji i testy

- [ ] Symulacja 1 000 000 boosterów daje rozkład poziomów zgodny z tabelą w sekcji 6 (tolerancja ±5% względnie dla poziomów 1–5).
- [ ] Slot 5 nigdy nie ma poziomu 1.
- [ ] Dla każdego Unikatu w każdej chwili: dokładnie 10 egzemplarzy, numery 1–10 unikalne, suma stanów = 10.
- [ ] Rynek i aukcje nigdy nie pokazują egzemplarza w stanie `PLAYER` jako oferty NPC.
- [ ] Gdy `SEALED = 0`, żaden booster nie zwraca Unikatu.
- [ ] Prestiż nie zmienia `WorldRegistry`; nowa gra go resetuje.
- [ ] PK naliczane tylko za pierwszą kopię karty ze źródła `PULLED`.
- [ ] Wszystkie szanse, ceny i pule pochodzą z plików danych, nie z kodu.
- [ ] RNG z seedem: ten sam seed = te same wyniki (testy deterministyczne).

## 11. Założenia do potwierdzenia

- ~~Unikat jest jeden na serię~~ **Potwierdzone:** każda seria ma własny Unikat w 10 egzemplarzach (Klatka Chaosu 10, Bąbelkowo 10, Złota Liga 10, Legendy Areny 10).
- Nazwy poziomów 6 „Mityczna” i 7 „Ikoniczna” oraz Unikatu „Pas Wszechczasów” są robocze.
- Czy Unikat ma być powiązany z finałem gry („Karta Zero”, GDD sekcja 15)?
- Szanse świata (`world_pull_chance`, `npc_list_chance`) i `base_unique_chance` zależą od poziomu trudności – wartości do balansu.

## Polecenie dla Claude Code (przykład)

> Przeczytaj CLAUDE.md, docs/GDD.md i docs/KARTY_I_RZADKOSC.md. Zaimplementuj w Godocie 4 model danych z sekcji 9, losowanie boostera z sekcji 6 i WorldRegistry z sekcji 4 dla serii Klatka Chaosu (MVP: 6 zawodników, 2 karty specjalne, Unikat). Dodaj testy z sekcji 10 (prosty runner w scenie testowej albo GUT). Zanim zaczniesz, pokaż mi plan plików.
