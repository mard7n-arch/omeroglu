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

# Design tools, pinned to reviewed versions; a failed download must not block the session
fetch_pinned() {
  local repo=$1 sha=$2 dest=$3
  [ -f "$dest/.complete" ] && return 0
  rm -rf "$dest" &&
    git init -q "$dest" &&
    GIT_TERMINAL_PROMPT=0 git -C "$dest" fetch -q --depth 1 "https://github.com/$repo" "$sha" &&
    git -C "$dest" checkout -q FETCH_HEAD &&
    touch "$dest/.complete"
}

install_taste_skill() {
  local sha=033b4aa63209158a6a8dd90c8a20bc2e782efbca
  local src="$HOME/.cache/taste-skill/$sha"
  fetch_pinned Leonxlnx/taste-skill "$sha" "$src" &&
    ln -sfn "$src/skills/taste-skill" "$HOME/.claude/skills/design-taste-frontend" &&
    ln -sfn "$src/skills/taste-copywriting" "$HOME/.claude/skills/taste-copywriting"
}

install_hairline() {
  local sha=034f4bf9902c6adcf3cf39d82f85e6010cb4e094
  local src="$HOME/.cache/hairline/$sha"
  fetch_pinned lucasmarkes/hairline "$sha" "$src" &&
    ln -sfn "$src/skills/hairline-create" "$HOME/.claude/skills/hairline-create" &&
    ln -sfn "$src/skills/hairline-adopt" "$HOME/.claude/skills/hairline-adopt"
}

install_astryx() {
  local version=0.7.36
  if ! npm ls -g "@astryxdesign/cli@$version" >/dev/null 2>&1; then
    npm install -g "@astryxdesign/cli@$version" --no-audit --no-fund --loglevel=error >/dev/null || return 1
  fi
  astryx init --user >/dev/null
}

mkdir -p "$HOME/.claude/skills"
install_taste_skill || echo "Taste Skill could not be installed." >&2 &
install_hairline || echo "Hairline could not be installed." >&2 &
install_astryx || echo "Astryx could not be installed." >&2 &
wait

echo "Session start hook completed."
