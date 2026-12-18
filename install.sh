#!/bin/sh
# Incubator installer for macOS and Linux/WSL.
#   curl -fsSL https://raw.githubusercontent.com/VinceVibeCoding/incubator-app/main/install.sh | sh
# macOS: puts Incubator.app in ~/Applications.  Linux/WSL: installs the `incubator` command with uv or pipx.
# Everything is checked against the SHA-256 published next to each download before anything is installed.
set -eu

REPO="${INCUBATOR_RELEASES_REPO:-VinceVibeCoding/incubator-app}"
API="${INCUBATOR_API:-https://api.github.com}"
OS="${INCUBATOR_INSTALL_OS:-$(uname -s)}"
DRY="${INCUBATOR_DRY_RUN:-}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

say() { printf '%s\n' "$*"; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || die "$1 is required but not installed"; }

need curl
case "$OS" in
  Darwin) PATTERN='Incubator-mac\.zip$' ;;
  Linux)  PATTERN='\.whl$' ;;
  *) die "unsupported system: $OS (Windows: use install.ps1 in PowerShell)" ;;
esac

say "Looking up the latest Incubator release..."
RELEASE="$(curl -fsSL -H 'Accept: application/vnd.github+json' "$API/repos/$REPO/releases/latest")" \
  || die "could not reach the releases page for $REPO (is there a release yet?)"
URLS="$(printf '%s' "$RELEASE" | grep -o '"browser_download_url": *"[^"]*"' | cut -d'"' -f4)"
ASSET="$(printf '%s\n' "$URLS" | grep -E "$PATTERN" | head -n 1 || true)"
[ -n "$ASSET" ] || die "this release has no download for your system"
SUM_URL="$ASSET.sha256"
printf '%s\n' "$URLS" | grep -qxF "$SUM_URL" || die "the release has no checksum for $(basename "$ASSET"): refusing to install"

FILE="$TMP/$(basename "$ASSET")"
say "Downloading $(basename "$ASSET")..."
curl -fsSL -o "$FILE" "$ASSET" || die "download failed"
WANT="$(curl -fsSL "$SUM_URL" | awk '{print $1}' | head -n 1)"
if command -v sha256sum >/dev/null 2>&1; then GOT="$(sha256sum "$FILE" | awk '{print $1}')"
else GOT="$(shasum -a 256 "$FILE" | awk '{print $1}')"; fi
[ -n "$WANT" ] && [ "$WANT" = "$GOT" ] || die "checksum mismatch: the download is damaged or was tampered with. Nothing was installed."
say "Checksum OK."

if [ "$OS" = "Darwin" ]; then
  need unzip
  DEST="${INCUBATOR_APP_DIR:-$HOME/Applications}"
  [ -n "$DRY" ] && { say "dry run: would unzip into $DEST"; exit 0; }
  mkdir -p "$DEST"
  rm -rf "$DEST/Incubator.app"
  unzip -q "$FILE" -d "$DEST"
  # not code-signed yet: a file fetched by curl is not quarantined, but clear the flag in case it is
  xattr -dr com.apple.quarantine "$DEST/Incubator.app" 2>/dev/null || true
  say "Installed $DEST/Incubator.app. Open it from Finder, or run:  open \"$DEST/Incubator.app\""
else
  if command -v uv >/dev/null 2>&1; then CMD="uv tool install --force --python 3.12"
  elif command -v pipx >/dev/null 2>&1; then CMD="pipx install --force"
  else die "install uv first (https://docs.astral.sh/uv/) or pipx, then run this again"; fi
  [ -n "$DRY" ] && { say "dry run: would run: $CMD $FILE"; exit 0; }
  # shellcheck disable=SC2086
  $CMD "$FILE"
  say "Installed. Run:  incubator"
  if grep -qi microsoft /proc/version 2>/dev/null; then
    say "You are in WSL: for the app window, install the Windows app from PowerShell (see the README)."
  fi
fi
