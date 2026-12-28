#!/bin/bash
set -euo pipefail

# Only run in remote (web) environments
if [ "${CLAUDE_CODE_REMOTE:-}" != "true" ]; then
  exit 0
fi

# Install dependencies
pip install -r "$CLAUDE_PROJECT_DIR/requirements.txt" --ignore-installed PyJWT -q

# Chromium is pre-installed at /opt/pw-browsers — no need to run playwright install
export PLAYWRIGHT_BROWSERS_PATH=/opt/pw-browsers
echo "PLAYWRIGHT_BROWSERS_PATH=/opt/pw-browsers" >> "$CLAUDE_ENV_FILE"

# Taste Skill, pinned to a reviewed commit; a failed download must not block the session
install_taste_skill() {
  local sha=033b4aa63209158a6a8dd90c8a20bc2e782efbca
  local src="$HOME/.cache/taste-skill/$sha"
  if [ ! -f "$src/.complete" ]; then
    rm -rf "$src" &&
      git init -q "$src" &&
      GIT_TERMINAL_PROMPT=0 git -C "$src" fetch -q --depth 1 https://github.com/Leonxlnx/taste-skill "$sha" &&
      git -C "$src" checkout -q FETCH_HEAD &&
      touch "$src/.complete" || return 1
  fi
  mkdir -p "$HOME/.claude/skills" &&
    ln -sfn "$src/skills/taste-skill" "$HOME/.claude/skills/design-taste-frontend" &&
    ln -sfn "$src/skills/taste-copywriting" "$HOME/.claude/skills/taste-copywriting"
}
install_taste_skill || echo "Taste Skill could not be installed." >&2

echo "Session start hook completed."
