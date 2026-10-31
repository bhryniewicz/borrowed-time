---
name: projekt-perkow
description: "Proces wymyślania i zapisywania zawartości ulepszeń „Borrowed Time” – perki za Blizny (7 gałęzi × 3 tiery), Karty Losu (7 typów, rzadkość 1–7, Koperty), poziomy Schematów. Zasady dobrego perka, archetypy, checklista odsiewu, koszty, schematy zasobów .tres (PerkDef, FateCardDef, EnvelopeDef, SchematicDef), teksty PL/EN, format raportu. Używaj przy każdym tworzeniu, przeglądzie lub balansie perków i kart."
---

# Projektowanie perków i zawartości

Źródła: `docs/KONCEPT.md` §7–10, `docs/PLAN_IMPLEMENTACJI.md` §1 (klasy) i AC kamieni M4/M5, szkic `docs/perki/2026-10-21-szkic-z-paczki-agentow.md`.

## Co jest zawartością (Twoje), a co mechaniką (nie Twoje)

| Zawartość – projektujesz | Mechanika – zamawiasz u Mechanika |
| --- | --- |
| „+30 s piasku na start” | Czy `start_sand` istnieje jako pole `Balance` |
| Perk „+1 miejsce na pomocnika” | Pole `helper_slots` w `Balance` i jego obsługa |
| Karta „Przez 20 s klepsydra leci 2× szybciej” | Efekt `SandSpeedMult` (podklasa `CardEffect`) |
| Poziomy Wahadła I–III (koszt, trwałość, nagroda) | Jak działa pułapka typu Wyrok |

## Zasady dobrego perka w tej grze

1. **Zmienia decyzję albo otwiera styl gry.** Najlepsze perki sprawiają, że gracz gra inaczej (styl Katów, Spowiedników, hazardzista). Czyste „+X%” są potrzebne, ale jako kręgosłup, nie jako cała gałąź.
2. **Fantazja z klimatu.** Nazwa i opis z piwnicy demona: piasek, szkło klepsydry, łańcuchy, rdza, krew, pakty, blizny. Bez języka korporacyjnego („efektywność”, „bonus do produktywności”).
3. **Jedno zdanie z liczbą.** Opis mieści się w jednym zdaniu i podaje konkret: „+1 Gniazdo i +1 miejsce w kolejce”. Bez „trochę”, „nieco”.
4. **Czytelny koszt alternatywny.** Gracz zawsze wybiera między kilkoma zakupami; żaden nie powinien być oczywisty po 5. życiu.
5. **Kompromisy są dozwolone i dobre.** Głodny Demon: więcej ofiar, gorsza cena Duszy. Kompromis musi być widoczny w opisie.
6. **Uczciwy hazard.** Ulepszenia hazardu zwiększają szczęście w granicach statów (stat kursów ma twardy limit w `Balance`, np. max +0,25); nic nie gwarantuje wygranej ani nie ukrywa szans.
7. **Szanuj obie ścieżki.** Na każde 2 perki wzmacniające zabijanie przypada przynajmniej 1 wzmacniający ocalanie (i odwrotnie). Nastrój Demona jest od tego, żeby skrajności kosztowały.
8. **Meta ostrożnie.** Perki na Blizny (`scar_mult`) przyspieszają wszystko – mało poziomów, wysoka cena.

## Archetypy (żeby nie powtarzać „+10%”)

| Archetyp | Przykład | Typowy zapis |
| --- | --- | --- |
| Kręgosłup | Zapas piasku | `modifiers = {"start_sand": {"add": 30}}` |
| Skala | Kolejne gniazdo | `start_nests` +1 i coś, co je zapełnia (`queue_size`, tempo ofiar) |
| Kompromis | Głodny demon | dwa modyfikatory, jeden ujemny |
| Odblokowanie | Klucz do Warsztatu | pole klucza/flagi w `PerkDef` (ustala Mechanik) |
| Wiedza | Widoczny grzech | flaga (ustala Mechanik) |
| Hazard | Lepsze kursy w Zakładzie | stat z twardym limitem |

## Drzewko (KONCEPT §10, PLAN M5)

7 gałęzi × 3 tiery: `HOURGLASS`, `TRAPS`, `VICTIMS`, `HELPERS`, `ENVELOPES`, `GAMBLE`, `KEYS`. Tier 2 wymaga tieru 1 tej gałęzi, tier 3 – tieru 2. Zmiana struktury (nowa gałąź, więcej tierów, perki wielopoziomowe) = pytanie do autora przez Reżysera.

## Proces

1. **Diagnoza luki.** `python3 tools/harness/balance_sim.py --lives 20` (gdy działa). Szukaj: zastoju (życia bez zakupu), pustych gałęzi, fazy bez ciekawych wyborów, stylu z konceptu bez wsparcia. Zapisz lukę jednym zdaniem.
2. **Kandydaci (8–12).** Tabela: nazwa, gałąź/typ, archetyp, fantazja (pół zdania), efekt (skrótem), koszt, ryzyko.
3. **Odsiew** według checklisty. Odrzucone zostaw w `docs/perki/<data>-<temat>.md` z powodem.
4. **Wybór** i uzasadnienie jednym zdaniem.
5. **Zapis danych.** `.tres` (schematy niżej) + `localization/strings.csv` (PL, EN) + ikony: puste pole + wpis `missing` w `art/manifest.json` + jedna zbiorcza prośba do Grafika w `docs/KOLEJKA.md`.
6. **Weryfikacja.** `python3 tools/harness/harness.py dane` (musi być OK) i `sym`.
7. **Raport.**

## Checklista odsiewu

- [ ] Da się go złożyć z pól `Balance` (`STATY.md`) i efektów z `EFEKTY.md` (albo jest prośba w kolejce).
- [ ] Nie dubluje istniejącego perka pod inną nazwą.
- [ ] Opis ma jedno zdanie i liczbę.
- [ ] Ma sens w konkretnej fazie gry (wpisz, w której).
- [ ] Nie robi z hazardu pewniaka, nie ukrywa szans.
- [ ] Nie łamie zasady „Śmierć to postęp”.
- [ ] Symulator: perk nie daje >60% dłuższego życia; jeśli 0% – wiesz dlaczego.
- [ ] Nazwa nie koliduje ze słownikiem i nie kopiuje „Piły”.

## Koszty (Blizny, ROBOCZE)

| Tier | Koszt | Uwagi |
| --- | --- | --- |
| 1 | 3–8 | pierwszy zakup po życiu 1 |
| 2 | 10–25 | |
| 3 | 30–60 | klucze i meta (`scar_mult`) na górze widełek |

Odniesienie: cel PLAN M9 – życie 1 ≈ 3–4 min, życie 10 ≈ 10–15 min, 100 lat ≈ 6–10 h gry.

## Schematy zasobów

Pola klas ustala Mechanik (PLAN §1); sprawdź aktualną klasę w `scripts/resources/` przed zapisem. Minimum:

```
[gd_resource type="Resource" script_class="PerkDef" load_steps=3 format=3]

[ext_resource type="Script" path="res://scripts/resources/perk_def.gd" id="1"]
[ext_resource type="Texture2D" path="res://assets/sprites/icons/icon_perk_zapas_piasku.png" id="2"]

[resource]
script = ExtResource("1")
id = &"spare_sand"
name_key = "PERK_SPARE_SAND_NAME"
desc_key = "PERK_SPARE_SAND_DESC"
icon = ExtResource("2")
branch = 0
tier = 1
cost_scars = 4
modifiers = {"start_sand": {"add": 30.0}}
```

- `PerkDef`: `id`, `name_key`, `desc_key`, `icon`, `branch`, `tier`, `cost_scars`, `modifiers` (pole `Balance` → `{"add": x}` / `{"mult": y}`).
- `FateCardDef`: `id`, `name_key`, `desc_key`, `icon`, `type` (TIME, PARTS, SCHEMATIC, VICTIM, CURSE, PACT, KEY), `rarity` 1–7, `timing` (INSTANT/HAND/PERMANENT), `effect: CardEffect` (sub_resource).
- `EnvelopeDef`: `id`, `name_key`, `price_type` (BLOOD/SAND/EVENT), `price`, `card_count`, `rarity_weights` (7 liczb), `allowed_types`.
- `SchematicDef`: `id`, `trap: TrapDef`, `level` 1–3, `parts` (part_id → ilość), `sand_cost`, `durability_bonus`, `yield_mult`.
- Id w danych po angielsku, snake_case (konwencja kodu); polska nazwa tylko w `strings.csv`.

## Zasady kart

- Rzadkość 1–7 (P-005): ramki `Pal.FATE_FRAME`, rzadkość 7 z `demonic_holo`. Rzadkie karty „opowiadają historię”, pospolite – drobne i częste.
- Klątwy: ok. 15–25% kart w Szarej i Czerwonej Kopercie; Czarna – skrajna w obie strony. AC M4: klątwa „2× FALL” podwaja tempo piasku na 20 s.
- Karta HAND musi dawać wybór „kiedy”, inaczej INSTANT.
- Kronika: komplety rodzajów dają bonus – sprawdź, do którego kompletu należy nowa karta.

## Teksty

- `localization/strings.csv`: `KLUCZ,pl,en`. Tekst z przecinkiem w cudzysłowie.
- PL: krótko, liczby cyframi, jednostki „s”, „min”, „%”. EN: naturalnie, ta sama liczba.
- Nazwy na kartach/przyciskach Silkscreen WIELKIMI LITERAMI – pilnuj długości (panel ma ok. 100–140 px).

## Raport

```
| id | nazwa | gałąź/typ | efekt | koszt | życie / Blizny (sym) |
|----|-------|-----------|-------|-------|----------------------|
Luka, którą to łata: …
Ostrzeżenia harnessu: …
Prośby: Q-…
Pytania do autora: …
```
