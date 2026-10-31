# Maszyna HD – drzewko perków w grze (na to życie)

Odtworzone z rozmowy „Drzewko perków artefaktu” (28.10.2026). W tamtej rozmowie Claude nie pisał osobnego pliku .md – ustalenia były w odpowiedziach i w danych makiety `ScreenUpgradeTree-HD.html` (źródła `machine.src.html` → v1 i `machine2.src.html` → v2). Poniżej zebrane wszystkie ustalenia, dane węzłów i propozycje. Kanwa Design: „Maszyna HD – drzewko perków w grze” (artefakt `ArDYBmBNaBRB7pdiwVvFg1`), trzy plansze: ekran HD 1920×1080, całe drzewko w widoku ×2 (2040×1480), arkusz premii z ikonami.

Status: **propozycje, nie ustalenia**. Nic z tego nie trafiło jeszcze do systemu designu „Borrowed Time” (sekcja „Perki w grze”, `ScreenUpgradeTree`).

---

## 1. Polecenie autora

1. (v1) „Zrób mi w grze – nie to globalne – całe drzewko perków; ma być mechaniczne jak teraz, ale z lepszą jakością graficzną i z wymyślonymi ikonami.”
2. (v2) „Tak jak przy globalnych perkach będzie musiało być większe – o wiele więcej perków, bo to na run. Musi ich być więcej niż globalnych. Ale tu nie chodzi o nowe mechaniki, tylko **premie, z czasem (im dalej idziemy) większe**.”

Claude zrozumiał „premie z czasem, im dalej idziemy” jako premie rosnące z każdym pierścieniem od środka (napędu). Do potwierdzenia: czy mają też rosnąć z czasem trwania życia albo czy ceny mają drożeć z każdym kupionym perkiem (łatwe do dodania).

---

## 2. Wersja 1 (20 węzłów) – styl i układ

**Co się zmieniło względem dotychczasowego ekranu Maszyny:**
- **Styl ten sam:** metal, rury i zębatki na siatce rysunku technicznego, układ krzyża z napędem-klepsydrą w środku i cztery gałęzie po 4–6 węzłów.
- **Węzły:** duże zębatki z nitowaną płytką i okienkiem na ikonę 16×16 (zamiast pustych kółek). **Ranga to kolor ramki płytki.** Węzeł kluczowy na końcu gałęzi ma podwójną ramkę i wymaga obu rur (obu poprzedników).
- **Rury:** równo połączone, z kołnierzami przy płytkach i nitem na zagięciu. W kupionych płyną ziarna piasku.
- **Napisy:** pod każdą zębatką nazwa, przy dostępnych także cena w piasku. Gdy piasku brakuje, cena robi się `alarm`.
- **Karta w panelu:** podgląd węzła w powiększeniu, efekt, wymagania z odhaczeniem i cena („SAND · PAID AT ONCE”).
- **Sterowanie:** klik w zębatkę, ← → zmiana zębatki, Enter instaluje (odejmuje piasek i odblokowuje sąsiadów), Esc wraca; przycisk „BACK TO THE CELLAR”. Zębatki obracają się klatkami (ćwierć zęba na klatkę, 4 klatki).
- **Stany zębatki** (arkusz ikon): installed, available, locked, selected, key, key locked.
- **Rangi (TIER):** I `ash-light`, II `flesh-dark`, III `flesh`, IV `blood`, V `alarm`.
- Paleta identyczna z `tokens.json` systemu („jeden motyw – ciemna piwnica”).

### 2.1 Ikony (wymyślone od zera w palecie gry)

- **DRIVE:** oliwiarka (oilcan), korba (crank), koło zamachowe (flywheel), manometr (gauge), miech (bellows), żelazne serce (ironheart).
- **SPRING:** sprężyna (coil), ostrze (keenedge), dźwignia (lever), spust (trigger), odważnik (weight), żelazne szczęki (ironjaws).
- **HOOK:** hak (meathook), łańcuch (chain), lampa-przynęta (lurelamp), sieć (dragnet).
- **FLOOR:** kratka ściekowa (drain), wiadro (pail), lejek (funnel), cysterna (cistern).

### 2.2 Węzły v1 (nazwy, efekty i ceny to propozycje Claude)

| Gałąź | Id | Ranga | Nazwa | Efekt | Cena (piasek, s) |
| --- | --- | --- | --- | --- | --- |
| DRIVE | r1 | I | OIL CAN | Machines work 10% faster. | 20 |
| DRIVE | r2 | II | CRANK | Every 5th cycle runs twice. | 35 |
| DRIVE | r3 | I | FLYWHEEL | The first cycle after a victim steps in is instant. | 20 |
| DRIVE | r4 | III | GAUGE | Below 1:00 of sand, Machines work 25% faster. | 50 |
| DRIVE | r5 | II | BELLOWS | Idle Machines cool down twice as fast. | 35 |
| DRIVE | r6 | IV (klucz) | IRON HEART | Machines never stall. Every kill puts 2 s back into the hourglass. | 70 |
| SPRING | l1 | I | COIL | +10% Blood from every kill. | 20 |
| SPRING | l2 | II | KEEN EDGE | Kills leave bigger stains: +1 Blood per stain. | 35 |
| SPRING | l3 | I | LEVER | Building a Machine costs 0:10 less sand. | 20 |
| SPRING | l4 | III | HAIR TRIGGER | 15% chance that a kill starts the next cycle at once. | 50 |
| SPRING | l5 | II | DEADWEIGHT | Victims struggle 20% shorter. | 35 |
| SPRING | l6 | V (klucz) | IRON JAWS | Once per life, one Machine kills at once, whatever its cycle. | 90 |
| HOOK | u1 | I | MEAT HOOK | The victim queue moves 15% faster. | 20 |
| HOOK | u2 | II | CHAIN | +1 victim waiting in the queue. | 35 |
| HOOK | u3 | II | LURE LAMP | Victims walk to the closest free Machine. | 35 |
| HOOK | u4 | IV (klucz) | DRAGNET | Every 10th victim comes in a pair. | 70 |
| FLOOR | d1 | I | DRAIN | Stains dry 30% slower. | 20 |
| FLOOR | d2 | II | PAIL | One click collects every stain in the room. | 35 |
| FLOOR | d3 | III | FUNNEL | 10% of collected Blood turns into sand (1 Blood = 1 s). | 50 |
| FLOOR | d4 | V (klucz) | CISTERN | Blood over the cap is kept, not spilled. | 90 |

Połączenia v1: hub → r1 → (r2, r3) → (r4, r5) → r6; hub → l1 → (l2, l3) → (l4, l5) → l6; hub → u1 → (u2, u3) → u4; hub → d1 → (d2, d3) → d4. Węzeł kluczowy wymaga obu poprzedników.

Uwaga Claude: do przemyślenia, czy nazwy gałęzi (DRIVE, SPRING, HOOK, FLOOR) i tematy perków pasują do tego, co Maszyna ma robić w grze – od tego zależy, czy ikony zostają.

---

## 3. Wersja 2 (70 zębatek) – tylko premie

**Jak to jest zbudowane:**
- **Rozmiar:** **70 zębatek**, ponad dwa razy więcej niż 34 perki Drzewa Blizn. Plansza (960×700 px rysunku, ×3) jest większa od ekranu, więc przesuwa się ją przeciąganiem. Zoom ×2/×3, przycisk CENTER i minimapa jak na Drzewie Blizn; mapa skacze po kliknięciu.
- **Same premie, bez nowych mechanik:** każda gałąź ma **3 tory**, a każdy tor to jedna statystyka.
- **Wartości rosną z odległością od napędu** (np. prędkość +2%, +2%, +3% … aż do +5%), a ceny w piasku rosną razem z nimi.
- **Mocniejsze węzły:** w połowie dłuższych gałęzi (DRIVE, SPRING) jest jeden większy węzeł „NOTABLE” (FLYWHEEL +8% prędkości, COIL +10% krwi; ranga IV, cena 45). Na końcu każdej gałęzi jest **węzeł kluczowy „KEYSTONE”** z największą premią (ranga V, cena 90).
- **Wybór ścieżki:** między torami są poprzeczne rury co drugi pierścień (k = 0, 2, 4, 6). Zębatkę można kupić, gdy **którykolwiek sąsiad** jest zainstalowany. Węzeł kluczowy łączy się ze wszystkimi trzema torami.
- **Panel boczny:** wybrana premia, pod nią „TOTAL · SPEED +4% → +7%” (ile będzie łącznie po zakupie), niżej lista sum wszystkich 13 premii w tym życiu.
- **Kierunek przepływu piasku** w rurach: od napędu na zewnątrz (odległość BFS od huba).
- Na starcie makiety zainstalowane: `r1_0`, `r1_1`, `r0_0`, `l1_0`, `u1_0`; piasek 252 s.

### 3.1 13 premii (statystyki)

| Kod | Nazwa | Opis | Znak / jedn. | Ikona |
| --- | --- | --- | --- | --- |
| sp | SPEED | Machine speed | +% | oilcan |
| cd | COOLDOWN | Machine cooldown | −% | bellows |
| dc | DOUBLE | Chance a cycle runs twice | +% | crank |
| bl | BLOOD | Blood per kill | +% | keenedge |
| bc | BUILD | Sand to build a Machine | − S | lever |
| st | STRUGGLE | Victim struggle time | −% | weight |
| qv | QUEUE SPD | Victim queue speed | +% | meathook |
| qz | QUEUE | Victims waiting in the queue | + (szt.) | chain |
| so | SOULS | Souls per victim | +% | lurelamp |
| pk | PICKUP | Blood collected from stains | +% | pail |
| sl | STAINS | Time before stains dry | +% | drain |
| bs | TO SAND | Collected Blood turned into sand | +% | funnel |
| cap | BLOOD CAP | Blood you can hold | +% | cistern |

### 3.2 Gałęzie, tory i wartości na kolejnych pierścieniach

| Gałąź (podtytuł) | Oś | Długość | Tor | Wartości k = 0 … len−1 |
| --- | --- | --- | --- | --- |
| **DRIVE** (TEMPO) | pozioma, w prawo | 7 | cd COOLDOWN | −2, −2, −3, −3, −4, −4, −5 % |
| | | | sp SPEED | +2, +2, +3, +3, +4, +4, +5 % |
| | | | dc DOUBLE | +1, +1, +1, +2, +2, +2, +3 % |
| **SPRING** (FORCE) | pozioma, w lewo | 7 | bc BUILD | −2, −2, −3, −3, −4, −4, −5 s |
| | | | bl BLOOD | +2, +3, +3, +4, +4, +5, +6 % |
| | | | st STRUGGLE | −2, −2, −3, −3, −4, −4, −5 % |
| **HOOK** (VICTIMS) | pionowa, w górę | 4 | qz QUEUE | +1, +1, +1, +1 |
| | | | qv QUEUE SPD | +3, +4, +5, +6 % |
| | | | so SOULS | +2, +3, +4, +5 % |
| **FLOOR** (SPILLS) | pionowa, w dół | 4 | sl STAINS | +5, +5, +10, +10 % |
| | | | pk PICKUP | +3, +4, +5, +6 % |
| | | | bs TO SAND | +1, +1, +2, +2 % |

Liczba węzłów: DRIVE 3×7 + klucz = 22, SPRING 22, HOOK 3×4 + klucz = 13, FLOOR 13 → **70**. Proporcje gałęzi 22/22/13/13 – do potwierdzenia.

### 3.3 Rangi i ceny w piasku

- Rangi na pierścieniach: gałęzie 7-węzłowe `[I, I, II, II, III, III, IV]`, 4-węzłowe `[I, II, III, IV]`.
- Cena zwykłej zębatki: gałęzie 7-węzłowe `10 + 5·k` s (10, 15, 20, 25, 30, 35, 40), gałęzie 4-węzłowe `10 + 8·k` s (10, 18, 26, 34).
- NOTABLE (środkowy tor, k = 3, tylko DRIVE i SPRING): ranga IV, cena **45 s**.
- KEYSTONE: ranga V, cena **90 s**.

### 3.4 Węzły kluczowe i wyróżnione

| Gałąź | NOTABLE (k = 3, tor środkowy) | KEYSTONE (koniec gałęzi) |
| --- | --- | --- |
| DRIVE | FLYWHEEL – SPEED +8% | **IRON HEART** – SPEED +15% |
| SPRING | COIL – BLOOD +10% | **IRON JAWS** – BLOOD +20% |
| HOOK | – | **DRAGNET** – QUEUE +3 |
| FLOOR | – | **CISTERN** – BLOOD CAP +25% |

### 3.5 Układ geometryczny (px rysunku, ×3 na ekranie)

- Hub (napęd-klepsydra) w (480, 350).
- Gałęzie poziome: x = hub ± (110 + 48·k), tory w y = hub + (lane−1)·56.
- Gałęzie pionowe: y = hub ± (90 + 56·k), tory w x = hub + (lane−1)·64.
- Keystone leży na przedłużeniu toru środkowego (k = len).

---

## 4. Do ustalenia (po rozmowie)

- [ ] Czy nazwy gałęzi (DRIVE / SPRING / HOOK / FLOOR) i tematy pasują do roli Maszyny w grze.
- [ ] Czy 13 statystyk to właściwy zestaw.
- [ ] Czy proporcje gałęzi 22/22/13/13 pasują.
- [ ] Czy premie mają rosnąć także z czasem trwania życia, czy tylko z odległością od napędu.
- [ ] Czy ceny mają drożeć z każdym kupionym perkiem.
- [ ] Po decyzji: podmienić `ScreenUpgradeTree` i sekcję „Perki w grze” w systemie designu.
