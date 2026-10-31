---
name: balans
description: "Jak balansować ekonomię „Borrowed Time” – gdzie są liczby (Balance i klasy danych w .tres), symulator tools/harness/balance_sim.py (eksport z Godota), cele długości życia z PLAN M9, czytanie ostrzeżeń, jedna zmiana naraz i dziennik docs/balans/LOG.md. Używaj przy zmianie liczb w danych, przy nowych perkach i gdy gra jest za łatwa, za trudna lub stoi w miejscu."
---

# Balans

## Gdzie są liczby (D-005: tylko .tres)

| Co | Plik | Kto zmienia |
| --- | --- | --- |
| Staty bazowe (piasek startowy, tempo, alarm, gniazda, kolejka, mnożnik Blizn, premie grzechów…) | `data/balance.tres` (klasa `Balance`) | Mechanik |
| Pułapki, części, grzechy, ofiary, pomocnicy | `data/traps/`, `parts/`, `sins/`, `victims/`, `helpers/` | Mechanik |
| Perki, karty, koperty (ceny, wagi rzadkości), schematy | `data/perks/`, `cards/`, `envelopes/`, `schematics/` | Projektant perków |
| Cele symulatora | `tools/harness/sim_targets.json` (narzędzie) | Reżyser (za zgodą autora) |

Zmiana balansu = edycja danych, nigdy kodu (PLAN §0.4). Perki modyfikują `Balance` warstwą modyfikatorów, nie plikiem.

## Symulator

```
python3 tools/harness/balance_sim.py --lives 20
python3 tools/harness/balance_sim.py --lives 20 --strategy branch:TRAPS
python3 tools/harness/balance_sim.py --json
```

Wejście: eksport `.tres` → `.godot/harness/data.json` (robi go walidator). Dopóki w danych nie ma `Balance` i `PerkDef`, symulator jest POMINIĘTY (info). Adapter `load_inputs` mapuje klasy na model – utrzymuje go Reżyser, a po zatwierdzeniu P-008 Mechanik.

Model (uproszczony): Wyrok w każdym Gnieździe, ofiary w stałym tempie, Dusza od razu za piasek, naprawy co `durability` użyć; po każdym życiu kupuje najtańszy dostępny perk. Próby, Ruletka, Koperty, pomocnicy – poza modelem. Do porównań „przed/po” dobry; bezwzględne czasy – orientacyjnie.

## Cele (PLAN M9, ROBOCZE – do potwierdzenia przez autora)

| Cel | Wartość |
| --- | --- |
| Życie 1 | ≈ 3–4 min (180–240 s) |
| Życie 5 | 5–15 min |
| Życie 10 | ≈ 10–15 min (600–900 s) |
| 100 lat (misja) | ≈ 6–10 h gry |
| Skok między życiami | ≤ 1,8× |
| Życia bez zakupu z rzędu | ≤ 2 |
| Pierwszy zakup | po 1. życiu |
| AC M2 | da się przeżyć > 3:00, sprzedając Dusze (40 s za Duszę) |

## Jak czytać ostrzeżenia

- **„piasek się nie kończy”** – dochód ≥ odpływ; zwykle za dużo piasku z ofiar/Dusz albo za wolny odpływ. Pilne.
- **„skok mocy”** – po zakupie życie wydłużyło się zbyt mocno; podnieś koszt lub obniż wartość.
- **„zastój”** – Blizny rosną wolniej niż ceny; obniż ceny tańszych perków albo dodaj perk do pustej fazy.
- **„perk nic nie zmienia”** – wąskie gardło jest gdzie indziej (np. drugie Gniazdo bez szybszych ofiar).
- **„perk bardzo mocny”** – > 60% dłuższe życie z jednego zakupu.

## Zasady zmian

1. **Jedna zmiana naraz.** Jedna liczba (albo jeden perk), symulator, porównanie.
2. **Zapisuj przed/po** w `docs/balans/LOG.md`:
   ```
   ## YYYY-MM-DD · <kto> · <co zmienione>
   Przed: życie 1 = … s, życie 10 = … s, ostrzeżenia: …
   Po:    …
   Dlaczego: …
   ```
3. **Koszty przed efektami.** Gracz lepiej czuje „droższy” niż „słabszy”.
4. **Mnożniki blisko 1** (0,9–1,15 na zakup).
5. **Meta (Blizny) przyspiesza wszystko** – `scar_mult` drogi i na górze drzewka.
6. Cel nieosiągalny bez zmiany zasad = problem mechaniki → Reżyser.
7. Wartości niezatwierdzone przez autora oznaczaj ROBOCZE (komentarz `# ROBOCZE` przy polu w klasie).

## Typowe dźwignie

| Problem | Pierwsza dźwignia | Druga |
| --- | --- | --- |
| Życie 1 za krótkie | `start_sand` | piasek za Duszę |
| Późne życia za krótkie | tańsze perki skalujące (Gniazda, tempo) | `scar_mult` |
| Za szybki postęp | ceny tier 3 | liczba tierów (pytanie do autora) |
| Naprawy zjadają zysk | koszt naprawy | trwałość pułapek |
