#!/bin/bash
# Print the OFED version of the source archive published for a DOCA release,
# e.g. DOCA 3.6.1 -> 3.6.1-016000.
#
# Required env vars (one of):
#   D_DOCA_VERSION        e.g. 3.6.1
#   DOCA_SOURCES_URL      override the default public DOCA SOURCES URL
# Optional:
#   D_DOCA_URL_VERSION    version used in the URL path (defaults to D_DOCA_VERSION)
#   D_OFED_SRC_TYPE       archive flavour prefix, e.g. "debian-"
#   D_OFED_SRC_ARCHIVE    explicit archive name; the version is taken from it
set -uo pipefail

SOURCES_URL="${DOCA_SOURCES_URL:-https://linux.mellanox.com/public/repo/doca/${D_DOCA_URL_VERSION:-${D_DOCA_VERSION:?D_DOCA_VERSION is required}}/SOURCES}"

# Keep in sync with containerfile/driver-source/source/05-builder-stage.j2
ARCHIVE_NAMES='MLNX_OFED_SRC|DOCA_BASE_SRC|OFED-internal'

# Archive names on stdin -> newest version on stdout, fails if there is none.
# The version must start with a digit so other flavours are not matched.
extract_version() {
  grep -oE "($ARCHIVE_NAMES)-${D_OFED_SRC_TYPE:-}[0-9][0-9A-Za-z._-]*\.(tgz|tar\.gz)" |
    sed -E "s/^($ARCHIVE_NAMES)-${D_OFED_SRC_TYPE:-}//; s/\.(tgz|tar\.gz)$//" |
    sort -uV | tail -n1 | grep .
}

if [ -n "${D_OFED_SRC_ARCHIVE:-}" ]; then
  echo "$D_OFED_SRC_ARCHIVE" | extract_version && exit 0
else
  for dir in mlnx_ofed MLNX_OFED; do
    curl -fsSL --retry 3 --connect-timeout 10 --max-time 60 "$SOURCES_URL/$dir/" |
      extract_version && exit 0
  done
fi

echo "could not determine the OFED version from ${D_OFED_SRC_ARCHIVE:-$SOURCES_URL}" >&2
exit 1
