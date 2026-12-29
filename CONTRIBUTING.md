# Contributing

bloodbend is written in [Blood](https://blood-lang.org). [AGENTS.md](AGENTS.md) has the rules for the code and says what each
package holds.

## Develop

```sh
nix develop          # the pinned compiler and Clang
blood pkg fetch      # once, and after package.lock changes
blood check          # types
blood lint --dead app pkg/*  # style, names and functions nobody calls
lint-comments        # refuses comments
nix run .#e2e        # drives real apps on a private desktop, in about a minute; needs a graphics card
nix run .#desktop    # a niri that nobody sees, with its own bloodbend, for trying changes
nix flake check      # everything; GitHub runs this on every push to main and pull request
```

`nix develop` puts Psychoscript in `vendor/`, because Blood can't fetch it yet. `nix/vendor.nix` says why.

## Tests

There are no unit tests. Every test runs the real command against real programs:

| Test | Covers |
|---|---|
| `nix/e2e/*.sh` | GTK apps and Chromium on a private niri and in started compositors: reading, refs, mouse, keyboard, screenshots, programs, stopping. Also the programs in `examples/` and in `bloodbend --help`. Seven scripts, each on its own desktop: `flake.nix` joins the files in the order it lists them. GitHub runs each one, except the one for Hyprland, which needs a graphics card, in a virtual machine of its own (`vm-apps`, `vm-input` and so on), with a build that stops at the first memory error. Needs KVM |
| `pkg/dbus-test` | the D-Bus library against a private bus and a peer written with another library, and the examples in its README |
| `pkg/wayland-test` | the Wayland library against a headless sway, and the examples in its README |
| `test/distros.sh BINARY` | the released file on Debian and Fedora in containers, with their own apps, niri, sway and xwayland-satellite |
| `nix/vm.nix` | a login session in a virtual machine: a real lock screen blocks the agent until the password is typed. Needs KVM |
| `nix/hyprland-vm.nix` | a login session with Hyprland as the desktop in a virtual machine: finding it, using an app, other workspaces, the lock screen. Needs KVM |

## Libraries

Other Blood projects can use the packages under `pkg/` through a Git dependency with `path:`. Nothing is published
elsewhere, and their APIs can change. The libraries are [`dbus`](pkg/dbus/README.md), [`fds`](pkg/fds/README.md),
[`niri`](pkg/niri/README.md), [`sway`](pkg/sway/README.md),
[`hyprland`](pkg/hyprland/README.md), [`wayland`](pkg/wayland/README.md) and [`atspi`](pkg/atspi/README.md).

```text
Dep { name: "fds", source: .Git { url: "https://github.com/ericc-ch/bloodbend.git", rev: "COMMIT", path: "pkg/fds" }, caps: [.Fs, .Net], allow_ffi: true }
```

`caps` is what the package's `package.blood` declares; `fds` and `wayland` also need `allow_ffi`. Use the same `rev`
for every package you take from here. A package that brings another with it, as `atspi` brings `dbus`, also needs a
`grants` entry for it unless you depend on that one yourself; `blood pkg add` prints the line.

## Release

1. Raise `VERSION` in `app/main.blood` and push to `main`.
2. Wait until every test on GitHub has passed.
3. Push a tag such as `v0.0.7`. GitHub publishes the file that the tests on `main` built. It refuses if they haven't passed
   for that commit.

## Upgrade Blood

The version is in four places, and they must match:

1. `blood-src` in `flake.nix`
2. `version` and `sha256` in `nix/blood.nix`
3. `toolchain` in `workspace.blood`
4. `package.lock`: run `blood pkg update`, then renew `outputHash` in `nix/bloodbend.nix`

To renew `outputHash`, set it to `lib.fakeHash` and copy the hash that the next build prints.
