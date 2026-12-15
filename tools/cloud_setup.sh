#!/usr/bin/env bash
# Hook SessionStart: w Claude Code w chmurze (claude.ai/code, telefon) instaluje Godota headless
# i gdtoolkit, żeby harness, testy GUT i symulacje działały. Lokalnie (Mac) nic nie robi.
set -u

[ "${CLAUDE_CODE_REMOTE:-}" = "true" ] || exit 0

GODOT_VER="4.7.2"
GODOT_DIR="$HOME/.local/godot-$GODOT_VER"
GODOT_BIN="$GODOT_DIR/godot"

if [ ! -x "$GODOT_BIN" ]; then
  mkdir -p "$GODOT_DIR"
  url="https://github.com/godotengine/godot/releases/download/${GODOT_VER}-stable/Godot_v${GODOT_VER}-stable_linux.x86_64.zip"
  if curl -fsSL "$url" -o "$GODOT_DIR/godot.zip"; then
    unzip -qo "$GODOT_DIR/godot.zip" -d "$GODOT_DIR"
    mv "$GODOT_DIR"/Godot_v*_linux.x86_64 "$GODOT_BIN"
    chmod +x "$GODOT_BIN"
    rm -f "$GODOT_DIR/godot.zip"
  else
    echo "cloud_setup: nie udało się pobrać Godota ($url)" >&2
  fi
fi

if [ -x "$GODOT_BIN" ]; then
  mkdir -p "$HOME/.local/bin"
  ln -sf "$GODOT_BIN" "$HOME/.local/bin/godot"
  [ -n "${CLAUDE_ENV_FILE:-}" ] && echo "export PATH=\"$HOME/.local/bin:\$PATH\"" >> "$CLAUDE_ENV_FILE"
  # .godot/ jest w .gitignore – pierwszy import zasobów, bez niego headless nie załaduje tekstur
  if [ ! -d "$CLAUDE_PROJECT_DIR/.godot/imported" ]; then
    (cd "$CLAUDE_PROJECT_DIR" && timeout 600 "$GODOT_BIN" --headless --import >/dev/null 2>&1) || true
  fi
fi

python3 -m gdtoolkit.linter --help >/dev/null 2>&1 || pip install -q "gdtoolkit==4.*" >/dev/null 2>&1 || true

exit 0
