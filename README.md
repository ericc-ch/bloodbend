# bloodbend

Lets an agent see and use a Wayland desktop from the command line. Written in [Blood](https://blood-lang.org). niri is the first compositor it supports.

```sh
bloodbend serve                                  # the background daemon
export BLOODBEND_LEASE=$(bloodbend take claude)  # ask the user first
bloodbend launch -- gnome-calculator             # opened window 12
bloodbend type '6*7' --window 12
bloodbend press Enter --window 12
bloodbend snapshot 12                            # the window as text, with refs
bloodbend click e7
bloodbend release
```

## Look

These need no lease.

| Command | Prints |
|---|---|
| `status` | the compositor, the focused output, the lock and who holds the lease |
| `windows` | each window's id, app, title and workspace |
| `snapshot ID` | the window's controls, such as `- button "Save" [ref=e12]`. `--interactive`, `--find TEXT` and `--diff` make it shorter |
| `screenshot` | the path of a PNG of the focused output. `--region X,Y,W,H` for a part, `--diff` for only what changed since the last one |
| `wait ID` | nothing until `--text TEXT` shows up, `--gone TEXT` goes away, or the screen rests with `--settle` |

A snapshot is the cheapest way to look. When an app doesn't describe itself, use a screenshot.

## Act

These need a lease, from `--lease` or `BLOODBEND_LEASE`.

| Command | Does |
|---|---|
| `click REF`, `fill REF TEXT` | presses a control or replaces a field's text, mostly without moving the mouse or the focus |
| `focus ID`, `launch -- COMMAND`, `close ID` | manages windows |
| `type TEXT`, `press KEYS` | uses the keyboard, in the focused window given by `--window` |
| `click`, `scroll`, `drag` with positions | uses the mouse, in pixels of a whole screenshot |
| `run --file steps.json` | does several steps in one call and stops at the first that fails. `bloodbend --help` shows the format |
| `handoff MESSAGE` | gives the desktop back and notifies the user |

`--see` waits for the screen to rest, then saves a picture of each part that changed. Every command except `serve`, `stop` and `resume` takes `--json`.

## Safety

- One agent at a time. A lease ends after five idle minutes.
- `bloodbend stop` stops the agent, even in the middle of a run, and ends its lease. After `bloodbend resume`, it has to ask again.
- The agent's mouse and keyboard wait until yours have rested for a second.
- Typing only goes to the window the agent named, and only while that window has the focus.
- While the screen is locked, the agent can't act or read what a window holds.
- Password managers, password prompts and Path of Exile are always denied. Add your own below.
- `~/.local/state/bloodbend/actions.jsonl` records every action, but never what was typed.

This catches mistakes. It doesn't contain a hostile agent: one that has a shell can go around it.

The deny list stops snapshots and input, but **not screenshots**. Only the compositor can hide a window from those: see `block-out-from` below.

`~/.config/bloodbend/config.toml`, read when the daemon starts:

```toml
deny_apps = ["org.mozilla.Thunderbird"]  # whole app ids
deny_titles = ["bank", "private browsing"]  # parts of titles
```

## Set up on NixOS with niri

Add the flake's `homeModules.default` to Home Manager. It installs the command and runs the daemon with niri. Your user must be in the `input` group, so bloodbend can tell when you use the mouse.

In niri's config:

```kdl
binds {
    Mod+Shift+Escape allow-when-locked=true { spawn "bloodbend" "stop"; }
}
window-rule {
    match app-id="^org.keepassxc.KeePassXC$"
    match app-id="(?i)^(bitwarden|1password)$"
    match app-id="^steam_app_(238960|2694490)$"
    block-out-from "screen-capture"
}
```

Snapshots and refs need accessibility, which NixOS turns off by default:

```nix
services.gnome.at-spi2-core.enable = true;
```

Log in again afterwards. GTK and Qt apps then describe themselves. Chromium and Electron apps also need `--force-renderer-accessibility`.

## A desktop of its own

`nix run .#desktop` starts a second desktop that nobody sees, with its own bloodbend, so an agent can work without getting in your way:

```sh
nix run .#desktop &
source $XDG_RUNTIME_DIR/bloodbend-desktop/env
bloodbend windows
```

Apps there use your files and settings like any other. Only the screen, mouse, keyboard, clipboard and D-Bus are separate. A browser that is already open needs its own `--user-data-dir`. Without a GPU, set `WLR_RENDERER=pixman` first.

## Develop

```sh
nix develop          # the pinned compiler and Clang
blood pkg fetch      # once, and after package.lock changes
blood check          # types; the inner loop
blood lint --dead    # style, names and functions nobody calls
nix run .#e2e        # drives real apps on a private desktop, in seconds
nix flake check      # everything; GitHub runs this on every push to main and pull request
```

There are no unit tests. Every test runs the real command against real programs:

| Test | Covers |
|---|---|
| `nix/e2e.sh` | GTK apps on a private desktop: snapshots, refs, mouse, keyboard, screenshots, leases, stopping, the deny list |
| `nix/vm.nix` | a login session in a virtual machine: a real key press holds the agent back, a real lock screen blocks it. Then runs `e2e.sh` there. Uses a build that stops at the first memory error. Needs KVM |

One Blood workspace. `blood check` and `blood lint` cover all of it.

| Package | Holds |
|---|---|
| `app` | the command, the daemon and what they say to each other |
| `pkg/desktop` | the services every adapter provides |
| `pkg/guard` | who may act, and when. The only way to the mouse and keyboard |
| `pkg/niri` | windows, over niri's JSON socket |
| `pkg/wayland` | screenshots, mouse and keyboard, over the wlroots protocols |
| `pkg/atspi` | reading and pressing an app's controls |
| `pkg/evdev` | noticing a real mouse or keyboard |
| `pkg/session` | the screen lock and notifications |
| `pkg/dbus` | a small D-Bus client |
| `pkg/socket` | reading one line from a socket |
| `pkg/fds` | descriptor passing, the only package here that calls C |

## Upgrade Blood

The version is in four places, and they must match:

1. `blood-src` in `flake.nix`
2. `version` and `sha256` in `nix/blood.nix`
3. `toolchain` in `workspace.blood`
4. `package.lock`: run `blood pkg update`, then renew `outputHash` in `nix/bloodbend.nix`

## License

[MIT](LICENSE)
