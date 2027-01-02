#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Igor Santos
# SPDX-License-Identifier: Apache-2.0
#
# update-aetop.sh <version> <SHA256SUMS> <aetop.json>
#
# Writes the version and the hash of each Nix system from the SHA256SUMS of an
# aetop release. A refused run exits 1 and leaves the file as it was. It
# refuses a version that is not X.Y.Z, an older version than the file has, and
# an archive that is missing, listed twice or without a valid hash.
set -euo pipefail

fail() { echo "::error::$*" >&2; exit 1; }

[ $# -eq 3 ] || fail "usage: update-aetop.sh <version> <SHA256SUMS> <aetop.json>"
version="$1" sums="$2" out="$3"

[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "'$version' is not X.Y.Z"
[ -s "$sums" ] || fail "$sums is missing or empty"

if [ -f "$out" ]; then
  have="$(jq -er .version "$out")" || fail "$out has no version"
  [ "$(printf '%s\n%s\n' "$have" "$version" | sort -V | tail -n 1)" = "$version" ] \
    || fail "$out is at $have, newer than $version"
fi

sri_of() {
  local name="aetop-$version-$1.tar.gz" hash
  hash="$(awk -v n="$name" '{ f = $2; sub(/^\*/, "", f) } f == n { print $1 }' "$sums")"
  [[ "$hash" =~ ^[0-9a-f]{64}$ ]] || fail "$sums needs one valid line for $name"
  printf 'sha256-%s' "$(printf '%s' "$hash" | xxd -r -p | base64)"
}

x86_64_linux="$(sri_of x86_64-unknown-linux-musl)"
aarch64_linux="$(sri_of aarch64-unknown-linux-musl)"
aarch64_darwin="$(sri_of aarch64-apple-darwin)"
x86_64_darwin="$(sri_of x86_64-apple-darwin)"

json="$(jq -n --arg v "$version" --arg xl "$x86_64_linux" --arg al "$aarch64_linux" --arg ad "$aarch64_darwin" --arg xd "$x86_64_darwin" \
  '{version: $v, hashes: {"x86_64-linux": $xl, "aarch64-linux": $al, "aarch64-darwin": $ad, "x86_64-darwin": $xd}}')"
printf '%s\n' "$json" > "$out"
