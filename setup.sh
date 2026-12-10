#!/usr/bin/env bash
# Dotfiles installer, requires bash or zsh, installs prereqs
# For KiSM's dotfiles specifically

# Turn on errors
set -e

export DEBIAN_FRONTEND=noninteractive

install_base="zsh git git-lfs htop tmux curl wget tree ncdu stow jq"
install_apt_brew_dnf_pacman="neovim"
install_pkg="vim-console"
install_brew="htop tmux wget tree ncdu stow coreutils neovim gnupg pinentry-mac"
install_apt="software-properties-common gnupg2 pinentry-curses libatomic1"
install_dnf="pinentry libatomic" # pinentry: gnupg2 only weak-depends on it, and weak deps are off below

function setup_brew() {
    if ! prep_sudo; then
        return 0
    fi

    h1 "Brew (MacOS Package Manager)"
    if ! which brew >/dev/null; then
        h2 "Installing Brew"
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/master/install.sh)"
    else
        h2 "Updating Brew"
        brew update
    fi

    h2 "Updating Brew Formulas"
    brew upgrade

    h2 "Installing Packages"
    echo
    # shellcheck disable=SC2086 # Required here to split the package list
    brew install $install_brew

    h2 "gpg-agent: pinentry-mac (passphrase prompt in a GUI, can save to Keychain)"
    mkdir -p ~/.gnupg && chmod 700 ~/.gnupg
    echo "pinentry-program $(brew --prefix)/bin/pinentry-mac" >~/.gnupg/gpg-agent.conf
    gpgconf --kill gpg-agent || true
}

function setup_pkg() {
    if ! prep_sudo; then
        return 0
    fi

    to_install="$install_base $install_pkg"

    h2 "pkg update"
    yes | sudo pkg update
    h2 "pkg upgrade"
    yes | sudo pkg upgrade
    h2 "Installing Packages"
    # shellcheck disable=SC2086 # Required here to split the package list
    yes | sudo pkg install $to_install

    h3 "Remember to set zsh as your default shell!"
}

function setup_pacman() {
    if ! prep_sudo; then
        return 0
    fi

    to_install="$install_base $install_apt_brew_dnf_pacman"

    h1 "Updating $PRETTY_NAME"
    h2 "pacman -Syyu"
    sudo pacman -Syyu --noconfirm
    h2 "Installing Packages"
    # shellcheck disable=SC2086 # Required here to split the package list
    sudo pacman -S --noconfirm --needed $to_install

    set_shell
}

function setup_apt() {
    if ! prep_sudo; then
        return 0
    fi

    to_install="$install_base $install_apt_brew_dnf_pacman"

    h1 "Updating $PRETTY_NAME"
    h2 "apt update"
    sudo apt-get update
    # shellcheck disable=SC2086 # Required here to split the package list
    sudo apt-get install --no-install-recommends -y $install_apt
    # Ubuntu 26.04+ ships a recent enough neovim in the main repos
    if [ "$ID" == "ubuntu" ] && [ "${VERSION_ID%%.*}" -ge 26 ]; then
        h2 "Ubuntu $VERSION_ID detected, using neovim from the Ubuntu repos"
    else
        h2 "add-apt-repository -y ppa:neovim-ppa/unstable"
        sudo add-apt-repository -y ppa:neovim-ppa/unstable
    fi
    h2 "apt upgrade"
    sudo apt-get upgrade -y
    h2 "Installing Packages"
    # shellcheck disable=SC2086 # Required here to split the package list
    sudo apt-get install --no-install-recommends -y $to_install

    set_shell
}

function setup_dnf() {
    if ! prep_sudo; then
        return 0
    fi

    to_install="$install_base $install_apt_brew_dnf_pacman $install_dnf"

    h1 "Updating $PRETTY_NAME"
    h2 "dnf clean all"
    sudo dnf clean all
    h2 "dnf upgrade"
    sudo dnf upgrade -y
    if [ "$ID" == "fedora" ] || [[ $NAME == *"fedora"* ]]; then
        h2 "Fedora based system detected, enabling rpmfusion repos"
        sudo dnf install -y https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-"$(rpm -E %fedora)".noarch.rpm https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-"$(rpm -E %fedora)".noarch.rpm
    elif [ "$ID" == "ol" ]; then
        h2 "Oracle Linux detected, enabling Oracle EPEL repo"
        sudo dnf install -y "oracle-epel-release-el${VERSION_ID%%.*}"
    else
        h2 "Enabling EPEL repo"
        sudo dnf install -y epel-release
    fi

    h2 "Installing Packages"
    # shellcheck disable=SC2086 # Required here to split the package list
    sudo dnf --setopt=install_weak_deps=False --best install -y $to_install

    set_shell
}

function set_shell() {
    echo
    if ! getent passwd "$USER" | cut -d : -f 7 | grep zsh >/dev/null; then
        h1 "Setting zsh as user's shell"
        h2 "Setting your default shell:"
        myshell=$(grep -m 1 "zsh" /etc/shells)
        set +e
        if type chsh >/dev/null; then
            sudo chsh -s "$myshell" "$USER"
        else
            sudo usermod --shell "$myshell" "$USER"
        fi
        set -e
    else
        echo "User $USER is already using zsh as their shell"
    fi
}

function is_codespaces() {
    [ -n "${CODESPACES:-}" ] || [ -n "${GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN:-}" ] || [ -n "${CODESPACE_NAME:-}" ]
}

function prep_sudo() {
    h3 "Installing packages will require sudo, checking if sudo is installed:"
    if ! command -v sudo >/dev/null 2>&1; then
        h3 "sudo not found, skipping package installation"
        return 1
    fi

    if ! sudo -n true 2>/dev/null; then
        h3 "Passwordless sudo is not available, skipping package installation"
        return 1
    fi

    sudo echo "Starting install!"
}

function hr() {
    echo
    echo "  .--.      .--.      .--.      .--.      .--.      .--.      .--.      .--."
    echo ":::::.\\::::::::.\\::::::::.\\::::::::.\\::::::::.\\::::::::.\\::::::::.\\::::::::.\\"
    echo "'      \`--'      \`--'      \`--'      \`--'      \`--'      \`--'      \`--'      \`"
}

function h1() {
    echo
    echo "-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-"
    echo " $1"
    echo "-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-"
}

function h2() {
    echo
    echo -e "\033[0;35m$1\033[0m"
}

function h3() {
    echo
    echo -e "$1"
}

# Set working dir
cd "$(dirname "$0")"

# Help
if [[ $1 == --help ]]; then
    echo "Kieran's Dotfiles installer"
    echo "bash setup.sh --allow-root         # If you want to allow this to setup on the root account"
    echo "bash setup.sh --no-package-install # Don't install packages with the package manager, useful for re-running"
    exit 0
fi

# Start
hr
h1 "Dotfiles Install!"

# Preflight checks
if [ $EUID -eq 0 ] && [[ $1 != --allow-root ]]; then
    echo "This script must not be run as root!"
    echo "Use --allow-root if you really want to risk these wild dotfiles"
    echo "being added to the root user of your stable system."
    exit 1
fi

# Call function according to detected distro
h2 "Detecting OS:"
unameresult=$(uname)

skip_package_install=false
if [[ $1 == --no-package-install ]]; then
    skip_package_install=true
fi

if is_codespaces; then
    h2 "GitHub Codespaces detected; skipping package-manager installs to avoid long startup hangs"
    skip_package_install=true
fi

if [[ "$skip_package_install" != true ]]; then
    case $unameresult in
    Darwin)
        echo "MacOS"
        setup_brew
        ;;

    FreeBSD)
        echo "$unameresult"
        setup_pkg
        ;;

    SunOS)
        echo "$unameresult"
        setup_pkg
        ;;
    Linux)
        # Source linux os info
        if test -f /etc/os-release; then
            # shellcheck disable=SC1091
            source /etc/os-release
            echo "$PRETTY_NAME"
        else
            echo "What Linux is this even?"
        fi

        if type pacman >/dev/null 2>/dev/null; then
            setup_pacman
        elif type apt >/dev/null 2>/dev/null; then
            setup_apt
        elif type dnf >/dev/null 2>/dev/null; then
            setup_dnf
        else
            echo "Unknown *Nix distro"
        fi
        ;;
    *)
        echo "What OS is this even?"
        exit 1
        ;;
    esac
fi

# Claude settings: tracked shared base merged over the untracked, machine-local settings.json
# (which keeps local-only keys like autoMode). Shared keys from the base win.
if type jq >/dev/null; then
    h1 "Merging Claude settings"
    claude_settings=.claude/settings.json
    [ -f "$claude_settings" ] || echo '{}' >"$claude_settings"
    jq -s '.[0] * .[1]' "$claude_settings" .claude/settings.base.json >"$claude_settings.tmp"
    mv "$claude_settings.tmp" "$claude_settings"
else
    h3 "jq not found, skipping Claude settings merge"
fi

# Stow
h1 "Stowing dotfiles"
if type stow >/dev/null; then
    h2 "Stowing dotfiles"
    stow --no-folding --adopt --target="$HOME" --stow .
else
    h3 "stow not found, skipping"
fi

# ZSH
if type zsh >/dev/null; then
    h1 "Setting up zsh"
    echo "Will install zinit when you open a new shell"
else
    h3 "zsh not found, skipping"
fi

# Git
if type git >/dev/null; then
    h1 "Setting up git"
    #h2 "Email"
    if [ "$USER" = "kism" ]; then
        h2 "Setting email as username is kism"
        git config --global user.email "me@kierangee.au"
    fi
    h2 "Name"
    git config --global user.name "Kieran Gee"
    h2 "Credential Helper"
    git config --global credential.helper store
    h2 "Rebase setting"
    git config --global pull.rebase true
    h2 "CRLF"
    git config --global core.autocrlf false
    h2 "EOL LF"
    git config --global core.eol lf
    h2 "Editor: vim"
    git config --global core.editor vim
    h2 "New repo default branch name"
    git config --global init.defaultBranch main
    h2 "rerere"
    git config --global rerere.enabled true
    h2 "Global git ignore: ~/.gitignore_global"
    printf '%s\n' .DS_Store '.Trash-*' .fseventsd .Spotlight-V100 Thumbs.db >~/.gitignore_global
    git config --global core.excludesfile ~/.gitignore_global
    # Sign commits if this machine has a GPG key for our email (repo rules require verified signatures)
    git_email=$(git config --global user.email || true)
    if type gpg >/dev/null && [ -n "$git_email" ]; then
        signing_key=$(gpg --list-secret-keys --with-colons "<$git_email>" 2>/dev/null | awk -F: '$1=="sec" {print $5; exit}')
        if [ -n "$signing_key" ]; then
            h2 "Commit signing with GPG key $signing_key"
            git config --global user.signingkey "$signing_key"
            git config --global commit.gpgsign true
            git config --global tag.gpgsign true
        else
            h3 "No GPG key for $git_email, commit signing not set up"
        fi
    fi
else
    h3 "git not found, skipping"
fi

# SSH, this just exists to ensure COLORTERM is set for ssh sessions
if type ssh >/dev/null; then
    mkdir -p ~/.ssh
    touch ~/.ssh/config
    if ! grep -q "COLORTERM" ~/.ssh/config; then
        h1 "Setting up ssh config for COLORTERM"
        {
            echo "Host *"
            echo "    SendEnv COLORTERM"
        } >>~/.ssh/config
    else
        h3 "ssh config already set up, skipping"
    fi
else
    h3 "ssh not found, skipping"
fi

# sshd side: accept COLORTERM from clients
sshd_conf=/etc/ssh/sshd_config.d/99-colorterm.conf
if [ -d /etc/ssh/sshd_config.d ] && [ ! -f "$sshd_conf" ]; then
    if command -v sudo >/dev/null 2>&1 && sudo -n true 2>/dev/null; then
        h1 "Setting up sshd to accept COLORTERM"
        echo "AcceptEnv COLORTERM" | sudo tee "$sshd_conf" >/dev/null
    else
        h3 "No passwordless sudo, skipping sshd COLORTERM config"
    fi
fi

h3 "All done!"
hr
echo
