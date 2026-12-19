#!/usr/bin/env bash
set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
    echo "macos.sh: not applicable on $(uname -s)"
    exit 0
fi

script_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
target_script="${script_dir%/bin}/.config/macos/macos.sh"

if [[ ! -x "${target_script}" ]]; then
    echo "macOS config script not found: ${target_script}" >&2
    exit 1
fi

exec "${target_script}" "$@"
