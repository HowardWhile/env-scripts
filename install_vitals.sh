#!/bin/bash

# =================================================================
# Description: Install or uninstall GNOME Shell Extension "Vitals" on Ubuntu
# Usage:
#   ./install_vitals.sh                    Install Vitals (immediate via GNOME dialog if desktop session available)
#   ./install_vitals.sh -y                 Install Vitals headless via zip (no GUI dialog)
#   ./install_vitals.sh --uninstall        Uninstall Vitals (interactive)
#   ./install_vitals.sh --uninstall -y     Uninstall Vitals (non-interactive)
# Target OS: Ubuntu Desktop (GNOME Shell)
# =================================================================

set -euo pipefail

EXTENSION_UUID="Vitals@CoreCoding.com"
EXTENSION_DIR="$HOME/.local/share/gnome-shell/extensions/$EXTENSION_UUID"
DCONF_PATH="/org/gnome/shell/extensions/vitals/"
EXTENSIONS_API="https://extensions.gnome.org"
REQUIRED_PKGS=(gir1.2-gtop-2.0 lm-sensors gnome-shell-extension-manager)

ACTION="install"
ASSUME_YES="false"
TMP_DIR=""

cleanup() {
    if [ -n "$TMP_DIR" ] && [ -d "$TMP_DIR" ]; then
        rm -rf "$TMP_DIR"
    fi
}
trap cleanup EXIT

usage() {
    cat <<EOF
Usage: $(basename "$0") [OPTIONS]

Options:
  --uninstall    Uninstall Vitals extension (with optional settings/packages cleanup)
  -y, --yes      Non-interactive mode (zip install without GUI dialog; skip prompts on --uninstall)
  -h, --help     Show this help message
EOF
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --uninstall)
            ACTION="uninstall"
            ;;
        -y|--yes)
            ASSUME_YES="true"
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo " [x] Unknown option: $1" >&2
            usage >&2
            exit 1
            ;;
    esac
    shift
done

confirm() {
    local message="$1"

    if [[ "$ASSUME_YES" == "true" ]]; then
        return 0
    fi

    read -r -p "$message (y/N): " answer < /dev/tty || answer="n"
    [[ "$answer" == [yY] ]]
}

# HTTP helpers (prefer curl, fall back to wget)
fetch_stdout() {
    local url="$1"
    if command -v curl > /dev/null 2>&1; then
        curl -fsSL "$url"
    elif command -v wget > /dev/null 2>&1; then
        wget -qO- "$url"
    else
        echo " [x] Error: Neither curl nor wget is installed." >&2
        exit 1
    fi
}

download_file() {
    local url="$1"
    local dest="$2"
    if command -v curl > /dev/null 2>&1; then
        curl -fsSL "$url" -o "$dest"
    elif command -v wget > /dev/null 2>&1; then
        wget -qO "$dest" "$url"
    else
        echo " [x] Error: Neither curl nor wget is installed." >&2
        exit 1
    fi
}

install_dependencies() {
    local missing=()
    local pkg
    for pkg in "${REQUIRED_PKGS[@]}"; do
        if ! dpkg -s "$pkg" > /dev/null 2>&1; then
            missing+=("$pkg")
        fi
    done

    if [ "${#missing[@]}" -gt 0 ]; then
        echo " [*] Installing dependencies: ${missing[*]}..."
        sudo apt-get update
        sudo apt-get install -y "${missing[@]}"
    else
        echo " [*] Dependencies already installed (${REQUIRED_PKGS[*]})."
    fi
}

resolve_download_info() {
    local shell_ver="$1"
    local major_ver="${shell_ver%%.*}"
    local candidate info parsed

    for candidate in "$shell_ver" "$major_ver"; do
        info="$(fetch_stdout "${EXTENSIONS_API}/extension-info/?uuid=${EXTENSION_UUID}&shell_version=${candidate}" 2>/dev/null || true)"
        if [ -z "$info" ]; then
            continue
        fi

        parsed="$(python3 -c '
import json, sys
try:
    data = json.load(sys.stdin)
except Exception:
    sys.exit(0)
url = data.get("download_url") or ""
ver = data.get("version") or ""
if url:
    print(f"{url}\t{ver}")
' <<< "$info")"

        if [ -n "$parsed" ]; then
            echo "$parsed"
            return 0
        fi
    done

    return 1
}

try_dbus_install() {
    if [[ "$ASSUME_YES" == "true" ]]; then
        return 1
    fi

    if ! command -v gdbus > /dev/null 2>&1; then
        return 1
    fi

    if [ -z "${DISPLAY:-}" ] && [ -z "${WAYLAND_DISPLAY:-}" ]; then
        return 1
    fi

    if ! gdbus introspect --session \
        --dest org.gnome.Shell.Extensions \
        --object-path /org/gnome/Shell/Extensions > /dev/null 2>&1; then
        return 1
    fi

    echo " [*] Requesting GNOME Shell to install $EXTENSION_UUID..."
    echo " [*] Please click 'Install' in the GNOME confirmation dialog."

    local result
    result="$(gdbus call --session \
        --dest org.gnome.Shell.Extensions \
        --object-path /org/gnome/Shell/Extensions \
        --method org.gnome.Shell.Extensions.InstallRemoteExtension \
        "$EXTENSION_UUID" 2>/dev/null || true)"

    if [[ "$result" == *"'successful'"* ]]; then
        gnome-extensions enable "$EXTENSION_UUID" > /dev/null 2>&1 || true
        return 0
    elif [[ "$result" == *"'cancelled'"* ]]; then
        echo " [!] Installation cancelled in GNOME dialog."
        exit 1
    fi

    echo " [!] GNOME Shell D-Bus install unavailable ($result). Falling back to CLI zip install..."
    return 1
}

install_from_zip() {
    if ! command -v python3 > /dev/null 2>&1; then
        echo " [x] Error: python3 not found." >&2
        exit 1
    fi

    local shell_version download_info download_path ext_version download_url zip_file
    shell_version="$(gnome-shell --version | awk '{print $3}')"
    echo " [*] Detected GNOME Shell version: $shell_version"

    download_info="$(resolve_download_info "$shell_version" || true)"
    if [ -z "$download_info" ]; then
        echo " [x] Error: Could not find a compatible Vitals build for GNOME Shell $shell_version." >&2
        exit 1
    fi

    download_path="$(printf '%s' "$download_info" | cut -f1)"
    ext_version="$(printf '%s' "$download_info" | cut -f2)"
    download_url="${EXTENSIONS_API}${download_path}"

    TMP_DIR="$(mktemp -d)"
    zip_file="${TMP_DIR}/${EXTENSION_UUID}.zip"

    echo " [*] Downloading Vitals (version ${ext_version:-latest})..."
    download_file "$download_url" "$zip_file"

    echo " [*] Installing extension via gnome-extensions..."
    gnome-extensions install --force "$zip_file"
}

do_install() {
    echo "========================================================"
    echo "          GNOME Vitals Extension one-click setup        "
    echo "========================================================"
    echo "Extension: $EXTENSION_UUID"
    echo ""

    if [ -f /etc/os-release ]; then
        # shellcheck disable=SC1091
        . /etc/os-release
        if [[ "${ID:-}" != "ubuntu" ]]; then
            echo " [!] Warning: Non-Ubuntu system detected. The script may require minor adjustments."
        fi
    fi

    if ! command -v gnome-shell > /dev/null 2>&1; then
        echo " [x] Error: gnome-shell not found. This script requires a GNOME Desktop environment." >&2
        exit 1
    fi

    if ! command -v gnome-extensions > /dev/null 2>&1; then
        echo " [x] Error: gnome-extensions CLI not found. Please ensure gnome-shell is properly installed." >&2
        exit 1
    fi

    install_dependencies

    local enabled=false
    if try_dbus_install; then
        enabled=true
        echo " [*] Installed and enabled $EXTENSION_UUID via GNOME Shell (active immediately)."
    else
        install_from_zip
        if gnome-extensions enable "$EXTENSION_UUID" > /dev/null 2>&1; then
            enabled=true
            echo " [*] Enabled $EXTENSION_UUID."
        else
            echo " [!] Extension installed, but could not be enabled immediately (a GNOME Shell reload is required)."
        fi
    fi

    echo -e "\n\033[0;32m [✔] Success! Vitals installation finished.\033[0m"
    echo ""
    echo "========================================================"
    echo "                   NEXT STEPS                           "
    echo "========================================================"
    if [ "$enabled" = false ]; then
        if [[ "${XDG_SESSION_TYPE:-}" == "x11" ]]; then
            echo " 1. Reload GNOME Shell: press Alt+F2, type 'r', press Enter."
        else
            echo " 1. Log out and log back in (Wayland requires a new session"
            echo "    to load newly installed extensions)."
        fi
        echo " 2. Enable Vitals:"
        echo -e "    \033[1;36mgnome-extensions enable $EXTENSION_UUID\033[0m"
    else
        echo " Vitals is enabled and active in your top bar."
    fi
    echo ""
    echo " Optional: If temperature/fan sensors are missing, run:"
    echo -e "   \033[1;36msudo sensors-detect --auto\033[0m"
    echo " You can also customize Vitals via 'Extension Manager'."
    echo "========================================================"
}

remove_extension() {
    local found=false

    if command -v gnome-extensions > /dev/null 2>&1; then
        if gnome-extensions info "$EXTENSION_UUID" > /dev/null 2>&1; then
            found=true
            echo " [*] Disabling $EXTENSION_UUID..."
            gnome-extensions disable "$EXTENSION_UUID" > /dev/null 2>&1 || true
            echo " [*] Uninstalling $EXTENSION_UUID via gnome-extensions..."
            gnome-extensions uninstall "$EXTENSION_UUID" > /dev/null 2>&1 || true
        fi
    fi

    if [ -d "$EXTENSION_DIR" ]; then
        found=true
        echo " [*] Removing extension directory $EXTENSION_DIR..."
        rm -rf "$EXTENSION_DIR"
    fi

    if [ "$found" = true ]; then
        echo " [*] Removed $EXTENSION_UUID."
    else
        echo " [*] $EXTENSION_UUID is not installed. Skipping."
    fi
}

reset_dconf_settings() {
    if ! command -v dconf > /dev/null 2>&1; then
        echo " [*] dconf not found. Skipping settings reset."
        return
    fi

    if [ -z "$(dconf dump "$DCONF_PATH" 2>/dev/null || true)" ]; then
        echo " [*] No saved Vitals settings found in dconf. Skipping."
        return
    fi

    if confirm "Reset Vitals dconf settings ($DCONF_PATH)"; then
        dconf reset -f "$DCONF_PATH"
        echo " [*] Reset $DCONF_PATH."
    else
        echo " [*] Kept Vitals dconf settings."
    fi
}

remove_apt_packages() {
    local installed=()
    local pkg

    for pkg in "${REQUIRED_PKGS[@]}"; do
        if dpkg -s "$pkg" > /dev/null 2>&1; then
            installed+=("$pkg")
        fi
    done

    if [ "${#installed[@]}" -eq 0 ]; then
        echo " [*] None of the optional apt packages are installed. Skipping."
        return
    fi

    if confirm "Remove apt packages (${installed[*]})? Other apps or extensions may still use them"; then
        sudo apt-get remove -y "${installed[@]}"
        echo " [*] Removed: ${installed[*]}."
    else
        echo " [*] Kept apt packages (${installed[*]})."
    fi
}

do_uninstall() {
    echo "========================================================"
    echo "           GNOME Vitals Extension uninstall             "
    echo "========================================================"
    echo "Extension: $EXTENSION_UUID"
    echo ""

    remove_extension
    reset_dconf_settings
    remove_apt_packages

    echo ""
    echo -e "\033[0;32m [✔] Vitals uninstall steps completed.\033[0m"
    echo ""
    echo "Next step:"
    if [[ "${XDG_SESSION_TYPE:-}" == "x11" ]]; then
        echo "  If the top bar still shows Vitals, press Alt+F2, type 'r', and press Enter."
    else
        echo "  If the top bar still shows Vitals, log out and log back in."
    fi
    echo "========================================================"
}

if [[ "$ACTION" == "uninstall" ]]; then
    do_uninstall
else
    do_install
fi
