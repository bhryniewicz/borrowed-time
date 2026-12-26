# bonus_volt_b – automat w bonusie jako rozdzielnia (26.12.2026)

`THREE_DIR=<…>/node_modules/three sh run.sh <katalog roboczy>` (w katalogu nadrzędnym: `stan_zwykly.png`, `stan_bonus.png`).
`base.py` składa pustą zwykłą obudowę z plików v6 i mur dołu → `scene.js` (skrzydła z licem = prawdziwa płyta v6,
bezpieczniki, żarówki, wskaźniki, izolatory, bańka) → `pack.py` (ziarno i tony v6, obrys, prąd na kratce ×2, taśmy,
`fragment.json`) → `preview.py`. Pliki wynikowe: `assets/sprites/v3/roj/bonus_volt_b_*.png`, Nearest, skala 1.

Przemiana: 16 klatek 519×1080, 14 kl./s (1,14 s – mieści się w 1,20 s wejścia po stemplu). 1–3 łuk z iglic do zwornika
i w dół szwu, 3 uderzenie, 4–9 skrzydła na boki (dół 1 klatkę później) i bańka w górę, 8 trzask skrzydeł, 10–13 zapalanie,
13 błysk, 15 = rama bonusu. Powrót: ta sama taśma wstecz, 18 kl./s.
Taśma leży nad ZWYKŁĄ ramą i jest przezroczysta tam, gdzie nic się nie zmienia; w szczelinie między skrzydłami
(`drum_gap`) też – tam widać prawdziwy bęben. Cyfry zegara nigdy nie są zasłaniane.
