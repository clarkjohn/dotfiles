#!/usr/bin/env bash
set -euo pipefail

script_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
base="$("${script_dir}/git-github-base-url.sh")"

if [[ -z "${base}" || ! -t 1 ]]; then
    exec git log --pretty=pretty-short --date=format:'%a %m-%d-%y %H:%M' --decorate -20 --no-merges "$@"
fi

yellow=$'\033[33m'
cyan=$'\033[36m'
red=$'\033[31m'
reset=$'\033[0m'

git log --decorate -20 --no-merges --date=format:'%a %m-%d-%y %H:%M' --format='%h%x09%H%x09%ad%x09%<(10,trunc)%an%x09%s%x09%d' "$@" |
while IFS=$'\t' read -r short full date author subject decorate; do
    printf '\033]8;;%s/commit/%s\033\\%s%s%s\033]8;;\033\\ %s%s%s %s%s%s %s%s%s%s\n' \
        "${base}" "${full}" \
        "${yellow}" "${short}" "${reset}" \
        "${cyan}" "${date}" "${reset}" \
        "${red}" "${author}" "${reset}" \
        "${subject}" \
        "${yellow}" "${decorate}" "${reset}"
done
