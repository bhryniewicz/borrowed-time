# Instalacja zespołu agentów (`.claude/`)

> **Uwaga (pivot 31.10.2026):** poniższy opis dotyczy pierwotnej instalacji pod **stary koncept** (paleta 11 kolorów, dane `.tres`). Pliki w `.claude/` (agenci i skille) zostały **przepisane pod nowy kanon 31.10.2026**; do M0 zostają hook `on_edit.py` i `settings.json` (`docs/KOLEJKA.md` Q-001). Katalog `_claude_do_instalacji/` już nie istnieje; nie powtarzać polecenia `cp`.

Pliki agentów, skilli i hooka są przygotowane w `_claude_do_instalacji/` (przepisane pod ten projekt: paleta 11 kolorów, dane `.tres`, nasze autoloady i ścieżki). Claude Code nie może sam zapisać własnej konfiguracji, więc kopiuje je autor:

```
mkdir -p .claude && cp -R _claude_do_instalacji/agents _claude_do_instalacji/skills .claude/ && cp _claude_do_instalacji/settings.json .claude/settings.json && rm -rf _claude_do_instalacji
```

W Claude Code wpisz to z prefiksem `!`, potem uruchom nową sesję (albo `/agents`, żeby sprawdzić listę).

Co robi `settings.json`:
- hook `PostToolUse` → `python3 tools/harness/on_edit.py` po każdej edycji (sprawdza `.tres`/`strings.csv`, PNG, siatki, `.gd`);
- uprawnienia bez pytania dla poleceń harnessu, generatora sprite'ów, `godot --headless` i `git status/diff/log`.

Wymagania: `python3` z Pillow, `godot` w PATH (Homebrew) albo zmienna `GODOT_BIN`.
