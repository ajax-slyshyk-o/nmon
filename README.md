# nmon

This repository is a copy of the nmon for Linux sources published at
<https://nmon.sourceforge.io/pmwiki.php>, with a CMake build added for
convenient native builds and cross-compiling with `zig cc`.

The original files (`nmon16t.c`, `Makefile`, `nmon16t_README.*`,
`nmon16t_linux_help.*`, ...) are unchanged. See `nmon16t_README.txt` and
`nmon16t_linux_help.txt` for nmon usage. The PDF and PNG files are stored in Git LFS.

## Requirements

- CMake >= 3.21 and Ninja
- Native build: a C compiler and the ncurses development package
  (`libncurses-dev` on Debian/Ubuntu, `ncurses-devel` on RHEL/Fedora)
- Cross build: [Zig](https://ziglang.org/download/), plus `make`, a host `cc`
  and network access (ncurses is downloaded and built for the target)

## Native build

```sh
cmake --preset native
cmake --build --preset native
```

The binary is `build/native/nmon_<HW>_<OS><version>_16t`, for example
`nmon_X86_Ubuntu24_16t`. This matches the name the original Makefile produces.

Variants (the old `make mainframe` and `make gpu`):

```sh
cmake --preset native-mainframe && cmake --build --preset native-mainframe
cmake --preset native-gpu       && cmake --build --preset native-gpu   # needs libnvidia-ml
```

For the GPU build, set `-DNMON_NVML_LIBRARY=/path/to/libnvidia-ml.so` if it is not
at `/usr/lib64/libnvidia-ml.so`.

## Cross-compiling (zig cc)

| Preset        | Target                     |
|---------------|----------------------------|
| `linux-x64`   | x86_64, glibc >= 2.28      |
| `linux-arm64` | aarch64, glibc >= 2.28     |
| `linux-arm`   | armv7 hard-float, glibc >= 2.28 |
| `linux-arm-min` | same as `linux-arm`, smallest binary (see below) |

```sh
cmake --preset linux-arm64
cmake --build --preset linux-arm64
```

The binary is `build/<preset>/nmon_<HW>_<preset>_16t`, for example
`nmon_ARM_linux-arm64_16t`. ncurses is linked statically.

`linux-arm-min` sets `-DNMON_MIN_SIZE=ON`: `-Os`, section GC, stripped, no debug info, and a
trimmed static ncurses (fewer built-in terminfo fallbacks, no trace/leak code). The result is
about 250 KB, against about 2.2 MB for `linux-arm`. It still needs terminfo files on the
device for terminals other than `linux`, `vt100` and `xterm`. `NMON_MIN_SIZE` works with any
preset.

Zig is looked up in this order: `-DZIG_BIN=<path>` or `$ZIG_BIN` (a zig binary or a
directory), `~/bin/zig*`, then `PATH`. The newest version found is used.

Options:

- `-DNCURSES_ROOT=<prefix>` uses a prebuilt target ncurses (`include/`, `lib/libncurses.a`)
  instead of building one.
- `-DNMON_NCURSES_VERSION=<ver>` and `-DNMON_NCURSES_URL=<url>` change the bundled ncurses.

musl targets are not supported because `nmon16t.c` needs `<fstab.h>`, which musl does not provide.

## Install

```sh
cmake --install build/<preset>
```

This installs to `build/install/bin` (override with `--prefix`).
