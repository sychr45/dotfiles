#!/bin/sh
set -eu

err() { printf 'error: %s\n' "$*" >&2; }

in_repos() { pacman -Si "$1" >/dev/null 2>&1; }

install_pkg() {
    pkg=$1
    if in_repos "$pkg"; then
        printf "Installing '%s' from official repos via pacman...\n" "$pkg"
        sudo pacman -S --noconfirm --needed "$pkg"
    else
        printf "'%s' is not in official repos; trying AUR helper...\n" "$pkg"
        if command -v yay >/dev/null 2>&1; then
            yay -S --noconfirm --needed "$pkg"
        elif command -v paru >/dev/null 2>&1; then
            paru -S --noconfirm --needed "$pkg"
        else
            err "'$pkg' is AUR-only but neither yay nor paru is installed."
            err "Bootstrap one first: sudo pacman -S --needed base-devel git"
            return 1
        fi
    fi
}

install_ladybird() {
    if ! command -v flatpak >/dev/null 2>&1; then
        err "flatpak is required to install Ladybird. Install it with:"
        err "  sudo pacman -S flatpak"
        return 1
    fi
    printf "Installing Ladybird from the official Flatpak repository...\n"
    flatpak install --user -y https://flatpak.ladybird.org/ladybird.flatpakref
}

# Write/update the browser env declaration in hyprland.lua.
set_browser_env() {
    value=$1
    lua="$HOME/.config/hypr/hyprland.lua"
    [ -d "$(dirname "$lua")" ] || { err "missing $HOME/.config/hypr"; return 1; }

    esc=$(printf '%s' "$value" | sed 's/[\\&|]/\\&/g')

    if [ -f "$lua" ] && grep -qE 'hl\.env[[:space:]]*\([[:space:]]*["'"'"']browser["'"'"']' "$lua"; then
        # Update existing hl.env("browser", "...")
        sed -i -E "s|(hl\\.env[[:space:]]*\\([[:space:]]*[\"']browser[\"'][[:space:]]*,[[:space:]]*[\"'])[^\"']*([\"'])|\1${esc}\2|" "$lua"
    elif [ -f "$lua" ] && grep -qE '^[[:space:]]*(local[[:space:]]+)?browser[[:space:]]*=' "$lua"; then
        sed -i -E "s|^([[:space:]]*(local[[:space:]]+)?browser[[:space:]]*=[[:space:]]*[\"'])[^\"']*([\"']).*|\1${esc}\3|" "$lua"
    else
        printf '\nhl.env("browser", "%s")\n' "$value" >> "$lua"
    fi
    printf "Wrote browser=\"%s\" to %s\n" "$value" "$lua"
}

show_menu() {
    printf '\n================================================================\n'
    printf '\n'
    printf 'Browser options: ...\n\n'
    printf ' - [F]irefox\n\n'
    printf ' - [L]ibrewolf\n\n'
    printf ' - [T]or\n\n'
    printf ' - [Ch]romium\n\n'
    printf ' - [La]dybird (Flatpak alpha)\n\n'
    printf " - [O]ther (don't install above pkgs)\n"
    printf '\n'
    printf '================================================================\n'
}

installedbrowser=""
pkg=""

while :; do
    show_menu
    printf '\n'
    printf 'What browser would you like to pick? > '
    if ! read -r choice; then
        printf '\n'
        exit 1
    fi

    choice=$(printf '%s' "$choice" | tr -d '[:space:]' | tr '[:upper:]' '[:lower:]')

    case "$choice" in
        f)  pkg=firefox;       installedbrowser="firefox";       break ;;
        l)  pkg=librewolf;     installedbrowser="librewolf";     break ;;
        t)  pkg=tor;           installedbrowser="tor";           break ;;
        ch) pkg=chromium;      installedbrowser="chromium";      break ;;
        la) pkg="ladybird";    installedbrowser="flatpak run org.ladybird.Ladybird"; break ;;
        o)  printf 'No installation selected. Exiting.\n'; exit 0 ;;
        *)  printf "Unknown choice: '%s'. Try again, or [o] to quit.\n" "$choice" ;;
    esac
done

# Install the browser first — if it fails, don't write the env var.
if [ "$pkg" = "ladybird" ]; then
    install_ladybird || { err "Ladybird installation failed."; exit 1; }
else
    install_pkg "$pkg" || { err "Installation of '$pkg' failed."; exit 1; }
fi

# Then imprint the browser env var into hyprland.lua.
set_browser_env "$installedbrowser" || { err "Failed to write browser env var."; exit 1; }

# Self-destruct.
rm -f -- "$0"
