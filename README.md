# pal — platform support for minuteOS 2

What makes the [minuteOS 2](https://github.com/minuteos/core) kernel run
somewhere: a target's memory and toolchain settings, its register blocks,
and the drivers over them. `core` keeps the kernel, the pipe and the
architecture; what knows a vendor or a part is to live here (`core`'s
emulation platform and its QEMU machine have yet to move).

A project uses it as a package (`core`, `docs/driver/packages.md`); the
repository is private, so fetching it needs git credentials for it:

```yaml
packages: [pal]
sources: { pal: github:minuteos/pal }
```

| Path | |
|---|---|
| `hw/` | the register layer's tools: `generate.sh` fetches the pinned SVDs and runs `gen` over them (`docs/hw.md`) |
| `components/hw-<family>/` | a family's generated register blocks |
| `components/<driver>/` | drivers over them (`docs/drivers.md`) |
| `targets/` | families and machines, on `core`'s architecture targets |
| `samples/`, `eng/` | what the gates build and run |

## Verifying

Needs a checkout of `core`, .NET SDK 10, `curl`, `sha256sum`, a Cortex-M
toolchain (`arm-none-eabi-g++`, or `clang++` with `ld.lld` and
`llvm-nm`) and the portable Renode.

```sh
hw/generate.sh && [ -z "$(git status --porcelain components)" ]
CORE=../core RENODE=<renode> eng/check-usart.sh
```

The first holds the checked-in blocks to what the pinned SVDs give; the
second runs the USART echo on Renode with every installed toolchain.
