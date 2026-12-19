#!/usr/bin/env bash
#
# tools/make-release.sh
#
# Build the three files a release of blue9-remaster consists of, in dist/:
#
#   blue9-remaster-<version>.tar.gz   blue9-remaster.sh, resources/, README.md,
#                                     docs/
#   SHA256SUMS                        checksum of that archive
#   VERSION                           the version number, nothing else
#
# "blue9-remaster update" on a user's machine reads VERSION from the newest
# release, then downloads the archive and SHA256SUMS from the tag
# v<version>. All three must therefore be uploaded to every release, under
# exactly these names, and the tag must be "v" plus the version.
#
# Releasing a fix:
#   1. Set RELEASE_REPO in blue9-remaster.sh once, to "owner/name".
#   2. Raise VERSION in blue9-remaster.sh and commit.
#   3. Run this script.
#   4. Publish with the command it prints at the end.
#
# The archive is built reproducibly: the same commit gives the same bytes and
# so the same checksum, no matter who builds it or when.

set -euo pipefail

ROOT="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"
SCRIPT="${ROOT}/blue9-remaster.sh"
DIST="${ROOT}/dist"

log()  { printf '[INFO] %s\n' "$*"; }
warn() { printf '[WARN] %s\n' "$*" >&2; }
die()  { printf '[NG] %s\n' "$*" >&2; exit 1; }

[ -f "$SCRIPT" ] || die "blue9-remaster.sh not found in ${ROOT}"
[ -d "${ROOT}/resources" ] || die "resources/ not found in ${ROOT}"

version=$(sed -n 's/^VERSION="\(.*\)"$/\1/p' "$SCRIPT")
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || \
    die "VERSION in blue9-remaster.sh must look like 1.2.3, found '${version}'"

repo=$(sed -n 's/^RELEASE_REPO="\(.*\)"$/\1/p' "$SCRIPT")
if [ -z "$repo" ]; then
    warn "RELEASE_REPO is empty in blue9-remaster.sh."
    warn "Copies of this release will not be able to find later releases."
fi

bash -n "$SCRIPT" || die "blue9-remaster.sh has a syntax error"

# File times inside the archive: SOURCE_DATE_EPOCH if the caller set it, the
# time of the last commit inside a git checkout, the current time otherwise.
if [ -n "${SOURCE_DATE_EPOCH:-}" ]; then
    epoch="$SOURCE_DATE_EPOCH"
elif epoch=$(git -C "$ROOT" log -1 --format=%ct 2>/dev/null) && [ -n "$epoch" ]; then
    if [ -n "$(git -C "$ROOT" status --porcelain 2>/dev/null)" ]; then
        warn "There are uncommitted changes. The archive will contain them."
    fi
else
    epoch=$(date +%s)
    warn "Not a git checkout, using the current time for the files in the archive."
fi

name="blue9-remaster-${version}"
archive="${name}.tar.gz"
stage=$(mktemp -d /tmp/blue9-remaster-release.XXXXXX)
trap 'rm -rf "$stage"' EXIT

log "Staging ${name}"
mkdir -p "${stage}/${name}"
install -m 0755 "$SCRIPT" "${stage}/${name}/blue9-remaster.sh"
cp -R "${ROOT}/resources" "${stage}/${name}/resources"
find "${stage}/${name}" -name '__pycache__' -type d -prune -exec rm -rf {} +
for extra in README.md LICENSE; do
    if [ -f "${ROOT}/${extra}" ]; then
        install -m 0644 "${ROOT}/${extra}" "${stage}/${name}/${extra}"
    fi
done
# The screenshot that README.md shows.
if [ -d "${ROOT}/docs" ]; then
    cp -R "${ROOT}/docs" "${stage}/${name}/docs"
fi
chmod -R u=rwX,go=rX "${stage}/${name}"
chmod 0755 "${stage}/${name}/blue9-remaster.sh" \
    "${stage}/${name}/resources/bin/blue9-remaster-strip-toggle" \
    "${stage}/${name}/resources/bin/blue9-remaster-menu-left" \
    "${stage}/${name}/resources/bin/blue9-remaster-desktop-menu"

rm -rf "$DIST"
mkdir -p "$DIST"

log "Writing ${archive}"
tar --sort=name --owner=0 --group=0 --numeric-owner --mtime="@${epoch}" \
    -C "$stage" -cf - "$name" | gzip -n -9 >"${DIST}/${archive}"

( cd "$DIST" && sha256sum "$archive" >SHA256SUMS )
printf '%s\n' "$version" >"${DIST}/VERSION"

log "[OK] Release files are in ${DIST}:"
( cd "$DIST" && ls -l )
echo
echo "Publish them, tag v${version}:"
echo
echo "    git tag v${version}"
echo "    git push origin v${version}"
echo "    gh release create v${version} \\"
echo "        dist/${archive} dist/SHA256SUMS dist/VERSION \\"
echo "        --title \"v${version}\" --notes \"What changed in this release\""
