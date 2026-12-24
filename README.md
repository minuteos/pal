# pal — platform support for minuteOS 2

What makes the [minuteOS 2](https://github.com/minuteos/core) kernel run
somewhere: a target's memory and toolchain settings, its register blocks,
and the drivers over them. `core` keeps the kernel, the pipe and the
architecture; everything that knows a vendor or a part lives here.

A project uses it as a package (`core`, `docs/driver/packages.md`):

```yaml
packages: [pal]
sources: { pal: github:minuteos/pal }
```
