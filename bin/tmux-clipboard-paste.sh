#!/usr/bin/env bash
set -euo pipefail

function has_clipboard_paste() {
    command -v pbpaste &>/dev/null \
        || { [[ -n "${WAYLAND_DISPLAY:-}" ]] && command -v wl-paste &>/dev/null; } \
        || { [[ -n "${DISPLAY:-}" ]] && command -v xclip &>/dev/null; } \
        || { [[ -n "${DISPLAY:-}" ]] && command -v xsel &>/dev/null; }
}

if [[ "${1:-}" == "--check" ]]; then
    has_clipboard_paste
    exit $?
fi

if command -v pbpaste &>/dev/null; then
    exec pbpaste
elif [[ -n "${WAYLAND_DISPLAY:-}" ]] && command -v wl-paste &>/dev/null; then
    exec wl-paste --no-newline
elif [[ -n "${DISPLAY:-}" ]] && command -v xclip &>/dev/null; then
    exec xclip -selection clipboard -o
elif [[ -n "${DISPLAY:-}" ]] && command -v xsel &>/dev/null; then
    exec xsel --clipboard --output
fi

echo "No supported clipboard paste command found." >&2
exit 1
