# .zshrc
# Lines between "# simple:skip" and "# simple:end" are stripped by setup_simple.sh
# https://github.com/kism/dotfiles/blob/main/.zshrc

# region: non-interactive
typeset -U path # no duplicate PATH entries in nested shells, only holds for path=(...) not PATH=...

# set PATH so it includes user's private bin if it exists
if [[ -d "$HOME/.local/bin" ]]; then
    path=("$HOME/.local/bin" $path)
fi

# If we are not an interactive shell, don't do anything else
if [[ ! -o interactive ]]; then
    return
fi
# endregion

# region: aliases
alias ip='ip --color=auto'
alias please='sudo $(fc -ln -1)'
alias sudp='sudo'
alias tmux='tmux -u'
alias sl='ls'

if [[ "$OSTYPE" != darwin* ]]; then
    alias ls='ls --color=auto --group-directories-first -F'
elif type gls >/dev/null; then # GNU ls from brew coreutils
    alias ls='gls --color=auto --group-directories-first -F'
else
    alias ls='ls --color=auto -F'
fi
alias nano='vim'
alias bim='echo -e "\033[0;31m\033[0;41mB\033[0mim"'
alias screen='echo no #'
alias cgrep='grep --color=always -e "^" -e'
alias youtube-dl='yt-dlp -o "%(upload_date)s %(title)s [%(id)s].%(ext)s"'
alias whom=who
# endregion

# region: editor
if type nvim >/dev/null; then
    alias vim=nvim
    alias view="nvim -R"
fi

# Just a warning, this sets the zsh binds into vim mode
export EDITOR=vim
export VISUAL=vim
# endregion

# region: exports
export VIRTUAL_ENV_DISABLE_PROMPT=1 # VSCode Fix?
export GPG_TTY=$TTY                 # pinentry-curses prompts here (git commit -S over ssh)
if [[ "$OSTYPE" == darwin* ]]; then
    export ZSH_DISABLE_COMPFIX="true"              # Brew multiuser
    export OBJC_DISABLE_INITIALIZE_FORK_SAFETY=YES # Unbreak ansible on macos
else
    export SYSTEMD_COLORS=true
    export SYSTEMD_PAGER=
fi
# endregion

# region: history
export HISTFILE=~/.zsh_history
export HISTSIZE=12000 # must exceed SAVEHIST for hist_expire_dups_first to do anything
export SAVEHIST=10000
## History command configuration, from oh-my-zsh
setopt extended_history       # record timestamp of command in HISTFILE
setopt hist_expire_dups_first # delete duplicates first when HISTFILE size exceeds HISTSIZE
setopt hist_ignore_dups       # ignore duplicated commands history list
setopt hist_ignore_space      # ignore commands that start with space
setopt hist_verify            # show command with history expansion to user before running it
setopt share_history          # share command history data

# Enable beginning-search
autoload -U up-line-or-beginning-search
autoload -U down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
# endregion

# region: keybinds
# Load terminfo
zmodload zsh/terminfo

if [[ "$OSTYPE" == darwin* ]] && [[ $EUID -eq 0 ]]; then # Set this for root user on macOS so ghostty doesn't get in the way
    export TERM="xterm-256color"
fi

# https://en.wikipedia.org/wiki/ANSI_escape_code
# https://gist.github.com/fnky/458719343aabd01cfb17a3a4f7296797
# https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/refs/heads/master/lib/key-bindings.zsh
# Honestly, if you want to know what a keybinding is, sleep 60 and just press the key

# Unbind vi-cmd-mode, I think this is escape
bindkey -r "^["

# Home, end
bindkey "${terminfo[khome]}" beginning-of-line
bindkey "${terminfo[kend]}" end-of-line
bindkey "^[[H" beginning-of-line
bindkey "^[[F" end-of-line

## ctrl+arrows
bindkey "\e[1;5C" forward-word
bindkey "\e[1;5D" backward-word

## alt+arrows
bindkey "^[f" forward-word
bindkey "^[b" backward-word

## Command+arrows
bindkey -r "^E"
bindkey -r "^A"

# delete
bindkey "${terminfo[kdch1]}" delete-char

# backspace
# bindkey -v '^?' backward-delete-char
bindkey "${terminfo[kbs]}" backward-delete-char

## ctrl+delete
bindkey "\e[3;5~" kill-word

## ctrl+backspace
bindkey '^H' backward-kill-word

## ctrl+shift+delete
bindkey "\e[3;6~" kill-line

# Up, down
bindkey "${terminfo[kcuu1]}" up-line-or-beginning-search
bindkey "${terminfo[kcud1]}" down-line-or-beginning-search
## ctrl+r, vi insert mode (EDITOR=vim) binds it to redisplay otherwise
bindkey "^R" history-incremental-search-backward

## Up, down, God know why, ghostty?
bindkey "^[[A" up-line-or-beginning-search
bindkey "^[[B" down-line-or-beginning-search

# endregion

# region: root user
if [[ $EUID -eq 0 ]]; then
    export PS1="%{%F{196}%}%n%{%F{202}%}@%{%F{208}%}%m %{%F{220}%}%~
%{%F{196}%}#%{%f%} "
    autoload -U compinit
    compinit -i
    zstyle ':completion:*' menu select
    return # End early since nothing following matters for root
fi
# endregion

# simple:skip
# region: functions
# Due to weirdness with emojis, we need these variables
if [[ "$TERM_PROGRAM" == vscode ]]; then # Check if we are in a vscode terminal
    EXTRA_SPACING_EMOJI=" "
    SPACING_SYMBOLS_AFTER=" "
    SPACING_SYMBOLS_BEFORE=" "
elif [[ "$TERM" == alacritty ]]; then
    EXTRA_SPACING_EMOJI=" "
    SPACING_SYMBOLS_AFTER=""
    SPACING_SYMBOLS_BEFORE=""
else
    EXTRA_SPACING_EMOJI=""
    SPACING_SYMBOLS_AFTER=" "
    SPACING_SYMBOLS_BEFORE=" "
fi

get_mercury_retrograde() {
    RESULT=""
    RETROGRADETEMPFILE=~/.config/mercuryretrograde
    if [[ ! -f $RETROGRADETEMPFILE ]]; then
        mkdir -p ~/.config/ >/dev/null
        touch -a -m -t 197001010000.00 $RETROGRADETEMPFILE
    fi
    if type curl >/dev/null; then
        # ponytail: refresh detached so shell startup never waits on the network,
        # this shell prints the cached answer (blank until the first fetch lands)
        if [[ $(find "$RETROGRADETEMPFILE" -mmin +600 -print) ]]; then
            { curl --max-time 5 -s https://mercuryretrogradeapi.com >|"$RETROGRADETEMPFILE.new" 2>/dev/null &&
                [[ -s "$RETROGRADETEMPFILE.new" ]] &&
                mv "$RETROGRADETEMPFILE.new" "$RETROGRADETEMPFILE"; } >/dev/null 2>&1 &|
        fi
        if [[ -s $RETROGRADETEMPFILE ]]; then
            if grep -q false $RETROGRADETEMPFILE; then
                RESULT="☿$SPACING_SYMBOLS_AFTER\033[0;32mPrograde\033[0m"
            else
                RESULT="☿$SPACING_SYMBOLS_AFTER\033[0;31mRetrograde\033[0m"
            fi
        fi
    fi
    echo -e "$RESULT"
}

load_ssh_keys() {
    # This also fixes vscode
    SSH_AGENT_FOLDERS=(${(f)$(ls -1 /tmp | grep ssh)})
    if [[ -S ~/.ssh/agent.sock ]]; then
        export SSH_AUTH_SOCK=~/.ssh/agent.sock # ~/.ssh/rc keeps this on the newest session's agent
    elif [[ -n "$SSH_AGENT_FOLDERS" ]]; then
        export SSH_AUTH_SOCK=$(/bin/ls -t /tmp/ssh-**/* | head -1)
    fi

    # Load up ssh keys into keychain if it is on this system
    if type keychain >/dev/null; then
        sshkeylist=('id_rsa' 'id_ed25519')

        for i in $sshkeylist; do
            if [[ -e ~/.ssh/$i ]]; then
                if ! eval "$(keychain -q --eval --agents ssh "$i")"; then
                    echo "Keychain failed to load $i"
                    echo "run 'ssh-agent -s', kill the pid listed 'kill -9 PID' and try again"
                fi
            fi
        done
    fi
}

get_ssh_keys_loaded() {
    [[ -n "$SSH_AUTH_SOCK" ]] && echo 1 || echo 0 # If we have an SSH_AUTH_SOCK we have a key loaded
}

check_modern_terminal() {
    [[ "$TERM" != vt* && "$TERM" != linux && "$TERM" != dumb ]] # Easier to check if it not a legacy terminal
}

# endregion

# region: ssh keys
load_ssh_keys
# endregion

# region: startup message
## Operating system
if [[ -f /etc/os-release ]]; then # Linux
    echo -e "$(. /etc/os-release && echo "$PRETTY_NAME"), \c" # subshell, keeps NAME/ID/VERSION out of the shell
elif type sw_vers >/dev/null; then # MacOS
    echo -e "$(sw_vers | grep -E "ProductName|ProductVersion" | awk '{print $2}' | tr '\n' ' ' | sed 's/.$//'), \c"
fi

## Kernel version
echo -e "$(uname -s -r), \c"

## Ssh keys loaded, mercury retrograde
if check_modern_terminal; then
    echo -e "🗝️$EXTRA_SPACING_EMOJI$(get_ssh_keys_loaded),$SPACING_SYMBOLS_BEFORE\c"
    echo -e "$(get_mercury_retrograde)\c"
else
    echo -e "SSH KEYS: $(get_ssh_keys_loaded), \c"
fi

if [[ $OSTYPE == darwin* ]]; then
    # Real local mounts only, /Volumes has stale folders (e.g. Time Machine) and network shares
    if mount | grep ' on /Volumes/.*, local' | grep -v nobrowse | grep -qv ' on /Volumes/Recovery '; then
        echo -e ", 💾\c"
    fi
    # Scrobbling is critical, shout if it isn't running
    if ! pgrep -x FastScrobbler >/dev/null; then
        echo -e ", \033[0;31m🎵❌ FastScrobbler DOWN\033[0m\c"
    fi
fi

## If COLORTERM is not set, alert the user
if [[ -z "$COLORTERM" ]]; then
    echo -e ", \033[0;33mCOLORTERM not set!\033[0m"
else
    echo -e ""
fi

# endregion
# simple:end

# region: local programming tools
## Node Version Manager, only if actually installed
if [[ -s "$HOME/.nvm/nvm.sh" ]]; then
    export NVM_DIR="$HOME/.nvm"
    \. "$NVM_DIR/nvm.sh" --no-use # This loads nvm
    NVM_COMPLETION="$NVM_DIR/bash_completion"
elif [[ -s /opt/homebrew/opt/nvm/nvm.sh ]]; then
    export NVM_DIR="$HOME/.nvm" # brew keeps the script in the cellar, the versions here
    \. /opt/homebrew/opt/nvm/nvm.sh --no-use
    NVM_COMPLETION=/opt/homebrew/opt/nvm/etc/bash_completion.d/nvm
fi
# --no-use skips nvm resolving the default alias (~200ms), so put the newest matching install on PATH ourselves
# ponytail: assumes alias/default is a version (26, v26.8.2), not lts/* or node; those get no node until `nvm use`
if [[ -s "$NVM_DIR/alias/default" ]]; then
    nvm_default=$(<"$NVM_DIR/alias/default")
    nvm_bins=("$NVM_DIR"/versions/node/v${nvm_default#v}(|.*)/bin(Nn))
    (($#nvm_bins)) && path=($nvm_bins[-1] $path)
    unset nvm_default nvm_bins
fi

## Rust
if [[ -f "$HOME/.cargo/env" ]]; then
    source "$HOME/.cargo/env"
fi

## Go
if [[ -d "$HOME/go/bin" ]]; then
    path=("$HOME/go/bin" $path)
fi

## Pnpm
export PNPM_HOME="$HOME/.local/share/pnpm"
path=("$PNPM_HOME/bin" $path)
# endregion

# region: prompt + plugins

# Fallback prompt, starship replaces it; the only prompt in the simple version
export PS1="%{%F{39}%}%n%{%F{45}%}@%{%F{51}%}%m %{%F{195}%}%~
%{%F{39}%}$%{%f%} "

# simple:skip
### Added by Zinit's installer
if [[ ! -f $HOME/.local/share/zinit/zinit.git/zinit.zsh ]]; then
    print -P "%F{33} %F{220}Installing %F{33}ZDHARMA-CONTINUUM%F{220} Initiative Plugin Manager (%F{33}zdharma-continuum/zinit%F{220})…%f"
    command mkdir -p "$HOME/.local/share/zinit" && command chmod g-rwX "$HOME/.local/share/zinit"
    command git clone https://github.com/zdharma-continuum/zinit "$HOME/.local/share/zinit/zinit.git" &&
        print -P "%F{33} %F{34}Installation successful.%f%b" ||
        print -P "%F{160} The clone has failed.%f%b"
fi

source "$HOME/.local/share/zinit/zinit.git/zinit.zsh"
autoload -Uz _zinit
((${+_comps})) && _comps[zinit]=_zinit
## End of Zinit's installer chunk

# zinit packages, mostly use Pretzo plugins
zi snippet PZTM::environment
zi snippet PZTM::terminal
zi snippet PZTM::directory
zi snippet PZTM::utility
zi snippet PZTM::completion
zi light zdharma-continuum/fast-syntax-highlighting

zi load 'zsh-users/zsh-history-substring-search'
# Page Up
bindkey "^[[5~" history-substring-search-up
# Page Down
bindkey "^[[6~" history-substring-search-down

zi load 'matthiasha/zsh-uv-env'           # Load Python virtual environments per UV
zi load 'martvdmoosdijk/zsh-nvm-auto-use' # Load Node.js versions per project

# Starship handles the prompt
zi ice as"command" from"gh-r" \
    atclone"./starship init zsh > init.zsh; ./starship completions zsh > _starship" \
    atpull"%atclone" src"init.zsh"
zi light starship/starship
# simple:end
# endregion

# Ensure completion is initialized before sourcing any completion scripts
if ! typeset -f compdef >/dev/null 2>&1; then
    autoload -Uz compinit
    compinit -i
fi
zstyle ':completion:*' menu select

# region: Completions
command -v kubectl >/dev/null && source <(kubectl completion zsh)
command -v docker >/dev/null && source <(docker completion zsh)
command -v uv >/dev/null && eval "$(uv generate-shell-completion zsh)"
command -v uvx >/dev/null && eval "$(uvx --generate-shell-completion zsh)"
# nvm's bash_completion runs its own (second) compinit unless compinit is already loaded, so it must come after compinit
[[ -s "$NVM_COMPLETION" ]] && source "$NVM_COMPLETION"
if [[ "$TERM_PROGRAM" == "vscode" ]]; then # if-form so a non-vscode shell does not start with $? = 1
    source "$(code --locate-shell-integration-path zsh)"
fi
# endregion
