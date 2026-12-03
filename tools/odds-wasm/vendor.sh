#!/usr/bin/env bash
# Refreshes upstream/ — the GPLv2 source golaberto-odds.wasm is built from —
# from galo2099/golaberto at UPSTREAM_REV with odds-wasm.patch applied.
set -euo pipefail

UPSTREAM=https://github.com/galo2099/golaberto
UPSTREAM_REV=5238aef2c64444ffa044a5c3df04d06c0e2b9372

here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

git init -q "$work/src"
git -C "$work/src" fetch -q --depth 1 "$UPSTREAM" "$UPSTREAM_REV"
git -C "$work/src" -c advice.detachedHead=false checkout -q FETCH_HEAD
git -C "$work/src" apply "$here/odds-wasm.patch"

out="$work/upstream"
mkdir -p "$out/odds-rust"
cp "$work/src/COPYING" "$out/"
cp -R "$work/src/odds-rust/"{Cargo.toml,Cargo.lock,README.md,src,tests,examples,third_party,core,proposals,player-ratings} "$out/odds-rust/"
(
  cd "$work/src"
  for fixture in \
    experiments/rare_positions/reference/2026-09-30-hundredfold/inputs/*.json \
    experiments/rare_positions/reference/2026-10-04-two-results/inputs/group-16498-two-results.json \
    experiments/rare_positions/2026-10-01-shared-constraints/synthetic-shared-collapse.json \
    experiments/rare_positions/results/2026-09-30-palmeiras-15-goal-witness.json; do
    mkdir -p "$out/$(dirname "$fixture")"
    cp "$fixture" "$out/$fixture"
  done
)

rm -rf "$here/upstream"
mv "$out" "$here/upstream"
