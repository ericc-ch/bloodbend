# bloodbend

Lets an agent see and use a Wayland desktop from the command line. Written in [Blood](https://blood-lang.org). It works in your niri, and in compositors it starts for an agent, also on a computer without a desktop.

```sh
bloodbend execute --file - <<'JS'
const { window } = await tools.launch({ compositor: "niri", command: ["gnome-calculator"] });
await tools.window.wait_for_text({ window, text: "Undo" });
await tools.keyboard.type({ window, text: "6*7" });
await tools.keyboard.press({ window, keys: "Enter" });
await tools.window.wait_for_text({ window, text: "42" });
return await tools.window.read({ window });
JS
```

An agent does several steps in one call, and gets back only what it returns. Each function is a command too, such as `bloodbend window read --window niri:12`.

## Compositors

Every window is in a compositor, and its id says which. `compositor list` looks for what runs and what can be started. `niri` is the one you see. An agent can start others, as many as it needs:

```text
$ bloodbend compositor start --name pob --type wland --size 1600x1000
started pob
$ bloodbend compositor list
niri  niri 26.04 (Nixpkgs)  1920x1080  attached              /run/user/1000/wayland-1
pob   wland 0.1.0-e72f4c9   1600x1000  started by bloodbend  /run/user/1000/bloodbend/pob.wayland

can start: wland 0.1.0-e72f4c9, niri 26.04 (Nixpkgs)
can't control yet: cage, plasma
$ bloodbend launch --compositor pob -- rusty-path-of-building poe2
opened window pob:1 (rusty-path-of-building-2)
$ bloodbend window list
niri:7 zen "Inbox" workspace-id 1 focused
pob:1 rusty-path-of-building-2 "Path of Building" focused
$ bloodbend mouse click --window pob:1 --x 70 --y 46
clicked 70,46
$ bloodbend compositor stop --name pob
stopped pob
```

- The same commands work in all of them. Each has its own screen, mouse, keyboard, focus and clipboard, so work in one doesn't disturb you or another agent in the next.
- `--type wland` is always there: [wland](https://github.com/pithings/wland) is inside the bloodbend binary. Nobody sees it, only `screen screenshot` shows it, at the `--size` you give. Each app fills the screen, and `window focus` picks the one in front. Apps in it draw without the graphics card.
- `--type niri` runs the niri you have installed. It opens as a window on your desktop and has that window's size, so it takes no `--size`. It has none of your niri settings and key bindings. While its window is out of sight, it draws about once a second.
- The last column is the compositor's `WAYLAND_DISPLAY`. Set it to run any other Wayland program there, such as `wl-paste`.
- X11 apps work in both when `xwayland-satellite` is installed.
- Apps there use your files, settings, logins and D-Bus session like any other. An app that is already open elsewhere may open its window there instead, and then `launch` fails and says so. A browser needs its own `--user-data-dir`.
- `compositor stop` ends one with its apps. So does the daemon when it stops, also when it crashes.
- A niri that was already running is found when it starts and forgotten when it ends, and bloodbend never stops it. The rest goes on without it.

## Commands

Each does one thing, takes named values, and fails when it can't do what it was asked. `--help` on any of them explains it, with examples.

| Group | Commands | Works |
|---|---|---|
| `compositor` | `list`, `start`, `stop` | |
| `window` | `list`, `read`, `wait-for-text`, `wait-for-text-gone`, `screenshot`, `focus`, `close` | in the background, apart from `focus`. `screenshot` replaces your clipboard on niri |
| `control` | `read`, `click`, `fill`, `focus`, by the refs that `window read` prints | in the background, apart from `focus` |
| `mouse` | `click`, `move`, `scroll`, `drag`, `down`, `up` | in the focused window, with the compositor's mouse: yours on niri |
| `keyboard` | `type`, `insert`, `press`, `down`, `up` | in the focused window, with the compositor's keyboard: yours on niri |
| `screen` | `screenshot` | on the compositor's screen: the focused monitor on niri |
| | `execute`, `launch`, `status` | |
| for you | `stop`, `resume`, `daemon start [--background]`, `daemon stop` | |

`window read` is the cheapest way to look. When an app doesn't describe itself, use `screen screenshot`.

`keyboard type` presses a key for each character. `keyboard insert` puts text into the focused text field in one piece, as a paste does, over the compositor's input method protocol.

`keyboard down` and `mouse down` hold a key or a button until `up`, so an agent can walk and click, or stop halfway in a drag. Every hold has a time limit, `--release-after-ms`. It also ends when the window loses the focus or closes, when the program that pressed it ends, and at `bloodbend stop`.

The mouse moves along a curve, and clicks and keys have uneven pauses, as from a person. `--instant` turns that off for a mouse command, `keyboard type` or `keyboard press`: much faster, but a game can miss it.

Every command except those for you takes `--json`.

## Execute

`execute --code JS` or `--file PATH` runs a JavaScript program, in which every command above but `execute` and yours is a function: `tools.control.click({ ref: "e1-7" })`. A tool that fails throws. It prints what the program logs and returns, so an agent can loop, decide and filter without a round trip for each step. `bloodbend execute --help` has the type of each one, and [examples/](examples) has programs to copy.

The program runs in [Psychoscript](https://github.com/anomalyco/psychoscript), inside the command. It has no files or network of its own, only `tools`. `tools.run` runs any other program, such as `curl`, in your directory and with your environment:

```js
const { exit_code, stdout, stderr } = await tools.run({ command: ["curl", "--fail", "--silent", "https://example.com"] });
```

## Safety

- `bloodbend stop` stops every agent, even in the middle of a program: waits end and queued actions are dropped, even if you `resume` at once. Until `bloodbend resume`, nothing can act, and `window read`, `window wait-for-text` and `window screenshot` fail. `window list`, `screen screenshot` and `status` still work.
- Looking and waiting never wait in line. In each compositor, actions run one at a time, and a command that is killed never acts later.
- On niri, the mouse, keyboard and focus are the ones you use. bloodbend doesn't wait until you're idle, so if you use them at the same time, your input and the agent's mix.
- A click that lands on another window than the one named fails, and says which.
- Typing only goes to the window the agent named, and only while that window has the focus.
- A locked screen blocks the same things as `stop` on niri. Compositors that bloodbend started go on.
- `~/.local/state/bloodbend/actions.jsonl` records every action, but never what was typed.

This catches mistakes. It doesn't contain a hostile agent: one that has a shell can go around it.

## Install

bloodbend is one file that needs nothing else, for any Linux on x86_64:

```sh
curl -L https://github.com/ericc-ch/bloodbend/releases/latest/download/bloodbend-linux-x86_64.tar.gz | tar xz
install -Dm755 bloodbend/bloodbend ~/.local/bin/bloodbend
bloodbend daemon start --background
```

Run the last line each time you log in, for example from your compositor's config. It needs a D-Bus session, which every desktop has; on a server, put `dbus-run-session` before your shell.

- `window` and `control` need AT-SPI, the accessibility service. Most distributions install it with GTK, as `at-spi2-core`.
- X11 apps need `xwayland-satellite`.

The daemon tells apps to describe themselves. Chromium and Electron apps need no flags, but only look when they start, so restart those that were open before the daemon.

To stop every agent with a key, in niri's config:

```kdl
binds {
    Mod+Shift+Escape allow-inhibiting=false allow-when-locked=true { spawn "bloodbend" "stop"; }
}
```

### NixOS

Add the flake's `homeModules.default` to Home Manager. It installs the command and runs the daemon in your graphical session. NixOS turns AT-SPI off by default:

```nix
services.gnome.at-spi2-core.enable = true;
```

Log in again afterwards.

## Develop

```sh
nix develop          # the pinned compiler and Clang
blood pkg fetch      # once, and after package.lock changes
blood check          # types; the inner loop
blood lint --dead app pkg/*  # style, names and functions nobody calls
nix run .#e2e        # drives real apps on a private desktop, in about a minute
nix run .#desktop    # a niri that nobody sees, with its own bloodbend, for trying changes
nix flake check      # everything; GitHub runs this on every push to main and pull request
```

There are no unit tests. Every test runs the real command against real programs:

| Test | Covers |
|---|---|
| `nix/e2e/*.sh` | GTK apps and Chromium on a private niri and in started compositors: reading, refs, mouse, keyboard, screenshots, programs, stopping. Also the programs in `examples/` and in `bloodbend --help`. Four scripts, each on its own desktop: `flake.nix` joins the files in the order it lists them |
| `pkg/dbus-test` | the D-Bus library against a private bus and a peer written with another library, and the examples in its README |
| `pkg/wayland-test` | the Wayland library against a headless sway, and the examples in its README |
| `test/distros.sh BINARY` | the released file on Debian and Fedora in containers, with their own apps, niri and xwayland-satellite |
| `nix/vm.nix` | a login session in a virtual machine: a real lock screen blocks the agent until the password is typed. Then runs the four e2e scripts there, one after another, because everything is drawn without a graphics card. Uses a build that stops at the first memory error. Needs KVM |

One Blood workspace. `nix develop` puts Psychoscript in `vendor/`, because Blood can't fetch it yet; `nix/vendor.nix` says why.

| Package | Holds |
|---|---|
| `app` | the command, the daemon and what they say to each other |
| `pkg/desktop` | the services that a compositor needs: `Windows`, `Screen`, `Input` and `Lock` |
| `pkg/guard` | whether an agent may act. The only way to the mouse and keyboard |
| `pkg/niri` | `Windows` for a niri, the user's or a started one, and starting one; see [its README](pkg/niri/README.md) |
| `pkg/wland` | `Windows`, `Screen` and `Input` for a wland, and starting one, over the protocol of `wlandr` |
| `pkg/gestures` | which mouse moves and key presses make a click, a drag or a text |
| `pkg/wayland` | a Wayland client library for screenshots and virtual input; see [its README](pkg/wayland/README.md) |
| `pkg/wayland-desktop` | `Screen` and `Input` over standard Wayland protocols, on top of `pkg/wayland`. For niri |
| `pkg/child` | a program that ends when the daemon does |
| `pkg/atspi` | a typed AT-SPI client library; see [its README](pkg/atspi/README.md) |
| `pkg/accessibility` | reading and pressing an app's controls, on top of it |
| `pkg/session` | `Lock`: whether the screen is locked |
| `pkg/dbus` | a typed D-Bus client library; see [its README](pkg/dbus/README.md) |
| `pkg/socket` | reading one line from a socket |
| `pkg/fds` | descriptor passing, the only package here that calls C |

## Libraries

Other Blood projects can use the packages under `pkg/` through a Git dependency with `path:`. Nothing is published
elsewhere, and their APIs can change. The libraries are [`dbus`](pkg/dbus/README.md), [`fds`](pkg/fds/README.md),
[`niri`](pkg/niri/README.md), [`wayland`](pkg/wayland/README.md) and [`atspi`](pkg/atspi/README.md).

```text
Dep { name: "fds", source: .Git { url: "https://github.com/ericc-ch/bloodbend.git", rev: "COMMIT", path: "pkg/fds" }, caps: [.Fs, .Net], allow_ffi: true }
```

`caps` is what the package's `package.blood` declares; `fds` and `wayland` also need `allow_ffi`. Use the same `rev`
for every package you take from here. A package that brings another with it, as `atspi` brings `dbus`, also needs a
`grants` entry for it unless you depend on that one yourself; `blood pkg add` prints the line.

## Release

Raise `VERSION` in `app/main.blood`, push, and then push a tag such as `v0.0.7`. GitHub runs every test and publishes the file.

## Upgrade Blood

The version is in four places, and they must match:

1. `blood-src` in `flake.nix`
2. `version` and `sha256` in `nix/blood.nix`
3. `toolchain` in `workspace.blood`
4. `package.lock`: run `blood pkg update`, then renew `outputHash` in `nix/bloodbend.nix`

## License

[MIT](LICENSE)
