# Piwnica 1920×1080 (M1: rama z rurami i żarówkami, tablica, prawy panel HUD, dymek demona, LAST CHANCE,
# TIME PAUSED). Spec: docs/grafika/ekrany/cellar.md, makieta ScreenCellar.html (v4, system designu – D56).
# Komponenty same czytają stan (Run, Hourglass, Settings) i słuchają EventBus; nic tu nie liczy i nic nie zapisuje.
# Kotwice: PlayField rozciąga się z oknem (aspect=expand), RightPanel trzyma się prawej krawędzi.
extends Control
