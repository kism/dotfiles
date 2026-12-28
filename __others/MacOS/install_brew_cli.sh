#!/usr/bin/env bash

if [ "$(uname)" != "Darwin" ]; then
    echo "This script is for MacOS only."
    exit 1
fi

formulae=(
    mas
    ffmpeg
    yt-dlp
    coreutils
    htop
    btop
    fastfetch
    cmatrix
    asciiquarium # Only for its perl modules, see below
    nload
    gh
    git-lfs
    uv
    pnpm
    nvm
    shfmt
    neovim
    tmux
    stow
    ncdu
    tree
    wget
    rename
    exiftool
    imagemagick
    mpv
    nmap
    lazygit
    # rdfind
    # go
    # hashicorp/tap/terraform
    # qemu
    # mame
    # fwupd
    # makeicns
)

brew install "${formulae[@]}"

# asciiquarium: brew has 1.1, use the nothub fork with brew's perl modules, ~/.local/bin is before brew in PATH
aq_commit=84c2f0d298f2f3a8bb436b1611f3464f7ff8311b # 1.8
aq_brew="$(brew --prefix)/opt/asciiquarium/libexec"
aq_bin="$HOME/.local/bin/asciiquarium"
mkdir -p "$HOME/.local/bin"
# Same perl as brew's copy, since the Curses module is compiled for that version
curl -fsSL -o "$aq_bin" "https://raw.githubusercontent.com/nothub/asciiquarium/$aq_commit/asciiquarium" &&
    /usr/bin/sed -i '' "1s|.*|$(head -n 1 "$aq_brew/bin/asciiquarium") -I$aq_brew/lib/perl5|" "$aq_bin" &&
    chmod +x "$aq_bin"
