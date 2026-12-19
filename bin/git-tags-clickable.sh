#!/usr/bin/env bash
set -euo pipefail

script_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
base="$("${script_dir}/git-github-base-url.sh")"

if [[ -z "${base}" || ! -t 1 ]]; then
    exec git tag --sort=-creatordate "$@"
fi

cyan=$'\033[36m'
yellow=$'\033[33m'
reset=$'\033[0m'

git for-each-ref refs/tags --sort=-creatordate --format='%(refname:short)	%(objectname:short)' "$@" |
while IFS=$'\t' read -r tag short; do
    printf '\033]8;;%s/tree/%s\033\\%s%s%s\033]8;;\033\\ - %s%s%s\n' \
        "${base}" "${tag}" \
        "${cyan}" "${tag}" "${reset}" \
        "${yellow}" "${short}" "${reset}"
done
