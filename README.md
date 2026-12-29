# bloodbend

Lets an AI agent see and use apps on a Wayland desktop, from the command line.

An agent can read what a window shows, click and fill its controls, use the mouse and the keyboard, and take
screenshots. It can do that on your own desktop, or in a compositor that it starts for itself and that you never see.
That also works on a computer without a desktop.

```sh
bloodbend execute --file - <<'JS'
const { window } = await tools.launch({ compositor: "niri", command: ["gnome-calculator"] });
await tools.window.waitForText({ window, text: "Undo" });
const { controls } = await tools.window.read({ window });
const { ref } = controls.find((one) => one.role === "text box" && one.states?.includes("focused"));
await tools.keyboard.type({ window, text: "6*7" });
await tools.keyboard.press({ window, keys: "Enter" });
await tools.window.waitForText({ window, ref, text: "42" });
return (await tools.control.read({ ref })).text;
JS
```

It runs on any Linux on x86_64. The compositors it supports are [niri](https://github.com/niri-wm/niri),
[Hyprland](https://hypr.land) 0.55 or newer, [sway](https://swaywm.org) and [wland](https://github.com/pithings/wland), which
is built in.

## Install

bloodbend is one file:

```sh
curl -L https://github.com/ericc-ch/bloodbend/releases/latest/download/bloodbend-linux-x86_64.tar.gz | tar xz
install -Dm755 bloodbend/bloodbend ~/.local/bin/bloodbend
bloodbend daemon start --background
```

Run the last line each time you log in, for example from your compositor's config. The daemon needs a D-Bus session.
Every desktop has one. On a server, put `dbus-run-session` before your shell.

- To read windows and click by control, apps need AT-SPI, the accessibility service. Most distributions install it with
  GTK, as `at-spi2-core`.
- X11 apps need `xwayland-satellite` in niri and wland, and `Xwayland` in Hyprland and sway.
- Restart the Chromium and Electron apps that were open before the daemon started. They only check for AT-SPI at startup.
- If `bloodbend status` lists your desktop under `cannotRead`, AT-SPI isn't running. Restart it with
  `systemctl --user restart at-spi-dbus-bus`, then reopen the apps you want an agent to read.

### NixOS

Add the flake's `homeModules.default` to Home Manager. It installs the command and runs the daemon in your graphical
session. NixOS turns AT-SPI off by default, so turn it on, and log in again afterwards:

```nix
services.gnome.at-spi2-core.enable = true;
```

## Use it with an agent

Tell the agent to run `bloodbend --help`. That page explains everything it needs, and each command has its own `--help`.
[examples/](examples) has programs to copy.

You need three commands yourself:

| Command | Does |
|---|---|
| `bloodbend stop` | stops every agent at once, also in the middle of a program |
| `bloodbend resume` | lets agents act again |
| `bloodbend daemon start [--background]`, `bloodbend daemon stop` | starts and stops the daemon |

To stop every agent with a key, add this to your compositor's config:

```kdl
// niri
binds {
    Mod+Shift+Escape allow-inhibiting=false allow-when-locked=true { spawn "bloodbend" "stop"; }
}
```

```text
# sway
bindsym --locked --inhibited Mod4+Shift+Escape exec bloodbend stop
```

## Commands

| Group | Commands | Works |
|---|---|---|
| `compositor` | `list`, `start`, `stop` | |
| `window` | `list`, `read`, `wait-for-text`, `wait-for-text-gone`, `screenshot`, `focus`, `close` | in the background, apart from `focus`. `screenshot` replaces your clipboard on niri |
| `control` | `find` by role and name, `read`, `click`, `fill`, `focus` by the refs that `window read` prints | in the background, apart from `focus` |
| `mouse` | `click`, `move`, `scroll`, `drag`, `down`, `up` | in the focused window, on a control by ref or at a position, with the compositor's mouse: yours on your desktop |
| `keyboard` | `type`, `fill`, `insert`, `press`, `down`, `up` | in the focused window, with the compositor's keyboard: yours on your desktop |
| `screen` | `screenshot` | on the compositor's screen: the focused monitor if there are several |
| | `execute`, `launch`, `status` | |
| for you | `stop`, `resume`, `daemon start [--background]`, `daemon stop` | |

Every command prints JSON. A failed one prints `{"error": "..."}` and has an exit code other than 0. Only `--help` and
`--version` print text.

The mouse finds a control by ref only where the app and the compositor both say where it is, and fails with the reason
elsewhere. In a wland that works for most apps. On niri the window has to be floating.

The mouse moves along a curve, and clicks and keys have uneven pauses, as from a person. `--instant` turns that off.

## Programs

`bloodbend execute` runs a JavaScript program in which every command is a function, so an agent can act, wait and decide in
one call. It prints `{ logs, value, error }`.

The program has no files or network of its own. `tools.run` runs any other program for that, in your directory and with
your environment:

```js
const { exitCode, stdout, stderr } = await tools.run({ command: ["curl", "--fail", "--silent", "https://example.com"] });
```

## Compositors

Every window is in a compositor, and the window's id says which. Your desktop is one. An agent can start others:

```text
$ bloodbend compositor start headless --name pob --type wland --size 1600x1000
{"text":"started pob"}
$ bloodbend compositor list
{"compositors":[
{"name":"niri","version":"niri 26.04 (Nixpkgs)","w":1920,"h":1080,"startedByBloodbend":false,"waylandDisplay":"/run/user/1000/wayland-1","isolatedDbus":null,"gone":null},
{"name":"pob","version":"wland 0.1.0-e72f4c9","w":1600,"h":1000,"startedByBloodbend":true,"waylandDisplay":"/run/user/1000/bloodbend/pob.wayland","isolatedDbus":null,"gone":null}
],"notAnswering":[],"canStart":[{"type":"wland","version":"wland 0.1.0-e72f4c9","start":["headless"],"x11Apps":true},{"type":"sway","version":"sway 1.12","start":["headless","windowed"],"x11Apps":null},{"type":"niri","version":"niri 26.04 (Nixpkgs)","start":["windowed"],"x11Apps":true}],"cannotControl":["cage"]}
$ bloodbend launch --compositor pob -- rusty-path-of-building poe2
{"window":"pob:1","text":"opened window pob:1 (rusty-path-of-building-2)"}
$ bloodbend mouse click --window pob:1 --x 70 --y 46
{"text":"clicked 70,46"}
$ bloodbend compositor stop --name pob
{"text":"stopped pob"}
```

Each compositor has its own screen, mouse, keyboard, focus and clipboard, so an agent that works in its own doesn't disturb
you or another agent.

- `compositor start headless` starts one that you can't see. Its screen has the `--size` you give.
- `compositor start windowed` starts one as a window in another compositor, and the window's size is its screen's size.
  `--in` takes the name of that compositor, from `compositor list`. For example, `--in niri` opens it on a niri desktop.

| | `--type wland` | `--type sway` | `--type niri` | `--type hyprland` |
|---|---|---|---|---|
| Start | headless | headless or windowed | windowed | windowed, but not in a sway or wland |
| Needs | nothing, it's built in | sway | niri | Hyprland and a GPU |
| Windows | each fills the screen | side by side, in workspaces | side by side, in workspaces | side by side, in workspaces |
| GPU | no | yes | yes | yes |

- wland has no GPU, so apps draw with the CPU. If an app stays blank, turn off its use of the GPU. Chromium and Electron
  apps have `--disable-gpu` for that.
- Apps use your files, settings and logins in every compositor.
- An app that is already open may open its new window where it already runs. `launch` then fails and says so. Give a
  browser its own `--user-data-dir`, and start a compositor with `--isolated-dbus` for other apps.
- `--isolated-dbus` gives a compositor its own D-Bus. It needs `dbus-daemon`. Apps there can't reach your keyring, so never
  open your own Chromium profile in one: Chromium deletes the logins that it can't decrypt, for good.
- `compositor stop` ends a compositor, its apps and the compositors inside it, and so does `daemon stop`. bloodbend never stops your desktop.
- Your own compositor settings and key bindings don't apply in one that an agent starts.

## Safety

- After `bloodbend stop`, nothing can act or read a window until `bloodbend resume`. `window list`, `screen screenshot` and
  `status` still work.
- While your screen is locked, agents can't act on your desktop. They can go on in the compositors they started.
  On sway, bloodbend can't see that the screen is locked. The mouse and keyboard don't work then, but an agent can still
  read windows and use `control click` and `control fill`.
- On your desktop, an agent uses the same mouse, keyboard and focus as you. If you use them at the same time, your input
  mixes with the agent's.
- Typing only goes to the window that the agent named, and only while that window has the focus. A click that lands on
  another window fails.
- On a niri, `window screenshot` replaces your clipboard.
- `~/.local/state/bloodbend/actions.jsonl` lists every action, but never what was typed.

This catches mistakes. It doesn't contain a hostile agent, because one that has a shell can go around it.

## License

[MIT](LICENSE). To work on bloodbend itself, see [CONTRIBUTING.md](CONTRIBUTING.md).
