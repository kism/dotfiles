#!/usr/bin/env bash
# Exclude directories from Time Machine.
#
#   ./timemachine_exclude.sh              # apply the lists below
#   ./timemachine_exclude.sh --dry-run    # show what would be excluded
#   ./timemachine_exclude.sh PATH...      # also exclude these paths
#
# Uses sticky exclusions (tmutil addexclusion): the exclusion is stored on the item
# itself and follows it if moved. The list applies to every account in /Users;
# other accounts' homes need sudo. Excluding only stops future backups; existing
# copies age out as old backups are thinned.

if [ "$(uname)" != "Darwin" ]; then
    echo "This script is for MacOS only."
    exit 1
fi

DRY_RUN=0
extra=()
for arg in "$@"; do
    case "$arg" in
    -n | --dry-run) DRY_RUN=1 ;;
    *) extra+=("$arg") ;;
    esac
done

# Paths to exclude, relative to each home folder
paths=(
    "Downloads"
    "Library/Caches"
    # Application Support: only re-downloadable / synced stuff. Keep Signal, PrismLauncher,
    # factorio, RetroArch, AddressBook etc. backed up (local-only saves/history).
    "Library/Application Support/Claude"
    "Library/Application Support/Steam"
    "Library/Application Support/discord"
    "Library/Application Support/Google"
    "Library/Application Support/Wineskin"
    "Library/Application Support/Code"
    "Library/Application Support/Firefox"
    "Library/Application Support/com.raycast.macos"
    "Library/Application Support/com.apple.wallpaper"
    "Library/Application Support/Spotify"
    "Library/Application Support/Caches"
    "Library/Application Support/aws-cloudformation-languageserver"
    "Library/Application Support/CrowdedStreet"
    "Library/Application Support/JDownloader 2"
    "Library/Application Support/ComfyUI"
    # MacWhisper: models + caches only; Database/ holds transcripts and imported media
    "Library/Application Support/MacWhisper/models"
    "Library/Containers/com.goodsnooze.MacWhisper/Data/Library/Application Support/MacWhisper/models"
    "Library/Containers/com.goodsnooze.MacWhisper/Data/Library/Caches"
    "Library/Containers/com.docker.docker"
    "Library/Developer/Xcode/DerivedData"
    "Library/Developer/CoreSimulator"
    ".cache"
    ".npm"
    ".pnpm-store"
    "Library/pnpm/store"
    ".local/share/pnpm"
    ".cargo/registry"
    ".rustup"
    ".gradle/caches"
    ".ollama/models"
    ".local/share/uv"
    "go/pkg/mod"
    ".Trash"
    "UTM"
    "VMs"
    "qemu"
    "ROMs"
    ".vscode"
    "Library/Containers/com.utmapp.UTM/Data/Documents" # UTM default VM location
)

# Paths not owned by you: excluded by fixed path (tmutil addexclusion -p), needs sudo
sudo_paths=(
    /Applications # reinstall with install_brew_gui.sh / install_appstore.sh
    /opt/homebrew # reinstall with install_brew_cli.sh

    /Users/qbtuser/Documents
    /Users/qbtuser/Movies
    /Users/qbtuser/.cache/uv
    /Users/qbtuser/.vscode/extensions
    /Users/qbtuser/projects/videoelo_bak
    "/Users/qbtuser/Library/Application Support/Claude/Cache"
    "/Users/qbtuser/Library/Application Support/Claude/Code Cache"
    "/Users/qbtuser/Library/Application Support/Claude/claude-code-vm"
    "/Users/qbtuser/Library/Application Support/Claude/vm_bundles"
    "/Users/qbtuser/Library/Application Support/Code/Cache"
    "/Users/qbtuser/Library/Application Support/Code/CachedExtensionVSIXs"
    "/Users/qbtuser/Library/Application Support/Google/GoogleUpdater"
    "/Users/qbtuser/Library/Application Support/com.apple.wallpaper/aerials"
    "/Users/qbtuser/Library/Application Support/MacWhisper/models"
    "/Users/qbtuser/Library/Containers/com.goodsnooze.MacWhisper/Data/Library/Caches"
    "/Users/qbtuser/Library/Containers/com.goodsnooze.MacWhisper/Data/Library/Application Support/MacWhisper/models"
    # MacWhisper's copies of transcribed media; transcripts live in Database/main.sqlite
    "/Users/qbtuser/Library/Containers/com.goodsnooze.MacWhisper/Data/Library/Application Support/MacWhisper/Database/ExternalMedia"
)

# Directory names to exclude wherever they appear under search_roots (regenerable stuff)
dir_names=(
    node_modules
    .venv
    venv
    .tox
    .mypy_cache
    .pytest_cache
    .ruff_cache
    .next
    target # rust
)
search_roots=(
    projects
    Documents
)

# Every account's home folder; homes other than yours are handled with sudo
homes=("$HOME")
for h in /Users/*; do
    [ "$h" = "$HOME" ] || [ "$h" = /Users/Shared ] || [ ! -d "$h" ] || homes+=("$h")
done

# exclude PATH [sudo]
exclude() {
    local p="$1" s="$2"
    $s test -e "$p" || return
    if $s tmutil isexcluded "$p" | grep -q '^\[Excluded\]'; then
        echo "already  $p"
    elif [ "$DRY_RUN" = 1 ]; then
        echo "would    $p ($($s du -sh "$p" 2>/dev/null | cut -f1))"
    else
        $s tmutil addexclusion "$p" && echo "excluded $p"
    fi
}

find_args=()
for name in "${dir_names[@]}"; do
    find_args+=(-name "$name" -o)
done
unset 'find_args[${#find_args[@]}-1]'

for home in "${homes[@]}"; do
    s=""
    [ "$home" = "$HOME" ] || s=sudo
    for rel in "${paths[@]}"; do
        exclude "$home/$rel" $s
    done
    for root in "${search_roots[@]}"; do
        $s test -d "$home/$root" || continue
        # -prune stops descending into matches (no node_modules inside node_modules)
        while IFS= read -r -d '' p; do
            exclude "$p" $s
        done < <($s find "$home/$root" -type d \( "${find_args[@]}" \) -prune -print0 2>/dev/null)
    done
done

for p in "${extra[@]}"; do
    exclude "$p"
done

for p in "${sudo_paths[@]}"; do
    if ! sudo test -e "$p"; then
        continue
    elif sudo tmutil isexcluded "$p" | grep -q '^\[Excluded\]'; then
        echo "already  $p"
    elif [ "$DRY_RUN" = 1 ]; then
        echo "would    $p ($(sudo du -sh "$p" 2>/dev/null | cut -f1), fixed path)"
    else
        sudo tmutil addexclusion -p "$p" && echo "excluded $p (fixed path)"
    fi
done

echo
echo "Done. Check with: tmutil isexcluded <path>   Remove with: tmutil removeexclusion <path>"
