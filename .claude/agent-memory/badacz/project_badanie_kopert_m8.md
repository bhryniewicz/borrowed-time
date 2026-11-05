---
name: project-badanie-kopert-m8
description: Badanie Kopert i Kart Losu przed M8 (2026-11-04) – co zbadane, kluczowy wynik (głębokość kubełków, nie suma 48), 8 propozycji, otwarte pytania
metadata:
  type: project
---

Raport: `docs/research/tematy/koperty-i-karty.md` (2026-11-04) + karta `docs/research/gry/balatro.md`. Gry: Balatro, Slay the Spire, Luck be a Landlord, CloverPit, Peglin, Inscryption, Hearthstone (tylko pack opening / pity).

**Kluczowy wynik (Q-008):** problemem nie jest 48 kart, tylko głębokość kubełków Koperta × rzadkość – Szara r1 (60% wagi) ma 2 dobre karty, Czerwona r1 (20%) ma 0, Popielata r5 ma 1. Reguła zaproponowana: ≥ 4 karty przy wadze ≥ 25%, ≥ 3 przy 5–25%, ≥ 1 przy < 5% → ok. 70 kart przez warianty rodzina × efekt (bez nowych typów efektów).

**Why:** autor po teście starej wersji: „same karty nie działają za dobrze, bo trzeba ich więcej”; Projektant dostał Q-008 w M8.
**How to apply:** przy kolejnych pytaniach o karty/pule liczyć kubełki z `mechaniki/10` §2.9–2.10, nie sumę; porównywać z Balatro (61 commonów na 70%) i StS (~75 na pulę).

Propozycje (status po raporcie – czekają na decyzję autora/Kustosza, nie wpisane do KOLEJKA/DECYZJE, bo inny agent je edytował): 1 manifest słowami na Kopercie (E2 ok), 2 dopełnić kubełki + wykluczenie powtórki (zmienia E3), 3 odblokowania kart Kręgami + naklejka NEW (nowa decyzja), 4 choreografia odsłaniania (M8 §9), 5 karta „Lak” – jawna tarcza na pecha (nowy efekt `shield_bad_card`), 6 `PLAY NOW` przy pełnej Ręce (rozszerza E4), 7 rodzaj klątwy słowem w Drobnym Druku (dotyka E2 – tylko autor), 8 Analityk: zmierzyć Free Reroll po odsłonięciu (mocniejszy niż cokolwiek w gatunku).

Otwarte: CloverPit – czy oferta charmów w automacie jest jawna przed zakupem i jak działa reroll (brak źródła); Inscryption wybór „po koszcie” tylko z fragmentu speedrun.com; dokładna liczba kart StS; wypowiedź LocalThunka o projektowaniu paczek nie znaleziona (Game Maker's Notebook podcast – do odsłuchu, gdy będzie potrzeba).

Powiązane: [[reference-zrodla-gier]], [[user-autor]].
