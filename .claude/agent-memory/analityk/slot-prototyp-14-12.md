---
name: slot-prototyp-14-12
description: 14.12 prototyp matematyczny nowej koncepcji „slot” (Python, poza repo) – struktury A/B/C/D + Bęben Zsypu, kluczowe dźwignie i pułapki modelu
metadata:
  type: project
---
14.12.2026 autor chce nowej koncepcji: rdzeń = automat (slot) w świecie Klepsydry. Zrobiłem model zasad w Pythonie (wyjątek od zasady „bez modelu w Pythonie” – gry slotowej nie ma w kodzie; wynik oznaczać [model]). Skrypty w scratchpadzie sesji (ulotne): slot.py (A ante / B czas / C Lata / D akty Badacza D), zsyp.py („Bęben Zsypu” Badacza A).

**Why:** decyzja o strukturze pętli przed Godotem; badacze równolegle (CloverPit, LBaL, Balatro).
**How to apply:** przy kolejnym zadaniu o slocie – odtworzyć model od rekomendacji, nie od zera. Wnioski, które się powtarzały:
- najczulsze: koszt spinu w piasku (3/4/5 s → ekspert 49/9/2%), krzywa raty (×1,5/1,6/1,7 → 29/14/9%), piasek startowy;
- liniowa rata za łatwa dla mocnych pul, ×2 zabija wszystkich; ×1,7 + q1 12 (12 rund × 12 spinów) daje rozsądny 0%, ekspert 9%, kampania ekspert 7 runów przy Bliznach ×0,6;
- dominanta puli: koncentracja + wild (Oko); max stawka i podwój-albo-nic 45% to pułapki; hold ma wartość;
- Zsyp: spłata Daniny piaskiem dominuje, gdy kurs < 4 s/Krew; odblokowania jako meta nie pomagają słabym graczom;
- D (akty + pominięcie rundy + kredyt w Latach) za łaskawe dla eksperta (kampania 2 runy).
- Pułapka narzędzia: multiprocessing z heredoc/stdin na macOS wisi (spawn) – zawsze plik .py z `if __name__`; nie używać pkill (inne agenty liczą równolegle).

**15.12 A1 profile Maszyn (Bęben Zsypu, [model], scratchpad slot/A1/profile.py, raport slot/A1_maszyny.md):**
- dosłownie „Wyrok = 3 te same” przy 2 kopiach/grzech = hit 0% (losowanie bez zwracania), „Pokuta = 3 różne” = 87% – profile odwrotne do briefu; propozycja: Wyrok para 3 / trójka 20, Pokuta X 4 różne 4 / 5 różnych 15 (×2 Niewinny), Spowiedź 115; koszt 4 → EV/k ≈ 0,91/0,93/0,90;
- kara liniowa (kredyt Lat 1:1) = wybór wg EV (+2% EV → 100% decyzji); potrzebna stała część kary (A≈0,5Q, μ≈1,5) → W ≤ 0,75×EV, P ≥ 1,25×, S przy ≥ 3×;
- −Demon i Kat‑wild to dominanty worka; „obie za 2×” zawsze gorsze od wyboru, za <2× dominuje.

**15.12 A3 postacie (Bęben Zsypu, [model], slot/A3/model2.py + run2.py, raport slot/A3_postacie.md):**
- baza: worek 17 bez zwracania, rząd 0 Pokuta / 1–2 Wyrok, HOLD musi kosztować ~1 piasku (przy 3 = pułapka, bez HOLD lepiej); śmierć prawie zawsze z piasku, Lata nie zabijają → koszty w Latach tanie;
- B3 dosłownie: Skazaniec bez kupna czasu 13%, Pokutnik Ślub 100% (rząd Pokuty bez ryzyka + Niewinny pod Ślubem = stałe ×2), Rzeźnik 91–98% (dźwignia = min. typów w worku, nie cena), Hazardzista 50% martwy/pułapka, Zegarmistrz B3 OK;
- zestaw w ±10 pp (2 seedy, kwota 1,13–1,17): Skaz kupno ×1,5; Rzeźnik 12+4, min 4 typy; Pokutnik 0,5/spin ×2 + para zrywa + bez ×2 Niewinnego; Hazard 60% jedno PODWÓJ + HOLD; Zegar bez zmian;
- binarne PODWÓJ = −EV martwe albo +EV automat (98%) – decyzja wymaga wartości zależnej od sytuacji (problem projektu).

**15.12 A2 combo i buildy (Bęben Zsypu, [model], slot/A2/combo2.py + kontrola.py, raport slot/A2_combo.md):**
- brief dosłownie: run binarny (odpalenie do r3–4 → 89–98% przeżyć, bez → 0%), mnożniki ×24–51 p99, nadwyżka do 784× kwoty; przyczyna = mnożniki się mnożą + Passa bez resetu + worek do 5 symboli;
- v2 (suma mnożników, reset Passy, worek ≥ 9, q1 10 ×1,5, stawka od r3, Echo 1×/rundę, Kamień 0,25 cap 2, Trójca +0,5/linię, Niewinny addytywnie): buildy 41–53%, losowy 8%, gm99 ≤ 4,2;
- najsilniejszy efekt = śnieżka startu: +15 Krwi po r1 = +9…+14 pp (kontrola gotówkowa → indeks wartości relikwii = Δ/Δgotówki); dżokery (Kat 10, Niewinny 8) 3–4× za tanie; stawka ×3 obowiązkowa;
- rozbieżność do rozstrzygnięcia: u mnie zabija kredyt Lat, w A3 piasek; A2 losuje ze zwracaniem, A1 bez.
