#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Igor Santos
# SPDX-License-Identifier: Apache-2.0
#
# Offline tests for update-aetop.sh. No network, no Nix.
set -euo pipefail

script="$(cd "$(dirname "$0")" && pwd)/update-aetop.sh"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
sums="$work/SHA256SUMS" out="$work/aetop.json"

fail() { echo "FAIL $*" >&2; exit 1; }

# 64 zeros, ones and twos in hex, and their known SRI forms.
hex() { printf "%064d" 0 | tr 0 "$1"; }
write_sums() {
  cat > "$sums" <<S
$(hex 0)  aetop-1.2.3-x86_64-unknown-linux-musl.tar.gz
$(hex 1) *aetop-1.2.3-aarch64-unknown-linux-musl.tar.gz
$(hex 2)  aetop-1.2.3-aarch64-apple-darwin.tar.gz
$(hex 3)  other-1.2.3.tar.gz
S
}

refuses() {
  local why="$1" before after
  shift
  before="$(cat "$out")"
  if "$script" "$@" "$sums" "$out" 2>/dev/null; then fail "accepted $why"; fi
  after="$(cat "$out")"
  [ "$before" = "$after" ] || fail "changed the file on $why"
  echo "ok refuses $why"
}

write_sums
"$script" 1.2.3 "$sums" "$out"
[ "$(jq -r .version "$out")" = 1.2.3 ] || fail "wrong version"
[ "$(jq -r '.hashes["x86_64-linux"]' "$out")" = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=" ] || fail "wrong x86_64-linux hash"
[ "$(jq -r '.hashes["aarch64-linux"]' "$out")" = "sha256-ERERERERERERERERERERERERERERERERERERERERERE=" ] || fail "wrong aarch64-linux hash"
[ "$(jq -r '.hashes["aarch64-darwin"]' "$out")" = "sha256-IiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiI=" ] || fail "wrong aarch64-darwin hash"
echo "ok writes the version and three hashes"

refuses "a bad version" 1.2
refuses "an older version" 1.2.2
refuses "a release with other archives" 1.3.0
sed -i.bak '/apple-darwin/d' "$sums"
refuses "a missing archive" 1.2.3
write_sums; echo "$(hex 4)  aetop-1.2.3-aarch64-apple-darwin.tar.gz" >> "$sums"
refuses "an archive listed twice" 1.2.3
write_sums; sed -i.bak 's/^2*/xyz/' "$sums"
refuses "a bad hash" 1.2.3
: > "$sums"
refuses "an empty file" 1.2.3
