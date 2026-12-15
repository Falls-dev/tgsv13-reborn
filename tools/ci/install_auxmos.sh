#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source "$repo_dir/dependencies.sh"

destination="${1:-$HOME/.byond/bin}"
mkdir -p "$destination"
download="$(mktemp "$destination/.libauxmos.XXXXXX")"
trap 'rm -f -- "$download"' EXIT

url="https://github.com/$AUXMOS_REPO/releases/download/$AUXMOS_VERSION/libauxmos.so"
curl --fail --silent --show-error --location "$url" --output "$download"
echo "$AUXMOS_LINUX_SHA256  $download" | sha256sum --check
chmod 755 "$download"
mv -f -- "$download" "$destination/libauxmos.so"
