#!/usr/bin/env bash
# install.sh - Install the Glue Coding canonical package and project adapters.
# Usage: curl -fsSL https://raw.githubusercontent.com/USER/REPO/main/install.sh | bash

set -euo pipefail

SKILL_NAME="glue-coding"
REPO_URL="${REPO_URL:-https://raw.githubusercontent.com/libering/glue-coding-skill/main}"
REQUIRED_ASSETS=(
  "glue-coding/SKILL.md"
  "glue-coding/references/dependency-evaluation.md"
  "glue-coding/references/integration-patterns.md"
  "glue-coding/references/security-patterns.md"
  "glue-coding/references/mcp-integration.md"
  "glue-coding/references/zh-CN.md"
)
REFERENCE_FILES=(
  "dependency-evaluation.md"
  "integration-patterns.md"
  "security-patterns.md"
  "mcp-integration.md"
  "zh-CN.md"
)
START_MARKER="# >>> glue-coding managed >>>"
END_MARKER="# <<< glue-coding managed <<<"
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RESOLVE_DIR=""
TEMP_FILES=()
COMMIT_TEMPS=()
COMMIT_TARGETS=()
PREPARED_TEMP=""
installed=0

cleanup() {
  local path
  for path in "${TEMP_FILES[@]}"; do
    [ ! -e "$path" ] || rm -f -- "$path"
  done
  if [ -n "$RESOLVE_DIR" ] && [ -d "$RESOLVE_DIR" ]; then
    rm -rf -- "$RESOLVE_DIR"
  fi
}
trap cleanup EXIT

die() {
  printf '%bError: %s%b\n' "$RED" "$1" "$NC" >&2
  exit 1
}

make_sibling_temp() {
  local target="$1"
  mkdir -p -- "$(dirname "$target")"
  PREPARED_TEMP="$(mktemp "${target}.tmp.XXXXXX")"
  TEMP_FILES+=("$PREPARED_TEMP")
}

stage_file() {
  local source="$1"
  local target="$2"
  [ -s "$source" ] || die "Required source is missing or blank: $source"
  make_sibling_temp "$target"
  if ! cp -- "$source" "$PREPARED_TEMP"; then
    die "Failed to stage destination: $target"
  fi
  [ -s "$PREPARED_TEMP" ] || die "Staged destination is blank: $target"
  COMMIT_TEMPS+=("$PREPARED_TEMP")
  COMMIT_TARGETS+=("$target")
}

commit_staged_files() {
  local index target
  for ((index = 0; index < ${#COMMIT_TEMPS[@]}; index += 1)); do
    target="${COMMIT_TARGETS[$index]}"
    if ! mv -f -- "${COMMIT_TEMPS[$index]}" "$target"; then
      die "Failed to replace destination: $target"
    fi
  done
  COMMIT_TEMPS=()
  COMMIT_TARGETS=()
}

resolve_asset() {
  local asset="$1"
  local local_source="$SCRIPT_DIR/$asset"
  local destination="$RESOLVE_DIR/$asset"
  mkdir -p -- "$(dirname "$destination")"
  if [ -s "$local_source" ]; then
    if ! cp -- "$local_source" "$destination"; then
      die "Failed to copy required asset: $asset"
    fi
  else
    if ! curl --fail --silent --show-error --location \
      "$REPO_URL/$asset" --output "$destination"; then
      rm -f -- "$destination"
      die "Failed to download required asset: $asset"
    fi
  fi
  [ -s "$destination" ] || die "Required asset is missing or blank: $asset"
}

resolve_assets() {
  local asset
  RESOLVE_DIR="$(mktemp -d)"
  for asset in "${REQUIRED_ASSETS[@]}"; do
    resolve_asset "$asset"
  done
}

extract_skill_body() {
  local source="$1"
  local destination="$2"
  if ! awk '
    BEGIN { delimiters = 0; body_started = 0 }
    {
      normalized = $0
      sub(/\r$/, "", normalized)
      if (normalized == "---" && delimiters < 2) {
        delimiters++
        next
      }
      if (delimiters >= 2) {
        if (!body_started && normalized ~ /^[[:space:]]*$/) next
        body_started = 1
        print
      }
    }
    END { if (delimiters != 2) exit 2 }
  ' "$source" > "$destination"; then
    die "Invalid YAML frontmatter in required asset: glue-coding/SKILL.md"
  fi
  [ -s "$destination" ] || die "Generated adapter body is blank: glue-coding/SKILL.md"
}

generate_adapters() {
  local canonical="$RESOLVE_DIR/glue-coding/SKILL.md"
  local raw_body="$RESOLVE_DIR/adapter-body.raw"
  ADAPTER_BODY="$RESOLVE_DIR/adapter-body.md"
  CURSOR_ADAPTER="$RESOLVE_DIR/cursor-adapter.mdc"
  MANAGED_BLOCK="$RESOLVE_DIR/managed-block.md"
  extract_skill_body "$canonical" "$raw_body"
  sed 's#references/#.glue-coding/references/#g' "$raw_body" > "$ADAPTER_BODY"
  [ -s "$ADAPTER_BODY" ] || die "Generated adapter body is blank: glue-coding/SKILL.md"
  {
    printf '%s\n' '---' 'description: Glue Coding integration guidance' \
      'globs: "**/*"' 'alwaysApply: true' '---' ''
    cat "$ADAPTER_BODY"
  } > "$CURSOR_ADAPTER"
  {
    printf '%s\n' "$START_MARKER"
    cat "$ADAPTER_BODY"
    printf '\n%s\n' "$END_MARKER"
  } > "$MANAGED_BLOCK"
}

marker_occurrences() {
  local marker="$1"
  local target="$2"
  awk -v marker="$marker" '
    {
      remaining = $0
      while ((position = index(remaining, marker)) > 0) {
        count++
        remaining = substr(remaining, position + length(marker))
      }
    }
    END { print count + 0 }
  ' "$target"
}

marker_line() {
  local marker="$1"
  local target="$2"
  awk -v marker="$marker" '
    {
      normalized = $0
      sub(/\r$/, "", normalized)
      if (normalized == marker) print NR
    }
  ' "$target"
}

stage_managed_block() {
  local target="$1"
  local start_count=0 end_count=0 start_line="" end_line=""
  if [ -f "$target" ]; then
    start_count="$(marker_occurrences "$START_MARKER" "$target")"
    end_count="$(marker_occurrences "$END_MARKER" "$target")"
  fi
  if [ "$start_count" -ne 0 ] || [ "$end_count" -ne 0 ]; then
    if [ "$start_count" -ne 1 ] || [ "$end_count" -ne 1 ]; then
      die "Malformed managed block in target file: $target"
    fi
    start_line="$(marker_line "$START_MARKER" "$target")"
    end_line="$(marker_line "$END_MARKER" "$target")"
    if [ -z "$start_line" ] || [ -z "$end_line" ] || [ "$start_line" -ge "$end_line" ]; then
      die "Malformed managed block in target file: $target"
    fi
  fi
  make_sibling_temp "$target"
  if [ "$start_count" -eq 0 ]; then
    if [ -s "$target" ]; then
      cat "$target" > "$PREPARED_TEMP"
      printf '\n' >> "$PREPARED_TEMP"
    fi
    cat "$MANAGED_BLOCK" >> "$PREPARED_TEMP"
  else
    head -n "$((start_line - 1))" "$target" > "$PREPARED_TEMP"
    cat "$MANAGED_BLOCK" >> "$PREPARED_TEMP"
    tail -n "+$((end_line + 1))" "$target" >> "$PREPARED_TEMP"
  fi
  [ -s "$PREPARED_TEMP" ] || die "Generated managed block is blank: $target"
  COMMIT_TEMPS+=("$PREPARED_TEMP")
  COMMIT_TARGETS+=("$target")
}

stage_project_references() {
  local reference
  for reference in "${REFERENCE_FILES[@]}"; do
    stage_file "$RESOLVE_DIR/glue-coding/references/$reference" \
      ".glue-coding/references/$reference"
  done
}

is_project_root() {
  [ -d ".git" ] || [ -f "package.json" ] || [ -f "requirements.txt" ] || \
    [ -d ".cursor" ] || [ -f ".clinerules" ]
}

install_project() {
  printf '%bProject root detected at %s%b\n' "$GREEN" "$(pwd)" "$NC"
  stage_managed_block ".clinerules"
  stage_managed_block ".windsurfrules"
  stage_file "$CURSOR_ADAPTER" ".cursor/rules/${SKILL_NAME}.mdc"
  stage_project_references
  commit_staged_files
  installed=$((installed + 3))
  printf '%b✓ Installed project Cursor adapter: .cursor/rules/%s.mdc%b\n' "$GREEN" "$SKILL_NAME" "$NC"
  printf '%b✓ Updated project Cline/Roo managed block: .clinerules%b\n' "$GREEN" "$NC"
  printf '%b✓ Updated project Windsurf managed block: .windsurfrules%b\n' "$GREEN" "$NC"
  printf '%bProject-level installation complete. Skipping global installation.%b\n' "$CYAN" "$NC"
}

remove_legacy_global_layout() {
  local skills_dir="$1"
  local reference
  if ! rm -f -- "$skills_dir/${SKILL_NAME}.md"; then
    die "Failed to remove deprecated global destination: $skills_dir/${SKILL_NAME}.md"
  fi
  for reference in "${REFERENCE_FILES[@]}"; do
    if ! rm -f -- "$skills_dir/references/$reference"; then
      die "Failed to remove deprecated shared reference: $skills_dir/references/$reference"
    fi
  done
}

install_global_package() {
  local skills_dir="$1"
  local tool_name="$2"
  local package_dir="$skills_dir/$SKILL_NAME"
  local reference
  stage_file "$RESOLVE_DIR/glue-coding/SKILL.md" "$package_dir/SKILL.md"
  for reference in "${REFERENCE_FILES[@]}"; do
    stage_file "$RESOLVE_DIR/glue-coding/references/$reference" \
      "$package_dir/references/$reference"
  done
  commit_staged_files
  remove_legacy_global_layout "$skills_dir"
  installed=$((installed + 1))
  printf '%b✓ Installed global package for %s: %s%b\n' \
    "$GREEN" "$tool_name" "$package_dir" "$NC"
}

skills_directory_supported() {
  local target="$1"
  [ -d "$target" ] || [ -d "$(dirname "$target")" ]
}

try_global_install() {
  local target="$1"
  local tool_name="$2"
  if skills_directory_supported "$target"; then
    install_global_package "$target" "$tool_name"
  fi
}

install_globals() {
  local app_data="${APPDATA:-$HOME/AppData/Roaming}"
  printf '%bNo project root detected. Falling back to global installation...%b\n' "$YELLOW" "$NC"
  try_global_install "$HOME/.cursor/skills" "Cursor"
  try_global_install "$HOME/.windsurf/skills" "Windsurf"
  try_global_install "$HOME/.cline/skills" "Cline"
  try_global_install "$HOME/.roo-code/skills" "Roo Code"
  try_global_install "$HOME/.aider/skills" "Aider"
  try_global_install "$HOME/.continue/skills" "Continue"
  try_global_install "$HOME/.kiro/skills" "Kiro"
  if [[ "${OSTYPE:-}" == msys* || "${OSTYPE:-}" == cygwin* || "${OSTYPE:-}" == win32* ]]; then
    local cursor_windows="$app_data/Cursor/User/skills"
    local windsurf_windows="$app_data/Windsurf/User/skills"
    if command -v cygpath >/dev/null 2>&1; then
      cursor_windows="$(cygpath -u "$cursor_windows")"
      windsurf_windows="$(cygpath -u "$windsurf_windows")"
    fi
    try_global_install "$cursor_windows" "Cursor (Windows)"
    try_global_install "$windsurf_windows" "Windsurf (Windows)"
  fi
}

printf '%b🔗 Installing Glue Coding skill...%b\n' "$GREEN" "$NC"
printf '%bChecking for project-level configuration...%b\n' "$CYAN" "$NC"
resolve_assets
generate_adapters

if is_project_root; then
  install_project
else
  install_globals
fi

printf '\n'
if [ "$installed" -gt 0 ]; then
  printf '%b✓ Glue Coding skill installed to %s location(s)%b\n' "$GREEN" "$installed" "$NC"
else
  die "Installation failed. No supported environments found."
fi
