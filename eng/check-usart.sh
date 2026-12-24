#!/bin/bash
# The USART gate (docs/drivers.md): the samples/usart echo, built for an
# STM32L476, on Renode's model of one, with bytes fed to USART2 and what it
# sends compared.
set -e
cd "$(dirname "$0")/.."
ROOT=$(pwd)
CORE=$(cd "${CORE:-$ROOT/../core}" 2>/dev/null && pwd) || { echo "set CORE=<minuteos/core checkout>" >&2; exit 1; }
RENODE=$(command -v "${RENODE:-renode}") || { echo "set RENODE=<the portable renode>" >&2; exit 1; }

dotnet build "$CORE/src/MinuteOS.Cli" -v q --nologo >/dev/null || { echo "mn build failed" >&2; exit 1; }
MN=$(find "$CORE/src/MinuteOS.Cli/bin" -name mn.dll 2>/dev/null | head -1)
[ -n "$MN" ] || { echo "the mn build produced no mn.dll" >&2; exit 1; }

build_and_echo() {
  local label="$1" targets="$2" nm="$3"
  local prj img at out overruns
  prj=$(mktemp -d)
  mkdir -p "$prj/src"; cp "$ROOT"/samples/usart/*.cs "$prj/src/"
  cat > "$prj/minuteos.yaml" <<YAML
name: usart
packages: [pal]
sources: { core: "$CORE", pal: "$ROOT" }
components: [kernel, io, stm32-usart]
configurations:
  renode:
    targets: [$targets]
    config: Release
YAML
  dotnet "$MN" build -c renode -p "$prj" > "$prj/build.log" 2>&1 || { tail -30 "$prj/build.log" >&2; exit 1; }
  img="$prj/out/renode/usart.elf"
  at=$("$nm" -C "$img" | grep ' Program::overruns$' | cut -d' ' -f1)
  [ -n "$at" ] || { echo "FAIL $label: no Program::overruns in $img" >&2; exit 1; }
  {
    echo 'mach create "l476"'
    echo "machine LoadPlatformDescription @$ROOT/targets/renode-stm32l476/platform.repl"
    echo "sysbus LoadELF @$img"
    echo "sysbus.usart2 CreateFileBackend @$prj/tx.bin true"
    echo 'emulation RunFor "0.005"'
    # 320 bytes, 13 every 2 ms, so that transfers end inside a pipe's segment and straddle its end: all come back
    for ((i = 0; i < 320; i++)); do
      echo "sysbus.usart2 WriteChar $((i % 251))"
      printf "\\x$(printf %02x $((i % 251)))" >> "$prj/expected.bin"
      (( i % 13 == 12 )) && echo 'emulation RunFor "0.002"'
    done
    echo 'emulation RunFor "0.02"'
    # 40 at once, which the model queues: the driver's ring holds 32 before a task runs
    for ((i = 0; i < 40; i++)); do
      echo "sysbus.usart2 WriteChar $((200 + i))"
      (( i < 32 )) && printf "\\x$(printf %02x $((200 + i)))" >> "$prj/expected.bin"
    done
    echo 'emulation RunFor "0.05"'
    echo "sysbus ReadDoubleWord 0x$at"
    echo quit
  } > "$prj/usart.resc"
  out=$(timeout 300 "$RENODE" --disable-xwt --console --plain -e "include @$prj/usart.resc" 2>&1 | tr -d '\r')
  overruns=$(echo "$out" | grep -x '0x[0-9A-Fa-f]\{8\}' | tail -1)
  if cmp -s "$prj/tx.bin" "$prj/expected.bin" && [ "$overruns" = 0x00000008 ]; then
    echo "OK   $label USART echo on Renode: 352 bytes back in order, 8 ring-full drops counted"
    rm -rf "$prj"
  else
    echo "$out" | tail -20 >&2
    echo "FAIL $label USART echo: overruns='$overruns', sent $(stat -c %s "$prj/tx.bin" 2>/dev/null) bytes of $(stat -c %s "$prj/expected.bin") (left in $prj)" >&2
    exit 1
  fi
}

RAN=0
if command -v arm-none-eabi-g++ >/dev/null; then build_and_echo gcc "renode-stm32l476" arm-none-eabi-nm; RAN=1; fi
if command -v clang++ >/dev/null && command -v ld.lld >/dev/null && command -v llvm-nm >/dev/null; then build_and_echo clang "renode-stm32l476, clang" llvm-nm; RAN=1; fi
[ "$RAN" = 1 ] || { echo "no cortex-m compiler: need arm-none-eabi-g++, or clang++ with ld.lld and llvm-nm" >&2; exit 1; }
