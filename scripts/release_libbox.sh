#!/usr/bin/env bash
#
# Prepares (and optionally publishes) the COMBINED libbox release: both cores
# (sing-box and sing-box-lx) under ONE GitHub release whose tag follows the plugin
# version: libbox-for-<plugin version from pubspec.yaml>.
#
# Usage:
#   scripts/release_libbox.sh                    # update versions/checksums in the repo
#   scripts/release_libbox.sh --publish          # ... and create the GitHub release
#   scripts/release_libbox.sh --publish --force  # ... replacing different assets
#
# Expects the four archives produced by scripts/build_libbox.sh (both cores):
#   build/libbox/libbox.aar, build/libbox/Libbox.xcframework.zip,
#   build/libbox-lx/libbox-lx.aar, build/libbox-lx/Libbox-lx.xcframework.zip.
# Updates:
#   - LIBBOX_VERSION, LIBBOX_LX_VERSION
#   - android/libbox.properties (version/sha256, lx.version/lx.sha256, both
#     baseUrl/lx.baseUrl pointing at the combined tag, fileName/lx.fileName)
#   - ios/sing_box/Package.swift (libboxVersion/libboxChecksum,
#     libboxLxVersion/libboxLxChecksum, libboxReleaseTag)
# The CocoaPods specs read the values from Package.swift.
#
# Publishing requires the GitHub CLI (`gh auth login`) with write access to
# the repository. Publish the very files whose checksums are committed: every
# released plugin version pins them, so an existing release is never
# overwritten with different files unless `--force` is given (which breaks
# the plugin versions pinning the old checksums - bump a libbox version
# instead; the combined tag follows the plugin version).

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO="${REPO:-QUSAD-prod/sing_box}"
PUBLISH=0
FORCE=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --publish) PUBLISH=1 ;;
    --force) FORCE=1 ;;
    -h|--help) sed -n '2,29p' "$0"; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; exit 2 ;;
  esac
  shift
done

die() { printf '\033[1;31mError: %s\033[0m\n' "$*" >&2; exit 1; }
log() { printf '\033[1;32m==> %s\033[0m\n' "$*"; }

VERSION="$(tr -d '[:space:]' < "$ROOT_DIR/LIBBOX_VERSION")"
LX_VERSION="$(tr -d '[:space:]' < "$ROOT_DIR/LIBBOX_LX_VERSION")"
[[ "$LX_VERSION" == *-lx.* ]] || die "LIBBOX_LX_VERSION must look like <version>-lx.<n>: $LX_VERSION"
# One combined release per plugin version (the tag the maintainer publishes).
PLUGIN_VERSION="$(sed -n -E 's/^version: *([^ ]+).*/\1/p' "$ROOT_DIR/pubspec.yaml")"
TAG="libbox-for-$PLUGIN_VERSION"
DOWNLOAD_BASE="https://github.com/$REPO/releases/download"

AAR="$ROOT_DIR/build/libbox/libbox.aar"
ZIP="$ROOT_DIR/build/libbox/Libbox.xcframework.zip"
LX_AAR="$ROOT_DIR/build/libbox-lx/libbox-lx.aar"
LX_ZIP="$ROOT_DIR/build/libbox-lx/Libbox-lx.xcframework.zip"
for asset in "$AAR" "$ZIP" "$LX_AAR" "$LX_ZIP"; do
  [[ -f "$asset" ]] || die "$asset not found, run scripts/build_libbox.sh for both cores first"
done

# Complete corresponding source of both cores (GPL-3.0): the exact tags the
# binaries were built from, lx including its replaced submodules. Reuse the
# build script's checkouts when present, otherwise fetch them.
STD_SRC="$ROOT_DIR/build/libbox/src/sing-box-$VERSION"
LX_SRC="$ROOT_DIR/build/libbox-lx/src/sing-box-$LX_VERSION"
fetch_sources() {
  local dir="$1" repo="$2" ver="$3" submods="$4"
  if [[ ! -d "$dir/.git" ]]; then
    log "Fetching sources v$ver"
    git clone --quiet --depth 1 --branch "v$ver" "$repo" "$dir"
    [[ -n "$submods" ]] && git -C "$dir" submodule update --init --quiet $submods
  fi
}
fetch_sources "$STD_SRC" "https://github.com/SagerNet/sing-box.git" "$VERSION" ""
fetch_sources "$LX_SRC" "https://github.com/Leadaxe/sing-box-lx.git" "$LX_VERSION" \
  "submodules/wireguard-go submodules/sing-tun submodules/gvisor submodules/utls"
STD_SRC_ARCHIVE="$ROOT_DIR/build/libbox/sing-box-$VERSION-src.tar.gz"
LX_SRC_ARCHIVE="$ROOT_DIR/build/libbox-lx/sing-box-lx-$LX_VERSION-src.tar.gz"
tar --exclude='.git' -czf "$STD_SRC_ARCHIVE" -C "$(dirname "$STD_SRC")" "$(basename "$STD_SRC")"
tar --exclude='.git' -czf "$LX_SRC_ARCHIVE" -C "$(dirname "$LX_SRC")" "$(basename "$LX_SRC")"

sha() { shasum -a 256 "$1" | cut -d' ' -f1; }
AAR_SHA="$(sha "$AAR")"
ZIP_SHA="$(sha "$ZIP")"
LX_AAR_SHA="$(sha "$LX_AAR")"
LX_ZIP_SHA="$(sha "$LX_ZIP")"
log "libbox $VERSION + sing-box-lx $LX_VERSION -> $TAG"
log "  libbox.aar                $AAR_SHA"
log "  Libbox.xcframework.zip    $ZIP_SHA"
log "  libbox-lx.aar             $LX_AAR_SHA"
log "  Libbox-lx.xcframework.zip $LX_ZIP_SHA"

echo "$VERSION" > "$ROOT_DIR/LIBBOX_VERSION"
echo "$LX_VERSION" > "$ROOT_DIR/LIBBOX_LX_VERSION"

PROPS="$ROOT_DIR/android/libbox.properties"
sed -i.bak -E \
  -e "s|^version=.*|version=$VERSION|" \
  -e "s|^sha256=.*|sha256=$AAR_SHA|" \
  -e "s|^baseUrl=.*|baseUrl=$DOWNLOAD_BASE/$TAG|" \
  -e "s|^fileName=.*|fileName=libbox.aar|" \
  -e "s|^lx\.version=.*|lx.version=$LX_VERSION|" \
  -e "s|^lx\.sha256=.*|lx.sha256=$LX_AAR_SHA|" \
  -e "s|^lx\.baseUrl=.*|lx.baseUrl=$DOWNLOAD_BASE/$TAG|" \
  -e "s|^lx\.fileName=.*|lx.fileName=libbox-lx.aar|" \
  "$PROPS"
rm -f "$PROPS.bak"

PACKAGE="$ROOT_DIR/ios/sing_box/Package.swift"
sed -i.bak -E \
  -e "s/(let libboxVersion = \")[^\"]*\"/\1$VERSION\"/" \
  -e "s/(let libboxChecksum = \")[^\"]*\"/\1$ZIP_SHA\"/" \
  -e "s/(let libboxLxVersion = \")[^\"]*\"/\1$LX_VERSION\"/" \
  -e "s/(let libboxLxChecksum = \")[^\"]*\"/\1$LX_ZIP_SHA\"/" \
  -e "s/(let libboxReleaseTag = \")[^\"]*\"/\1$TAG\"/" \
  "$PACKAGE"
rm -f "$PACKAGE.bak"
for let in \
  "libboxVersion = \"$VERSION\"" \
  "libboxChecksum = \"$ZIP_SHA\"" \
  "libboxLxVersion = \"$LX_VERSION\"" \
  "libboxLxChecksum = \"$LX_ZIP_SHA\"" \
  "libboxReleaseTag = \"$TAG\""; do
  grep -q "let $let" "$PACKAGE" || die "could not update $let in $PACKAGE"
done
log "Updated LIBBOX_VERSION, LIBBOX_LX_VERSION, android/libbox.properties and ios/sing_box/Package.swift"

if [[ $PUBLISH -eq 0 ]]; then
  log "Dry run done. Re-run with --publish to upload the assets to $REPO@$TAG."
  exit 0
fi

command -v gh >/dev/null || die "GitHub CLI (gh) is not installed"
NOTES="sing-box $VERSION and sing-box-lx $LX_VERSION native libraries for the sing_box Flutter plugin (one release, both cores).

| File | SHA-256 |
| --- | --- |
| libbox.aar | \`$AAR_SHA\` |
| Libbox.xcframework.zip | \`$ZIP_SHA\` |
| libbox-lx.aar | \`$LX_AAR_SHA\` |
| Libbox-lx.xcframework.zip | \`$LX_ZIP_SHA\` |

Built with scripts/build_libbox.sh from
https://github.com/SagerNet/sing-box/tree/v$VERSION and
https://github.com/Leadaxe/sing-box-lx/tree/v$LX_VERSION (GPL-3.0-or-later).
The complete corresponding source of each core is attached as
sing-box-$VERSION-src.tar.gz and sing-box-lx-$LX_VERSION-src.tar.gz (lx includes
its submodules)."

ASSETS=("$AAR" "$ZIP" "$LX_AAR" "$LX_ZIP" "$STD_SRC_ARCHIVE" "$LX_SRC_ARCHIVE")
if gh release view "$TAG" --repo "$REPO" >/dev/null 2>&1; then
  PUBLISHED="$(mktemp -d)"
  trap 'rm -rf "$PUBLISHED"' EXIT
  gh release download "$TAG" --repo "$REPO" --dir "$PUBLISHED" \
    --pattern libbox.aar --pattern Libbox.xcframework.zip \
    --pattern libbox-lx.aar --pattern Libbox-lx.xcframework.zip \
    --pattern '*-src.tar.gz' 2>/dev/null || true
  UPLOAD=()
  for asset in "${ASSETS[@]}"; do
    name="$(basename "$asset")"
    new_sha="$(sha "$asset")"
    old_sha=missing
    [[ -f "$PUBLISHED/$name" ]] && old_sha="$(sha "$PUBLISHED/$name")"
    [[ "$old_sha" == "$new_sha" ]] && continue
    if [[ "$old_sha" != missing && $FORCE -eq 0 ]]; then
      die "release $TAG already has a different $name ($old_sha).
Published plugin versions pin that checksum; replacing the file breaks them.
Publish the matching file, bump a libbox version, or pass --force."
    fi
    UPLOAD+=("$asset")
  done
  if [[ ${#UPLOAD[@]} -eq 0 ]]; then
    log "Release $TAG already has these exact files, nothing to upload"
    exit 0
  fi
  log "Release $TAG exists, uploading: ${UPLOAD[*]##*/}"
  gh release upload "$TAG" "${UPLOAD[@]}" --repo "$REPO" --clobber
else
  log "Creating release $TAG"
  gh release create "$TAG" "${ASSETS[@]}" --repo "$REPO" \
    --title "libbox $VERSION + sing-box-lx $LX_VERSION" --notes "$NOTES"
fi
log "Published https://github.com/$REPO/releases/tag/$TAG"
