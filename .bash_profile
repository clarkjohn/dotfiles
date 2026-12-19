#!/usr/bin/env bash

# Ghostty's Bash integration enables cwd inheritance, prompt markers, and
# remote TERM handling. Keep this at the top so later shell customizations
# don't interfere with it.
if [[ -n "${GHOSTTY_RESOURCES_DIR:-}" ]]; then
    ghostty_bash_integration="${GHOSTTY_RESOURCES_DIR}/shell-integration/bash/ghostty.bash"
    if [[ -r "${ghostty_bash_integration}" ]]; then
        builtin source "${ghostty_bash_integration}"
    fi
    unset ghostty_bash_integration
fi

# Load shell dotfiles, prioritizing common configurations.
# - ~/.paths: Custom PATH configurations.
# - ~/.bash_prompt (macOS) or ~/.bash_prompt_linux (everything else): prompt.
# - ~/.exports: Environment variables.
# - ~/.aliases: Command aliases.
# - ~/.functions: Shell functions.
# - ~/.extra: Personal settings not committed to version control.
# - ~/.history: History-related settings.
if [[ "$(uname -s)" == "Darwin" ]]; then
    bash_prompt_file=~/.bash_prompt
else
    bash_prompt_file=~/.bash_prompt_linux
fi

# shellcheck disable=SC1090
for file in ~/.paths "$bash_prompt_file" ~/.exports ~/.aliases ~/.functions ~/.extra ~/.history; do
    if [[ -r "$file" && -f "$file" ]]; then
        source "$file"
    fi
done
unset file bash_prompt_file

# Enable dircolors for colored directory listings.
# Prioritize `gdircolors` (GNU coreutils) if available, otherwise use `dircolors`.
if [[ -f ~/.dircolors ]] && command -v gdircolors &>/dev/null; then
    eval "$(gdircolors -b ~/.dircolors)"
elif [[ -f ~/.dircolors ]] && command -v dircolors &>/dev/null; then
    eval "$(dircolors -b ~/.dircolors)"
fi

# Add tab completion for SSH hostnames based on ~/.ssh/config.
# Excludes wildcard entries for more precise completion.
if [[ -e "$HOME/.ssh/config" ]]; then
    complete -o "default" -o "nospace" -W "$(
        awk '
            /^[[:space:]]*Host[[:space:]]+/ {
                for (i = 2; i <= NF; i++) {
                    if ($i !~ /[*?]/) {
                        print $i
                    }
                }
            }
        ' ~/.ssh/config
    )" scp sftp ssh
fi

# Enable Git branch name completion.
# Ensure the git-completion.bash script is downloaded and sourced.
# To get the script, run:
# curl -L https://raw.githubusercontent.com/git/git/master/contrib/completion/git-completion.bash -o ~/.git-completion.bash
if [[ -f ~/.git-completion.bash ]]; then
    # shellcheck source=/dev/null
    . ~/.git-completion.bash
fi

# Enable tab completion for `g` (common alias for `git`) and `dotfiles`.
# This requires `__git_complete` to be available from git-completion.bash.
if type __git_complete &>/dev/null; then
    __git_complete g __git_main
    __git_complete dotfiles __git_main
fi

# Atuin shell integration.
# Load this last so its keybindings and prompt hooks win cleanly.
if command -v atuin &>/dev/null; then
    eval "$(atuin init bash --disable-ai)"

    # Ghostty on Bash >= 4.4 uses PS0/PROMPT_COMMAND instead of bash-preexec.
    # Bridge Ghostty's hooks to Atuin so commands are recorded immediately.
    if declare -F __ghostty_preexec_hook >/dev/null \
        && declare -F __ghostty_hook >/dev/null \
        && declare -F __atuin_preexec >/dev/null \
        && declare -F __atuin_precmd >/dev/null \
        && ! declare -F __bp_precmd_invoke_cmd >/dev/null \
        && ! declare -F __ghostty_atuin_bridge_installed >/dev/null; then
        __ghostty_atuin_bridge_installed() { :; }

        eval "$(declare -f __ghostty_preexec_hook | sed '1s/__ghostty_preexec_hook/__ghostty_preexec_hook_original/')"
        __ghostty_preexec_hook() {
            local cmd
            cmd=$(LC_ALL=C HISTTIMEFORMAT='' builtin history 1)
            cmd="${cmd#*[[:digit:]][* ] }"

            [[ -n "${cmd}" ]] && __atuin_preexec "${cmd}"
            __ghostty_preexec_hook_original
        }

        eval "$(declare -f __ghostty_hook | sed '1s/__ghostty_hook/__ghostty_hook_original/')"
        __ghostty_hook() {
            local ret=$?

            __atuin_set_ret_value "${ret}"
            __atuin_precmd

            __atuin_set_ret_value "${ret}"
            __ghostty_hook_original
        }
    fi
fi
