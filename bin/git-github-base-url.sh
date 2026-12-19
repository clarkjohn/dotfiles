#!/usr/bin/env bash
set -euo pipefail

remote="$(git config --get remote.origin.url || true)"

case "${remote}" in
    git@github.com:*)
        path="${remote#git@github.com:}"
        ;;
    ssh://git@github.com/*)
        path="${remote#ssh://git@github.com/}"
        ;;
    https://github.com/*)
        path="${remote#https://github.com/}"
        ;;
    http://github.com/*)
        path="${remote#http://github.com/}"
        ;;
    *)
        exit 0
        ;;
esac

printf 'https://github.com/%s\n' "${path%.git}"
