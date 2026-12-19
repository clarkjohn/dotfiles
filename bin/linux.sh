#!/usr/bin/env bash
set -uo pipefail

if [[ "$(uname -s)" == "Darwin" ]]; then
    echo "linux.sh: not applicable on Darwin"
    exit 0
fi

echo "Installing Linux dependencies for the dotfiles aliases/functions..."

if command -v apt-get &>/dev/null; then
    pkg_manager=apt
    packages=(eza bat fd-find fzf ripgrep jq git-delta neovim tmux gh atuin dnsutils tree xclip wl-clipboard)
elif command -v dnf &>/dev/null; then
    pkg_manager=dnf
    packages=(eza bat fd-find fzf ripgrep jq git-delta neovim tmux gh atuin bind-utils tree xclip wl-clipboard)
elif command -v pacman &>/dev/null; then
    pkg_manager=pacman
    packages=(eza bat fd fzf ripgrep jq git-delta neovim tmux github-cli atuin bind tree xclip wl-clipboard)
else
    echo "linux.sh: no supported package manager found (looked for apt-get, dnf, pacman)" >&2
    exit 1
fi

echo "Detected package manager: ${pkg_manager}"

failed=()

case "${pkg_manager}" in
    apt)
        sudo apt-get update
        for pkg in "${packages[@]}"; do
            sudo apt-get install -y "${pkg}" || failed+=("${pkg}")
        done
        ;;
    dnf)
        for pkg in "${packages[@]}"; do
            sudo dnf install -y "${pkg}" || failed+=("${pkg}")
        done
        ;;
    pacman)
        for pkg in "${packages[@]}"; do
            sudo pacman -S --noconfirm --needed "${pkg}" || failed+=("${pkg}")
        done
        ;;
esac

# Debian/Ubuntu ship bat/fd under renamed binaries (batcat/fdfind); symlink
# them to the names the dotfiles aliases expect. Fedora/Arch already use the
# upstream names, so this is an apt-only step.
if [[ "${pkg_manager}" == "apt" ]]; then
    mkdir -p "${HOME}/.local/bin"

    if command -v batcat &>/dev/null && [[ ! -e "${HOME}/.local/bin/bat" ]]; then
        ln -s "$(command -v batcat)" "${HOME}/.local/bin/bat"
        echo "Symlinked batcat -> ~/.local/bin/bat"
    fi

    if command -v fdfind &>/dev/null && [[ ! -e "${HOME}/.local/bin/fd" ]]; then
        ln -s "$(command -v fdfind)" "${HOME}/.local/bin/fd"
        echo "Symlinked fdfind -> ~/.local/bin/fd"
    fi

    case ":${PATH}:" in
        *":${HOME}/.local/bin:"*) ;;
        *) echo "Note: ~/.local/bin isn't on \$PATH yet in this shell -- add it ahead of /usr/bin." ;;
    esac
fi

if [[ "${#failed[@]}" -gt 0 ]]; then
    echo "Could not install: ${failed[*]} (check the package name for your distro/release)" >&2
fi

echo "Done. Open a new shell for \$PATH changes to take effect."
