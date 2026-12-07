#!/usr/bin/env bash
set -Eeuo pipefail

if [[ $# -ne 1 ]]; then
    echo "Usage: $0 <output-archive>" >&2
    exit 2
fi

output=$(realpath -m "$1")
mkdir -p "$(dirname "$output")"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

echo "Go version: $(go version)"
echo "Downloading Go modules..."

GOMODCACHE="$work/go-mod" go mod download -modcacherw

if [[ ! -d "$work/go-mod" ]]; then
    echo "Module cache was not generated" >&2
    exit 1
fi

echo "Creating dependency archive..."

XZ_OPT="-T1 -9e" tar \
    --sort=name \
    --mtime='@0' \
    --owner=0 \
    --group=0 \
    --numeric-owner \
    -cJf "$output" \
    -C "$work" go-mod

listing="$work/archive-list.txt"
tar -tJf "$output" > "$listing"

if ! grep -q '^go-mod/' "$listing"; then
    echo "Archive verification failed" >&2
    exit 1
fi

echo "Archive created successfully:"
ls -lh "$output"
sha256sum "$output"
