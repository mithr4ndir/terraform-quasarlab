#!/usr/bin/env bash
# Validate every stack that has a state, with exactly the providers in its lock
# file. Needs no credentials and does not touch any state.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

TF_PLUGIN_CACHE_DIR="$(mktemp -d)"
TF_DATA_DIR="$(mktemp -d)"
export TF_PLUGIN_CACHE_DIR TF_DATA_DIR
trap 'rm -rf "$TF_PLUGIN_CACHE_DIR" "$TF_DATA_DIR"' EXIT

failed=0
for backend in proxmox/*/backend.tf; do
    stack="$(dirname "$backend")"
    rm -rf "${TF_DATA_DIR:?}"/*
    if terraform -chdir="$stack" init -backend=false -input=false -lockfile=readonly -no-color > /dev/null \
        && terraform -chdir="$stack" validate -no-color > /dev/null; then
        echo "ok      $stack"
    else
        echo "FAILED  $stack"
        failed=1
    fi
done
exit "$failed"
