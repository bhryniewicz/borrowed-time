---
name: project-badanie-slot-czas-klasy-14-12
description: Badanie 2026-12-14 dla NOWEJ koncepcji slotowej (spin, rundy, sklep) – czas jako waluta/presja w grach losowych + klasy postaci w deckbuilderach; wynik tylko w odpowiedzi (bez pliku w docs/research)
metadata:
  type: project
---

Zlecenie Reżysera 2026-12-14: koncepcja = kręcenie na maszynie losującej, rundy, sklep; inny Badacz robił ogólnie slot-roguelike (CloverPit/LBAL/Balatro). Ja: (A) czas, (B) klasy. **Bez plików w repo** – raport poszedł przez SubagentHandback.

**Czas – wzorce (fakty ze źródeł):** nikt nie liczy realnego zegara przy decyzjach w sklepie (HMH: wioska stoi + statua resetuje 30 s za rosnącą cenę; Dead Cells: sklepy/skarbce/przejścia nie liczą się do drzwi 2/8/15/26 min; VS 15/20/30 min = pasek postępu, Reaper po limicie = sukces). Slot-gry zamieniają czas na próby: CloverPit 3 rundy/termin, LBAL czynsz co N spinów ×12, Slotbound 6 spinów/falę, Balatro 4 ręce/3 discardy. Spin jako krok czasu: **Spinny Dungeon** (Steam 2837790, 04.2026, 92 %/99) – „każdy SPIN przybliża potwory”, bohaterowie m.in. „niszczą własne symbole”. Lata jako waluta czynu: Hero Generations (ruch = rok), *I Ascend Alone to Immortality* (Steam 4147140, XI 2025, tylko CN) – oddech kosztuje lata, spalanie lat za moc. RoR2: zwłoka = rosnący koszt (coeff liniowo + ×1,15/etap), nie śmierć. Superhot = odwrotność „leci gdy zwlekasz”. Devlog slotów z reflexem: „constantly in QTE mode” – ostrzeżenie przed realnym oknem decyzji.

**3 modele dla BT:** M1 spin = ziarno (turowo, piasek ubywa za spin), M2 zwłoka kosztuje (piasek leci tylko po oknie bez decyzji; sklep stoi), **M3 rekomendacja: czas jako stawka i kredyt** (spin kosztuje piasek, dokupienie spinu/czasu drożeje jak statua HMH, kredyt = Lata → Kajdany 25/50/75/90 %, double-or-nothing stawia piasek). M2 tylko jako Krąg/modyfikator.

**Klasy – wzorce:** najlepsze klasy zmieniają relację do losowości, nie liczbę (Dicey: Warrior reroll, Thief kradzież, Robot blackjack push-your-luck, Inventor niszczy sprzęt po walce, Witch księga wg wartości kości, Jester talia; Cavanagh: „different way of dealing with this equipment problem”). Balatro: 4 z 15 talii to czyste liczby (Red/Blue/Yellow/Black), reguły: Plasma/Anaglyph/Ghost/Green. StS: relikt startowy = zasada od 1. tury; odblokowanie = ukończ run (nawet przegrany) poprzednią, Watcher = boss aktu 3. Peglin: klasa = relikt + 1 orb; odblokowanie czynem w runie (50 Spinfection / 100 Ballwark / 7 szlamowych pegów) – gracze narzekają: warunki ukryte, RNG. CloverPit: brak klas, 27 Memory Cards = modyfikatory na start (Fixation 7×1 spin, Screen Addiction 1×21). LBAL/Slots & Daggers: brak klas. Slotbound Cores (48) wybierane w runie – nie klasa. **Nasze postacie dziś = ±15 % ceny (Balatro Red/Blue) – za słabe na „decyzje”.** Propozycje: Skazaniec „Ostatnie ziarno”, Rzeźnik niszczy symbol za Krew (chudnąca pula), Pokutnik lepki symbol ładujący Dusze, Hazardzista PODWÓJ (jawna szansa, stawka piasek), Zegarmistrz HOLD bębna za drożejący piasek + COFNIJ spin za Lata.

**Why:** autor odrzucił poprzednią wersję („krótka, nie wciąga, zero interakcji”); klasy i czas mają dawać decyzje przy prostocie.
**How to apply:** przy pytaniach o zegar w slocie – M3 (stawka/kredyt), nigdy realny zegar w sklepie; przy klasach – jedna zasada przy bębnie + 1–2 symbole startowe + jawne odblokowanie czynem w runie. Pytania otwarte: czy spin ma kosztować piasek czy czas ma być tylko stawką; czy Lata zostają jako kredyt; czy postacie mają osobne akcje w GameAPI (hold/destroy/double).

Powiązane: [[project-badanie-czas-jako-waluta-30-11]], [[project-badanie-dynamika-27-11]], [[project-badanie-demon-wierzyciel-30-11]], [[reference-zrodla-gier]].
