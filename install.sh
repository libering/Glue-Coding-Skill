#!/bin/bash
# install.sh - Install Glue Coding skill to AI IDE/CLI tools
# Usage: curl -sSL https://raw.githubusercontent.com/USER/REPO/main/install.sh | bash

set -e

SKILL_NAME="glue-coding"
SKILL_FILE="skill.md"
REPO_URL="https://raw.githubusercontent.com/libering/glue-coding-skill/main"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

echo -e "${GREEN}🔗 Installing Glue Coding skill...${NC}"

# Determine script directory (if running locally)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Function to get the skill content
get_skill_content() {
  if [ -f "$SCRIPT_DIR/$SKILL_FILE" ]; then
    cat "$SCRIPT_DIR/$SKILL_FILE"
  else
    curl -sSL "$REPO_URL/$SKILL_FILE"
  fi
}

# Function to write content, optionally stripping YAML frontmatter
write_skill() {
  local target_file="$1"
  local keep_yaml="$2"
  
  if [ "$keep_yaml" = true ]; then
    get_skill_content > "$target_file"
  else
    # Strip everything up to the second '---'
    get_skill_content | awk '
      BEGIN { in_yaml = 0; yaml_count = 0; blank_lines = 0 }
      /^---$/ {
        yaml_count++
        if (yaml_count <= 2) next
      }
      {
        if (yaml_count >= 2) {
          # Strip leading blank lines after YAML
          if ($0 ~ /^[[:space:]]*$/ && blank_lines == 0) {
            next
          } else {
            blank_lines = 1
            print
          }
        }
      }
    ' > "$target_file"
  fi
}

installed=0

# ============================================================================
# Project-Level Installation (Highest Priority)
# ============================================================================
echo -e "${CYAN}Checking for project-level configuration...${NC}"

# Helper to check if current dir is a project root
is_project_root() {
  [ -d ".git" ] || [ -f "package.json" ] || [ -f "requirements.txt" ] || [ -d ".cursor" ] || [ -f ".clinerules" ]
}

if is_project_root; then
  echo -e "${GREEN}Project root detected at $(pwd)${NC}"
  
  # Cursor (.mdc format with YAML)
  mkdir -p .cursor/rules
  write_skill ".cursor/rules/${SKILL_NAME}.mdc" true
  echo -e "${GREEN}✓ Installed to project: Cursor (.cursor/rules/${SKILL_NAME}.mdc)${NC}"
  ((installed++))

  # Cline / Roo Code (strip YAML)
  write_skill ".clinerules" false
  echo -e "${GREEN}✓ Installed to project: Cline/Roo Code (.clinerules)${NC}"
  ((installed++))

  # Windsurf (strip YAML)
  write_skill ".windsurfrules" false
  echo -e "${GREEN}✓ Installed to project: Windsurf (.windsurfrules)${NC}"
  ((installed++))
  
  echo -e "\n${CYAN}Project-level installation complete. Skipping global installation.${NC}"
else
  # ============================================================================
  # Global Installation (Fallback)
  # ============================================================================
  echo -e "${YELLOW}No project root detected. Falling back to global installation...${NC}"
  
  install_global() {
    local target_dir="$1"
    local tool_name="$2"
    local ext="$3"
    local keep_yaml="$4"
    
    if [ -d "$target_dir" ] || [ -d "$(dirname "$target_dir")" ]; then
      mkdir -p "$target_dir"
      write_skill "$target_dir/${SKILL_NAME}.${ext}" "$keep_yaml"
      echo -e "${GREEN}✓ Installed globally to $tool_name ($target_dir)${NC}"
      return 0
    fi
    return 1
  }

  # Cursor
  install_global "$HOME/.cursor/skills" "Cursor" "md" true && ((installed++))
  
  # Windsurf
  install_global "$HOME/.windsurf/skills" "Windsurf" "md" false && ((installed++))
  
  # Cline / Roo Code
  install_global "$HOME/.cline/skills" "Cline" "md" false && ((installed++))
  install_global "$HOME/.roo-code/skills" "Roo Code" "md" false && ((installed++))
  
  # Aider / Continue / Kiro
  install_global "$HOME/.aider/skills" "Aider" "md" false && ((installed++))
  install_global "$HOME/.continue/skills" "Continue" "md" false && ((installed++))
  install_global "$HOME/.kiro/skills" "Kiro" "md" true && ((installed++))

  # Windows specific paths (Git Bash / WSL)
  if [[ "$OSTYPE" == "msys" ]] || [[ "$OSTYPE" == "cygwin" ]] || [[ "$OSTYPE" == "win32" ]]; then
    APPDATA="${APPDATA:-$HOME/AppData/Roaming}"
    if command -v cygpath &> /dev/null; then
      CURSOR_WIN=$(cygpath -u "$APPDATA/Cursor/User/skills")
      WINDSURF_WIN=$(cygpath -u "$APPDATA/Windsurf/User/skills")
    else
      CURSOR_WIN="$APPDATA/Cursor/User/skills"
      WINDSURF_WIN="$APPDATA/Windsurf/User/skills"
    fi
    install_global "$CURSOR_WIN" "Cursor (Windows)" "md" true && ((installed++))
    install_global "$WINDSURF_WIN" "Windsurf (Windows)" "md" false && ((installed++))
  fi
fi

# Summary
echo ""
if [ $installed -gt 0 ]; then
  echo -e "${GREEN}✓ Glue Coding skill installed to $installed location(s)${NC}"
else
  echo -e "${RED}⚠ Installation failed. No supported environments found.${NC}"
fi
