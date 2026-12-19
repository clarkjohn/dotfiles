#!/usr/bin/env bash
set -euo pipefail

script_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
base="$("${script_dir}/git-github-base-url.sh")"

if [[ -z "${base}" || ! -t 1 ]]; then
    exec git for-each-ref --sort=committerdate refs/heads/ --format='%(HEAD) %(color:cyan)%(refname:short)%(color:reset) - %(color:yellow)%(objectname:short)%(color:reset) - %(contents:subject) - %(color:red)%(authorname) %(color:reset)(%(color:green)%(committerdate:relative)%(color:reset))' "$@"
fi

cyan=$'\033[36m'
yellow=$'\033[33m'
red=$'\033[31m'
green=$'\033[32m'
reset=$'\033[0m'

git for-each-ref --sort=committerdate refs/heads/ --format='%(HEAD)	%(refname:short)	%(objectname:short)	%(objectname)	%(contents:subject)	%(authorname)	%(committerdate:relative)' "$@" |
while IFS=$'\t' read -r head branch short full subject author relative; do
    printf '%s \033]8;;%s/tree/%s\033\\%s%s%s\033]8;;\033\\ - \033]8;;%s/commit/%s\033\\%s%s%s\033]8;;\033\\ - %s - %s%s%s (%s%s%s)\n' \
        "${head}" \
        "${base}" "${branch}" "${cyan}" "${branch}" "${reset}" \
        "${base}" "${full}" "${yellow}" "${short}" "${reset}" \
        "${subject}" \
        "${red}" "${author}" "${reset}" \
        "${green}" "${relative}" "${reset}"
done
