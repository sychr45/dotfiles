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
    installedbrowser="flatpak run org.ladybird.Ladybird"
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
        f)  pkg=firefox;       break ;;
        l)  pkg=librewolf;     break ;;
        t)  pkg=tor;           break ;;
        ch) pkg=chromium;      break ;;
        la) install_ladybird; exit $? ;;
        o)  printf 'No installation selected. Exiting.\n'; exit 0 ;;
        *)  printf "Unknown choice: '%s'. Try again, or [o] to quit.\n" "$choice" ;;
    esac
done

if $pkg=firefox then
    installedbrowser="firefox"
fi

if $pkg=librewolf then
    installedbrowser="librewolf"
fi

if $pkg=tor then
    installedbrowser="tor"
fi

if $pkg=chromium then
    installedbrowser="chromium"
fi

printf 'browser = "%s"\n' "$installedbrowser" > "$HOME/.config/hypr/browser.lua"

install_pkg "$pkg"
