#!/bin/bash

# =================================================================
# Description: Install lazy-stage Agent Skill via npx skills
# Target OS: Ubuntu 22.04 and later (should be compatible with other Linux/macOS)
# =================================================================

set -e

SKILL_REPO="HowardWhile/skills"
SKILL_NAME="lazy-stage"

echo "========================================================"
echo "          lazy-stage Agent Skill one-click setup        "
echo "========================================================"
echo "Skill: $SKILL_REPO ($SKILL_NAME)"
echo ""

# 1. Environment Check
if [ -f /etc/os-release ]; then
    . /etc/os-release
    if [[ "$ID" != "ubuntu" ]]; then
        echo " [!] Warning: Non-Ubuntu system detected. The script may require minor adjustments."
    fi
fi

# 2. Load nvm if npx is not yet in PATH
load_nvm_if_present() {
    export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
    if [ -s "$NVM_DIR/nvm.sh" ]; then
        # shellcheck disable=SC1091
        . "$NVM_DIR/nvm.sh"
    fi
}

# 3. Ensure Node.js and npx are available
ensure_npx() {
    if command -v npx > /dev/null 2>&1; then
        echo " [*] npx detected ($(npx --version))."
        return
    fi

    load_nvm_if_present
    if command -v npx > /dev/null 2>&1; then
        echo " [*] npx loaded from nvm ($(npx --version))."
        return
    fi

    echo " [*] npx not detected, installing nodejs and npm via apt..."
    sudo apt-get update
    sudo apt-get install -y nodejs npm
}

# 4. Install lazy-stage skill (global, non-interactive)
install_skill() {
    echo " [*] Installing '$SKILL_NAME' globally from '$SKILL_REPO'..."
    npx --yes skills add "$SKILL_REPO" --skill "$SKILL_NAME" -g -y "$@"
}

ensure_npx
install_skill "$@"

echo -e "\n\033[0;32m [✔] Success! '$SKILL_NAME' Agent Skill installation finished.\033[0m"
echo ""
echo "========================================================"
echo "                   USAGE GUIDE                          "
echo "========================================================"
echo " In your AI coding agent, invoke the skill with:"
echo -e "   \033[1;36m/$SKILL_NAME\033[0m"
echo ""
echo " Features:"
echo "   1. Auto-Stage: Stages your current Git changes."
echo "   2. Commit Message: Generates an appropriate commit"
echo "      message in your familiar language (without committing)."
echo "========================================================"
