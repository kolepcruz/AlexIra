#!/usr/bin/env bash
# Install or update the AlexIra addon into a World of Warcraft AddOns folder.
#
# Usage: ./install.sh [options]
#   -d, --dest DIR     AddOns folder to install into (or set WOW_ADDONS)
#   -f, --flavor NAME  Client folder to look for (default: _forever_)
#   -p, --pull         Run "git pull --ff-only" in the repo before installing
#   -l, --link         Symlink the repo instead of copying (for development)
#   -n, --dry-run      Show what would change without touching anything
#   -h, --help         Show this help
#
# Saved settings live in WTF/, not in the addon folder, so updating never
# resets them.

set -euo pipefail

ADDON="AlexIra"
SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FLAVOR="_forever_"
DEST="${WOW_ADDONS:-}"
PULL=0
LINK=0
DRY=0

# Files in the repo that are not part of the addon.
EXCLUDES=(.git .gitignore .gitattributes .github install.sh README.md '*.md' .DS_Store)

die()  { printf 'error: %s\n' "$*" >&2; exit 1; }
info() { printf '%s\n' "$*"; }

usage() { sed -n '2,13p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; }

while [[ $# -gt 0 ]]; do
    case "$1" in
        -d|--dest)    [[ $# -ge 2 ]] || die "$1 needs a folder"; DEST="$2"; shift 2 ;;
        -f|--flavor)  [[ $# -ge 2 ]] || die "$1 needs a name";   FLAVOR="$2"; shift 2 ;;
        -p|--pull)    PULL=1; shift ;;
        -l|--link)    LINK=1; shift ;;
        -n|--dry-run) DRY=1; shift ;;
        -h|--help)    usage; exit 0 ;;
        *)            die "unknown option: $1 (see --help)" ;;
    esac
done

toc_version() { sed -n 's/^## Version:[[:space:]]*//p' "$1" 2>/dev/null | tr -d '\r' | head -n1; }

[[ -f "$SRC/$ADDON.toc" ]] || die "$ADDON.toc not found in $SRC"

# --- Find the AddOns folder --------------------------------------------------

find_addons() {
    local wow=() prefix
    # Wine / Lutris / Steam (Proton) prefixes.
    for prefix in "$HOME"/Games/* "$HOME"/.wine "$HOME"/.local/share/wineprefixes/* \
                  "$HOME"/.local/share/lutris/prefixes/* \
                  "$HOME"/.local/share/Steam/steamapps/compatdata/*/pfx \
                  "$HOME"/.steam/steam/steamapps/compatdata/*/pfx; do
        wow+=("$prefix/drive_c/Program Files (x86)/World of Warcraft"
              "$prefix/drive_c/Program Files/World of Warcraft")
    done
    # macOS.
    wow+=("/Applications/World of Warcraft" "$HOME/Applications/World of Warcraft")

    local w
    for w in "${wow[@]}"; do
        if [[ -d "$w/$FLAVOR" ]]; then
            printf '%s\n' "$w/$FLAVOR/Interface/AddOns"
        fi
    done
}

if [[ -z "$DEST" ]]; then
    mapfile -t found < <(find_addons)
    case "${#found[@]}" in
        0) die "could not find World of Warcraft/$FLAVOR. Pass --dest or set WOW_ADDONS." ;;
        1) DEST="${found[0]}" ;;
        *) info "Found more than one install:"
           printf '  %s\n' "${found[@]}"
           die "choose one with --dest" ;;
    esac
fi

DEST="${DEST%/}"
[[ "$(basename "$DEST")" == "AddOns" ]] || die "destination must be an AddOns folder: $DEST"
TARGET="$DEST/$ADDON"

# --- Update the source -------------------------------------------------------

if [[ $PULL -eq 1 ]]; then
    git -C "$SRC" rev-parse --git-dir >/dev/null 2>&1 || die "--pull needs $SRC to be a git repo"
    info "Pulling latest changes..."
    [[ $DRY -eq 1 ]] || git -C "$SRC" pull --ff-only
fi

NEW_VER="$(toc_version "$SRC/$ADDON.toc")"
OLD_VER=""
[[ -e "$TARGET/$ADDON.toc" ]] && OLD_VER="$(toc_version "$TARGET/$ADDON.toc")"

info "Source:      $SRC"
info "Destination: $TARGET"

run() { if [[ $DRY -eq 1 ]]; then printf '[dry-run] %s\n' "$*"; else "$@"; fi; }

if [[ ! -d "$DEST" ]]; then
    run mkdir -p "$DEST"
fi

# --- Install -----------------------------------------------------------------

if [[ $LINK -eq 1 ]]; then
    if [[ -L "$TARGET" && "$(readlink -f "$TARGET")" == "$SRC" ]]; then
        info "Already linked."
    else
        [[ -e "$TARGET" || -L "$TARGET" ]] && run rm -rf "$TARGET"
        run ln -s "$SRC" "$TARGET"
        info "Linked $TARGET -> $SRC"
    fi
else
    # A previous --link install: replace the link with a real copy.
    [[ -L "$TARGET" ]] && run rm -f "$TARGET"

    if command -v rsync >/dev/null 2>&1; then
        args=(-a --delete --itemize-changes)
        [[ $DRY -eq 1 ]] && args+=(--dry-run)
        for e in "${EXCLUDES[@]}"; do args+=(--exclude "$e"); done
        changes="$(rsync "${args[@]}" "$SRC/" "$TARGET/")"
        if [[ -n "$changes" ]]; then
            info "Changed files:"
            printf '%s\n' "$changes" | sed 's/^/  /'
        else
            info "No file changes."
        fi
    else
        # Fallback without rsync: copy to a temp folder, then swap it in.
        tmp="$DEST/.$ADDON.tmp.$$"
        run rm -rf "$tmp"
        run mkdir -p "$tmp"
        shopt -s dotglob nullglob
        for item in "$SRC"/*; do
            name="$(basename "$item")"
            skip=0
            for e in "${EXCLUDES[@]}"; do
                # shellcheck disable=SC2053  # glob match is intended
                [[ "$name" == $e ]] && { skip=1; break; }
            done
            [[ $skip -eq 1 ]] || run cp -R "$item" "$tmp/"
        done
        shopt -u dotglob nullglob
        run rm -rf "$TARGET"
        run mv "$tmp" "$TARGET"
    fi
fi

# --- Report ------------------------------------------------------------------

if [[ -z "$OLD_VER" ]]; then
    info "Installed $ADDON $NEW_VER."
elif [[ "$OLD_VER" != "$NEW_VER" ]]; then
    info "Updated $ADDON $OLD_VER -> $NEW_VER."
else
    info "$ADDON $NEW_VER is up to date."
fi
[[ $DRY -eq 1 ]] && info "(dry run: nothing was changed)"
info "Restart the game for new files, textures or sounds; /reload is enough for Lua-only changes."
