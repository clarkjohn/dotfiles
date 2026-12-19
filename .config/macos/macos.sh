#!/usr/bin/env bash
set -e

if [[ "$(uname -s)" != "Darwin" ]]; then
    echo "macos.sh: not applicable on $(uname -s)"
    exit 0
fi

echo "Applying macOS defaults..."

function install_homebrew_dependencies() {
    local formula
    local cask
    local formulas=(
        atuin
        bat
        coreutils
        duti
        eza
        fd
        fzf
        gh
        git-delta
        jq
        neovim
        python
        ripgrep
        tmux
        tree
    )
    local casks=(
        ghostty
        sublime-text
    )

    if ! command -v brew >/dev/null 2>&1; then
        echo "Skipping Homebrew installs: brew not found"
        return 0
    fi

    for formula in "${formulas[@]}"; do
        if ! brew list --formula "${formula}" >/dev/null 2>&1; then
            brew install "${formula}"
        fi
    done

    for cask in "${casks[@]}"; do
        if ! brew list --cask "${cask}" >/dev/null 2>&1; then
            brew install --cask "${cask}"
        fi
    done
}

function link_sublime_config() {
    local script_dir source_dir target_dir file src dst current_target backup_path
    script_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
    source_dir="${script_dir%/macos}/sublime"
    target_dir="${HOME}/Library/Application Support/Sublime Text/Packages/User"

    if [[ ! -d "${source_dir}" ]]; then
        echo "Skipping Sublime config symlinks: ${source_dir} not found"
        return 0
    fi

    if [[ ! -d "/Applications/Sublime Text.app" && ! -d "${HOME}/Applications/Sublime Text.app" ]]; then
        echo "Skipping Sublime config symlinks: Sublime Text.app not found"
        return 0
    fi

    mkdir -p "${target_dir}"

    for file in daily_rolling_autosave.py Preferences.sublime-settings; do
        src="${source_dir}/${file}"
        dst="${target_dir}/${file}"

        if [[ ! -f "${src}" ]]; then
            continue
        fi

        if [[ -L "${dst}" ]]; then
            current_target="$(readlink "${dst}")"
            if [[ "${current_target}" == "${src}" ]]; then
                continue
            fi
        elif [[ -e "${dst}" ]]; then
            backup_path="${dst}.bak.$(date '+%Y%m%d%H%M%S')"
            mv "${dst}" "${backup_path}"
            echo "Backed up existing ${file} to ${backup_path}"
        fi

        ln -sfn "${src}" "${dst}"
        echo "Linked ${file} -> ${target_dir}"
    done
}

function set_default_text_editor_to_sublime() {
    local sublime_bundle_id="com.sublimetext.4"
    local uti

    if ! command -v duti >/dev/null 2>&1; then
        echo "Skipping Sublime default-app bindings: duti not installed"
        return 0
    fi

    if [[ ! -d "/Applications/Sublime Text.app" && ! -d "${HOME}/Applications/Sublime Text.app" ]]; then
        echo "Skipping Sublime default-app bindings: Sublime Text.app not found"
        return 0
    fi

    for uti in public.plain-text public.source-code; do
        duti -s "${sublime_bundle_id}" "${uti}" all
    done

    echo "Set Sublime Text as default for plain text and source code"
}


# Enable highlight hover effect for the grid view of a stack (Dock)
defaults write com.apple.dock mouse-over-hilite-stack -bool true

# Set the icon size of Dock items to 52 pixels
defaults write com.apple.dock tilesize -int 52

# Change minimize/maximize window effect
defaults write com.apple.dock mineffect -string "scale"

# Minimize windows into their application’s icon
defaults write com.apple.dock minimize-to-application -bool false

# Enable spring loading for all Dock items
defaults write com.apple.dock enable-spring-load-actions-on-all-items -bool true

# Show indicator lights for open applications in the Dock
defaults write com.apple.dock show-process-indicators -bool true

# Stop iTunes from responding to the keyboard media keys
launchctl unload -w /System/Library/LaunchAgents/com.apple.rcd.plist 2> /dev/null || true

### Dock Tweaks ###
# Speed up desktop switching animations
defaults write com.apple.dock workspaces-swoosh-animation-off -bool YES

# Faster Mission Control animations
defaults write com.apple.dock expose-animation-duration -float 0.1

# Disable Dock magnification for faster response
defaults write com.apple.dock magnification -bool false

# Auto-hide Dock instantly
defaults write com.apple.dock autohide-delay -float 0

# Speed up the Dock's show/hide animation
defaults write com.apple.dock autohide-time-modifier -float 0

# Automatically hide and show the Dock
defaults write com.apple.dock autohide -bool true

# Immediately switch Spaces when clicking on Dock apps
defaults write com.apple.dock workspaces-auto-swoosh -bool YES

# Force Dock to react instantly when mouse touches edge
defaults write com.apple.dock mouse-over-hint -bool true

# Restart Dock to apply settings
killall Dock || true

### Finder Tweaks ###
# Always show hidden files
defaults write com.apple.finder AppleShowAllFiles -bool true

# Show full path in Finder title bar
defaults write com.apple.finder _FXShowPosixPathInTitle -bool true

# Restart Finder to apply settings
killall Finder || true

# Speed up window resize animations
defaults write -g NSWindowResizeTime -float 0.001

# Disable most animations in Quick Look & other system dialogs
defaults write -g QLPanelAnimationDuration -float 0

# Disable automatic sheet slide-down animations
defaults write -g NSAutomaticWindowAnimationsEnabled -bool false

install_homebrew_dependencies
link_sublime_config
set_default_text_editor_to_sublime

echo "macOS tweaks applied ✅"
