# friam-2025-07-25

This repository contains old demo code shown and used in
[this presentation](https://www.youtube.com/watch?v=anu-onpDMBc).

Demos of [Emilua](https://gitlab.com/emilua/emilua) — a Lua execution engine
with first-class async I/O, sandboxing and GUI scripting (Qt6/QML) support.

- **`demo/`** — a Qt6/QML GUI embedding Emilua, with GPG decryption,
network and OS plugins (`demo-plugins/`).
- **`demo2/`** — a Qt6/QML GUI showing Emilua's `libc_service` / `easybox`
process sandboxing (intercepts `access()` for a sandboxed helper that
decodes images).

Both demos are built with Meson and resolve Emilua through `pkg-config`.

## Prerequisites (system packages)

These are **not** managed by mise and must be installed from your distro
(Linux is the tested platform; `demo2` uses Linux-specific sandboxing):

| Requirement | Notes |
| --- | --- |
| C++ compiler with C++23 support, **GCC 13+ or Clang 16+** | GCC 12 fails: `emilua-easybox` uses `std::format`, which only ships with GCC 13's libstdc++ |
| Meson >= 1.3, Ninja, pkg-config | build tooling |
| gawk, re2c, gperf | code generators used by Emilua's build |
| asciidoctor | builds Emilua's manpages (enabled by default) |
| flex, bison | required by the kafel subproject built by `emilua-easybox` |
| Boost >= 1.92 (modules: `nowide`, `context`) | required by Emilua 0.12.2; alternatively, Emilua 0.12.1 only needs Boost >= 1.88 |
| LuaJIT >= 2.1 | e.g. `libluajit-5.1-dev` |
| fmt >= 8 | e.g. `libfmt-dev`; **required even though Emilua bundles a fmt fallback** — `emilua.pc` lists `fmt` in `Requires`, so plugin/demo builds need a system `fmt.pc` |
| libcap + libpsx | e.g. `libcap-dev`; hard requirement on Linux |
| Qt6 >= 6.5, Qml + Quick modules | e.g. `qt6-base-dev qt6-declarative-dev` |
| OpenSSL headers | e.g. `libssl-dev` |
| gpg | runtime dependency of `demo` |

Debian/Ubuntu example:

```bash
sudo apt install build-essential g++-13 meson ninja-build pkg-config \
    gawk re2c gperf asciidoctor flex bison \
    libboost-all-dev libluajit-5.1-dev libfmt-dev libcap-dev libssl-dev \
    qt6-base-dev qt6-declarative-dev qt6-declarative-dev-tools \
    gpg
```

> Notes on older distros:
> - Emilua 0.12.x expects recent glibc/kernel headers (it references
>   constants such as `MOVE_MOUNT_BENEATH`). Debian 12's headers are too
>   old and the build fails; Debian 13 / Ubuntu 24.04+ are fine.
> - Emilua's remaining dependencies (cereal, serd, sord) are fetched
>   automatically by Meson from the WrapDB.

## Installing Emilua with mise

Emilua and its Qt6/Easybox plugins are built from source by
[mise](https://mise.jdx.dev/). A `mise.toml` in the repository root pins the
plugins and versions for this checkout only, so nothing is enabled globally.

### 1. Install mise

```bash
curl https://mise.run | sh

# Activate mise in the current shell (bash):
eval "$(~/.local/bin/mise activate bash)"

# Optional: activate it automatically in future bash sessions:
echo 'eval "$(~/.local/bin/mise activate bash)"' >> ~/.bashrc
```

### 2. Use the project-local configuration

The repository already includes `mise.toml` at its root. Run the remaining
commands from that directory. Its `[plugins]` entries let mise fetch the
plugins automatically; no separate `mise plugin install` or `mise use -g`
is needed.

### 3. Install the tools

The base `emilua` tool must be installed **first** — the `emilua-qt6` and
`emilua-easybox` installers build against it and will abort if it is missing.

```bash
mise trust
mise install emilua@0.12.2
mise exec -- emilua --version
```

Before installing the plugins, make Emilua's build tree visible to Meson:

```bash
export PKG_CONFIG_PATH="$(mise where emilua)/build/meson-uninstalled:$PKG_CONFIG_PATH"

mise install
```

Each tool is downloaded and compiled, which takes a few minutes per tool.
The resulting versions are selected only while you are inside this checkout;
mise does not change your global tool configuration.

## A static libemilua is required

The demos customize Emilua's runtime hooks and libc sandboxing behavior.
Those customizations must be linked into each executable, so Emilua and its
plugins must be static.

The mise plugins build **shared** libraries by default. Switch all three
tools to static after installation (in order):

```bash
for t in emilua emilua-qt6 emilua-easybox; do
    (cd "$(mise where $t)" && \
        meson setup --wipe build -Ddefault_library=static && \
        meson compile -C build)
done
```

## Building the demos

With mise activated:

```bash
cd demo
meson setup build
meson compile -C build

cd ../demo2
meson setup build
meson compile -C build
```

## Running the demos

`demo` expects its plugins under `~/.config/demo` (it also creates its own
GPG home there). Populate it **once** from the repository:

```bash
mkdir -p ~/.config/demo
cp -r demo-plugins/netin demo-plugins/plugin ~/.config/demo/
```

Without this step `demo` aborts at startup with
`Main fiber ... panicked: 'No such file or directory'` — that error comes
from iterating `~/.config/demo/netin`, not from a build problem.

Then run:

```bash
./build/demo     # from demo/
./build/demo2    # from demo2/; a Qt file dialog opens on startup
```

Both are Qt6/Quick applications and need a graphical session (X11 or
Wayland).

## Troubleshooting

- **`meson setup` fails with `Dependency "emilua" not found`** — either the
mise environment isn't active (run `eval "$(mise activate bash)"`, or
invoke the build as `mise exec -- meson setup build`), or, when building
the *plugins themselves*, you skipped the explicit
`PKG_CONFIG_PATH` export from the install section.
- **`Package 'fmt', required by 'emilua-uninstalled', not found`** — install
your distro's fmt development package (e.g. `libfmt-dev`).
- **`mise install emilua-qt6` complains that `emilua` must be installed
first** — install the base tool first: `mise install emilua@0.12.2`.
- **`std::format` errors while building `emilua-easybox`** — your compiler
is too old; use GCC 13+ (or Clang 16+).
- **Errors about `MOVE_MOUNT_BENEATH` / `FSCONFIG_CMD_CREATE_EXCL` or
`re2c`/`gperf`/`asciidoctor`/`flex`/`libcap` not found** — missing system
prerequisites; see the table above.
- **Boost too old** — Emilua 0.12.2 requires Boost >= 1.92. Either install
a newer Boost (headers + `nowide`/`context`) before
`mise install emilua@0.12.2`, or use `emilua@0.12.1`, which only requires
Boost >= 1.88 and may be easier to build with your distro's packages.
- **`demo` panics with `'No such file or directory'` at startup** — you
didn't populate `~/.config/demo`; see "Running the demos". If it still
panics with the directory populated, check that Emilua was really
rebuilt static (the binary should have no `libemilua*.so` entries in
`ldd`).