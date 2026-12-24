#!/bin/bash
# Regenerates components/hw-* from the vendors' SVD files (docs/hw.md).
set -euo pipefail
cache=${SVD_CACHE:-${XDG_CACHE_HOME:-$HOME/.cache}/minuteos/svd}
mkdir -p "$cache"
cache=$(cd "$cache" && pwd)
cd "$(dirname "$0")/.."

# what a block's line below no longer names must not stay behind
rm -f components/hw-*/*.g.cs

blocks() {   # component url sha256 peripheral...
  local out="components/$1" url="$2" sum="$3" file="$cache/$3/${2##*/}"
  shift 3
  mkdir -p "${file%/*}"
  echo "$sum  $file" | sha256sum -c --status 2>/dev/null || curl -sSL --fail -o "$file" "$url"
  echo "$sum  $file" | sha256sum -c --status || { echo "error: $url is not the file its blocks were generated from" >&2; exit 1; }
  dotnet run --project hw/gen -- "$file" "$out" "$@"
}

blocks hw-stm32l4 \
  https://raw.githubusercontent.com/cmsis-svd/cmsis-svd-data/c65f8551e57c770344d229dcaa0bf838fa29aff4/data/STMicro/STM32L4x6.svd \
  0af45ef6d1f9d8a72f945b0c72dd92f89135e9aab66182226b5fc127f4fcb750 \
  USART1
