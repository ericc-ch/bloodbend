# bloodbend

Lets an agent see and use a Wayland desktop. Written in [Blood](https://blood-lang.org). niri is the first compositor it supports.

It can look, but not act yet:

```sh
bloodbend serve                      # the background daemon
bloodbend status
bloodbend windows
bloodbend screenshot                 # prints the PNG's path
bloodbend screenshot --region 0,0,400,300 --output shot.png
```

Every command except `serve` takes `--json`.

## Develop

```sh
nix develop          # the pinned compiler and Clang
blood pkg fetch      # once, and after package.lock changes
blood test           # the inner loop
nix flake check      # check, lint, test and build, offline
```

## Layout

One Blood workspace. `blood check` and `blood test` cover all of it.

| Package | Holds |
|---|---|
| `app` | the command, the daemon and what they say to each other |
| `pkg/desktop` | the services every compositor adapter provides |
| `pkg/niri` | windows, over niri's JSON socket |
| `pkg/wayland` | the wire protocol and `zwlr_screencopy` |
| `pkg/socket` | reading one line from a socket |
| `pkg/fds` | descriptor passing, the only package that calls C |

## Upgrade Blood

The version is in four places, and they must match:

1. `blood-src` in `flake.nix`
2. `version` and `sha256` in `nix/blood.nix`
3. `toolchain` in `workspace.blood`
4. `package.lock`: run `blood pkg update`, then renew `outputHash` in `nix/bloodbend.nix`
