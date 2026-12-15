# friam-2025-07-25

This repository contains old demo code shown and used in
[this presentation](https://www.youtube.com/watch?v=anu-onpDMBc).

Demos of [Emilua](https://gitlab.com/emilua/emilua) — a Lua execution engine
with first-class async I/O, sandboxing and GUI scripting (Qt6/QML) support.

- **`demo/`** — a Firefox-style threat model: a trusted GUI protects PGP keys
and user data while sandboxed actor plugins cooperate through message passing.
The network plugin keeps its ordinary `ip.tcp.dial()` call, but `libc_service`
allows DNS resolution and connections only for `termbin.com` and its resolved
address.
- **`demo2/`** — classic media parsing as a compartmentalised application. The
GUI passes a selected file to a sandbox created before Qt's decoder is loaded
and receives the decoded image by message passing; mediated `access()` calls
let the existing Qt code run without inheriting the GUI's authority.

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
| Boost >= 1.92 (modules: `nowide`, `context`) | required by Emilua 0.12.5; most distros ship older Boost, so you may need to install it from [boost.org](https://www.boost.org) |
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
[mise](https://mise.jdx.dev/). Emilua 0.12.5 or newer is required. A
`mise.toml` in the repository root pins the plugins and versions for this
checkout only, so nothing is enabled globally.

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
mise install emilua@0.12.5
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

### Use Emilua's epoll backend

Keep Emilua's default `-Denable_io_uring=false` setting for these demos. The
installation commands above already use this default. If you enabled io_uring
in an existing build, disable it and rebuild Emilua and its plugins before
running the demos.

`libc_service` interposes libc calls; it does not mediate operations submitted
directly to io_uring. In particular, `demo` relies on its `connect_inet` and
`connect_inet6` handlers to authorize connections made by `ip.tcp.dial()`.
With epoll, Asio reaches libc `connect()`, so these handlers run. With
io_uring, Asio submits `IORING_OP_CONNECT` directly, bypassing the handlers
and the demo's network-access policy. Enabling io_uring is therefore not a
supported configuration for `demo`.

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

Then run:

```bash
./build/demo     # from demo/
./build/demo2    # from demo2/; a Qt file dialog opens on startup
```

## Encrypting a file for `demo`

`demo` sets `GNUPGHOME` to `~/.config/demo/gpg`, not your usual GPG home.
On its first run, it creates a passphrase-less key for
`me <me@localhost>` with an encryption subkey. This key is only for the
demo. Use the same GPG home when encrypting:

```bash
export GNUPGHOME="$HOME/.config/demo/gpg"
```

If `gpg --list-keys 'me@localhost'` finds no key (for example, before the
first run), create the key and encryption subkey manually:

```bash
install -d -m 700 "$GNUPGHOME"
gpg --batch --pinentry-mode loopback --passphrase '' \
    --quick-generate-key 'me <me@localhost>' rsa4096 sign,cert 0
fingerprint="$(
    gpg --list-keys --with-colons 'me@localhost' |
        awk -F: '$1 == "fpr" { print $10; exit }'
)"
gpg --batch --pinentry-mode loopback --passphrase '' \
    --quick-add-key "$fingerprint" rsa4096 encrypt 0
```

Encrypt the plaintext file as ASCII armour, then upload it to
[termbin.com](https://termbin.com):

```bash
gpg --batch --yes --armor --recipient 'me@localhost' --encrypt plaintext.txt
nc termbin.com 9999 < plaintext.txt.asc
```

The upload command requires netcat (`netcat-openbsd` on Debian/Ubuntu) and
prints a URL. In `~/.config/demo/netin/termbin.com/init.lua`, replace
`/expl` in the `GET` request with the returned URL's path (for example,
`/abcd`). Restart `demo` if necessary, click `termbin.com` to fetch the
ciphertext, and then click `Decrypt`.

## Troubleshooting

- **`meson setup` fails with `Dependency "emilua" not found`** — either the
mise environment isn't active (run `eval "$(mise activate bash)"`, or
invoke the build as `mise exec -- meson setup build`), or, when building
the *plugins themselves*, you skipped the explicit
`PKG_CONFIG_PATH` export from the install section.
- **`Package 'fmt', required by 'emilua-uninstalled', not found`** — install
your distro's fmt development package (e.g. `libfmt-dev`).
- **`mise install emilua-qt6` complains that `emilua` must be installed
first** — install the base tool first: `mise install emilua@0.12.5`.
- **`std::format` errors while building `emilua-easybox`** — your compiler
is too old; use GCC 13+ (or Clang 16+).
- **Errors about `MOVE_MOUNT_BENEATH` / `FSCONFIG_CMD_CREATE_EXCL` or
`re2c`/`gperf`/`asciidoctor`/`flex`/`libcap` not found** — missing system
prerequisites; see the table above.
- **Boost too old** — Emilua 0.12.5 requires Boost >= 1.92. Install a newer
Boost (headers + `nowide`/`context`) before
`mise install emilua@0.12.5`.
- **`demo` panics with `'No such file or directory'` at startup** — you
didn't populate `~/.config/demo`; see "Running the demos".
