# panel_mat_proba – PRÓBA prawego panelu w farbie mat_b2 (nie w grze)
`buduj.sh <kat>/r` (three.js → bufory → farba) → `zestaw.py <kat>` (podmiany po `id`, te same rozmiary) → zrzuty gry z podmienionymi teksturami → `plansze.py <kat>`.
`scene.js`: `lvl` 1 = minimalna, 2 = mocniejsza; sceny `walka`, `przygotowania`, `tabliczka`, `zakladki`. Potrzebne `THREE_DIR`.
Części ruchome (zębatki, korba, wajcha, skrzynia) są tu wrysowane w ramę w pozie spoczynku – do wdrożenia trzeba je wyrenderować osobno.
