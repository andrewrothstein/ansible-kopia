#!/usr/bin/env bash
set -euo pipefail
readonly APP=kopia
readonly MIRROR=https://github.com/kopia/${APP}/releases/download

# https://github.com/kopia/kopia/releases/download/v0.14.1/checksums.txt
# https://github.com/kopia/kopia/releases/download/v0.14.1/kopia-0.14.1-linux-arm64.tar.gz

DIR=$(mktemp -d)
readonly DIR
trap 'rm -rf "$DIR"' EXIT

fetch()
{
    curl -fsSL --proto '=https' --tlsv1.2 -o "$2" "$1"
}

dl()
{
    local ver=$1
    local checksums=$2
    local os=$3
    local arch=$4
    local archive_type=${5:-tar.gz}
    local platform="${os}-${arch}"
    local file="${APP}-${ver}-${platform}.${archive_type}"
    local url="${MIRROR}/v${ver}/${file}"
    local sum
    # exact filename match: "<hash>  <file>"
    sum=$(awk -v f="$file" '$2 == f || $2 == "*" f {print $1}' "$checksums")
    if ! printf '%s' "$sum" | grep -Eqx '[0-9a-f]{64}'; then
        echo "ERROR: no valid sha256 for ${file} in ${checksums##*/} (got '${sum}')" >&2
        exit 1
    fi
    printf "    # %s\n" "$url"
    printf "    %s: sha256:%s\n" "$platform" "$sum"
}

dl_ver() {
    local ver=$1
    local mirror="${MIRROR}/v${ver}"
    local lchecksums="${DIR}/${APP}_${ver}_checksums.txt"
    fetch "${mirror}/checksums.txt" "$lchecksums"

    printf "  # %s\n" "${mirror}/checksums.txt"
    printf "  '%s':\n" "$ver"

    dl "$ver" "$lchecksums" linux arm
    dl "$ver" "$lchecksums" linux arm64
    dl "$ver" "$lchecksums" linux x64
    dl "$ver" "$lchecksums" macOS arm64
    dl "$ver" "$lchecksums" macOS x64
    dl "$ver" "$lchecksums" windows x64 zip
}

for v in "${@:-0.23.1}"; do
    dl_ver "$v"
done
