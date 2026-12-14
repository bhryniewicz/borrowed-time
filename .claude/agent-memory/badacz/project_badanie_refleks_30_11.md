---
name: project-badanie-refleks-30-11
description: Badanie 2026-11-30 „refleks i tempo” dla nowej gry (worktree borrowed-time-nowa-fix, raport nowa/docs/research_refleks.md) – bramka refleksu to potrójna kara za spóźnienie + combo na stoperze, nie cierpliwość; P1–P8 z kolejnością testu P1→P2→P7b→P5; 7 pytań do autora
metadata:
  type: project
---

Raport: `/Users/bartoszhryniewicz/Downloads/borrowed-time-nowa-fix/nowa/docs/research_refleks.md` (worktree `borrowed-time-nowa-fix`, folder `nowa/`). Zlecenie autora przez Reżysera 30.11: real-time gry zarządzania/incremental/roguelite, które trzymają tempo bez wykluczania wolniejszych; bez kodu; INDEKS/STAN głównego repo nietknięte (inny worktree, jak przy `research_tresci.md`).

**Diagnoza (z `balance.json`/`machines.json` 30.11):** cierpliwość 10,5→7,5 s (r12) jest hojna; bramka = suma trzech kar za jedno spóźnienie (utracony zysk + ucieczka 6 s +0,525/rundę + zerwane combo do ×2) i combo oparte na stoperze (okno 3,9 s kurczące się). Przepustowość 3 Maszyn startowych ≈ 39/min vs spawn r12 41/min → ucieczki strukturalne nawet dla bota 0,6 s. `game_view.gd` nie ma obsługi klawiatury. Bot 0,6 s = poziom zawodnika (HumanBenchmark mediana 273 ms samej reakcji; APM początkujących < 50).

**Propozycje:** P1 balans do profilu „ludzki” + nowy profil „wolny” 1,5–2,5 s; P2 combo bez stopera (pęka przez zdarzenie, Krótki Lont przywraca stoper jako warunek); P3 kolejka poleceń (numerki, głębokość 2 jako przedmiot) + Maszyna domyślna PPM + klawisze 1/2/3; P4 Kat jako oś progresu z sufitem ≤ ⅓ zabójstw i „nigdy wyjątki” (Ciężcy/Niewinni/Specjalni/Naznaczony); P5 TEMPO 100/85/70 % = mnożnik `dt` całej logiki, bez kary w wyniku, plakietka w dziennym; P6 świat ×0,5 podczas przeciągania albo 1 Wstrzymanie/rundę (nie za piasek – P-118); P7 kary gradientem (a–d: mała płaska, combo zamrożone zamiast zerwane, przelew bez kary, zysk ∝ reszta cierpliwości); P8 runda = lista Potępionych znana w Ladzie, koniec po ostatnim (PlateUp!). Rekomendowany cykl pomiaru: P1 → P2 → P7b → P5 przed nowym UI; metryka rozstrzygająca: średni mnożnik combo i zerwania per profil bota.

**Why:** porównanie wersji 28.11 dało 17 pkt proc. różnicy między botami z samej reakcji (R1) i 25–40 przeciągnięć/min (R2); gatunek docelowy (Balatro/CloverPit/LBAL) jest turowy, a gry real-time „na rękę” (Overcooked, CSD2) dostały Assist/Chill po premierze.
**How to apply:** przy kolejnych pytaniach o tempo nowej gry zaczynać od tej diagnozy i od tego, czy P1/P2 zostały zmierzone; nie proponować pauzy płatnej piaskiem ani autobattlera; „Tempo fali ×1,5” z fali 3 zmienia ekonomię – nie mylić z P5 (jednolite skalowanie `dt`).

Powiązane: [[project-porownanie-wersji-28-11]], [[project-badanie-nowa-gra-tresci]], [[project-badanie-dynamika-27-11]], [[reference-zrodla-gier]], [[user-autor]].
