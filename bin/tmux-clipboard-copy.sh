#!/usr/bin/env bash
set -euo pipefail

function has_clipboard_copy() {
    command -v pbcopy &>/dev/null \
        || { [[ -n "${WAYLAND_DISPLAY:-}" ]] && command -v wl-copy &>/dev/null; } \
        || { [[ -n "${DISPLAY:-}" ]] && command -v xclip &>/dev/null; } \
        || { [[ -n "${DISPLAY:-}" ]] && command -v xsel &>/dev/null; }
}

if [[ "${1:-}" == "--check" ]]; then
    has_clipboard_copy
    exit $?
fi

if command -v pbcopy &>/dev/null; then
    exec pbcopy
elif [[ -n "${WAYLAND_DISPLAY:-}" ]] && command -v wl-copy &>/dev/null; then
    exec wl-copy
elif [[ -n "${DISPLAY:-}" ]] && command -v xclip &>/dev/null; then
    exec xclip -selection clipboard -in
elif [[ -n "${DISPLAY:-}" ]] && command -v xsel &>/dev/null; then
    exec xsel --clipboard --input
fi

echo "No supported clipboard copy command found." >&2
exit 1
