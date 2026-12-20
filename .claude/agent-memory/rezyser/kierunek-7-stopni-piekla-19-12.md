# Kierunek gry: 7 poziomów = 7 stopni piekła (zapis 19.12.2026)

**Status: tylko do pamięci. Autor wprost: „na razie nie będziemy tego realizować”. Nie wdrażać, nie planować fal bez jego polecenia.**

## Co powiedział autor (19.12.2026)
- Gra ma mieć **7 poziomów**; każdy ma „jakieś swoje” warianty trudności – łatwy / średni / trudny („ale zobaczymy”).
- **Każdy poziom to jeden stopień piekła** i „to będzie cały gameplay”. „Zobaczymy jak to wyjdzie”.
- Skutek: **zmieni się grafika głównego HUD-u, nie tylko piwnica** – ekran główny (tło, panel, HUD) ma różnić się między stopniami.

## Powiązane wypowiedzi autora z tej samej sesji
- Maszyny („pułapki”) bez statusów typu waiting – „z naszym gameplayem nie będą mieć sensu”.
- „Musimy się zastanowić jak tutaj korzystać z tego czasu, bo jednak musi być jakiś inny system” (czas pracy Maszyn, zegar fal – do przeprojektowania).
- Ofiary: „mega do rozwinięcia, będzie coś innego z nimi robione, ale na pewno nie autobattler (choć to byłby dobry pomysł)”.
- Danina (tribute): na razie zdjęta z ekranu, kod zostaje.
- „I tak całość będzie do zmiany.”
- Duże wydarzenia (Ostateczna Próba, zdobyty schemat…) dostają fancy napis + kadr komiksowy + mocne światło (wzorzec `scripts/ui/big_event_fx.gd`).

## Jak to stosować (interpretacja Reżysera, nie słowa autora)
- Przy nowych zmianach wyglądu ekranu głównego, panelu i HUD-u nie zaszywać na stałe jednego wyglądu piwnicy – tekstury po `id` z `data/assets.json`, tak by dało się podmienić zestaw na stopień piekła.
- Nie inwestować w dopieszczanie mechanik, które autor zapowiedział do wymiany (czas cyklu Maszyn, fale, obsługa ofiar, danina).
- Gdy autor wróci do tematu: najpierw pytania o strukturę (co odróżnia stopnie, jak działa łatwy/średni/trudny, co przechodzi między stopniami), potem Badacz/Mechanik.
