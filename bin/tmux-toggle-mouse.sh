#!/usr/bin/env bash
set -euo pipefail

current_state="$(tmux show -gv mouse)"

if [[ "${current_state}" == "on" ]]; then
    tmux set -g mouse off
    tmux display-message "mouse off"
else
    tmux set -g mouse on
    tmux display-message "mouse on"
fi
