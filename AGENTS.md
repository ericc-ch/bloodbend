# bloodbend

[CONTRIBUTING.md](CONTRIBUTING.md) says how to build, test and release. The README is only for users: what bloodbend is and how
to use it.

## Packages

One Blood workspace:

| Package | Holds |
|---|---|
| `app` | the command, the daemon and what they say to each other |
| `pkg/desktop` | the services that a compositor needs: `Windows`, `Screen`, `Input` and `Lock` |
| `pkg/guard` | whether an agent may act. The only way to the mouse and keyboard |
| `pkg/niri` | `Windows` for a niri, the user's or a started one, and starting one; see [its README](pkg/niri/README.md) |
| `pkg/sway` | `Windows` for a sway, the user's or a started one, and starting one; see [its README](pkg/sway/README.md) |
| `pkg/hyprland` | `Windows` and `Lock` for a Hyprland, the user's or a started one, and starting one; see [its README](pkg/hyprland/README.md) |
| `pkg/wland` | `Windows`, `Screen` and `Input` for a wland, and starting one, over the protocol of `wlandr` |
| `pkg/gestures` | which mouse moves and key presses make a click, a drag or a text |
| `pkg/wayland` | a Wayland client library for screenshots and virtual input; see [its README](pkg/wayland/README.md) |
| `pkg/wayland-desktop` | `Screen` and `Input` over standard Wayland protocols, on top of `pkg/wayland`. For niri, sway and Hyprland |
| `pkg/child` | a program that ends when the daemon does |
| `pkg/atspi` | a typed AT-SPI client library; see [its README](pkg/atspi/README.md) |
| `pkg/accessibility` | reading and pressing an app's controls, on top of it |
| `pkg/session` | `Lock` from logind, for a niri |
| `pkg/dbus` | a typed D-Bus client library; see [its README](pkg/dbus/README.md) |
| `pkg/socket` | reading one line from a socket |
| `pkg/fds` | descriptor passing, the only package here that calls C |

`examples/` holds the programs that `bloodbend --help` links to, and the e2e tests run them.

## Checks

While you iterate, run only the fast checks, in `nix develop`:

```sh
blood check
blood lint --dead app pkg/*
lint-comments
```

Once you're sure there's no more rapid iteration, run e2e:

```sh
nix run .#e2e
```

## Timing

Never add a delay, or tune one, to make something work. Wait for a real signal from the app or the
compositor, or act the way a person does, which is the default for the mouse and the keyboard. If there
is no signal, say in the result what isn't known.

## Explicit

No magic, in the commands and in the code, even if that is longer. A function takes what it depends on as an
argument or names it in `needs`. A state, a reason or a choice has its own type, not a string. What runs after
something else is written after it.

## Comments

Write none, in any language. Use names that explain themselves. The one exception is a workaround that
goes away once someone else fixes their code, on one line with a GitHub link:

```
// WORKAROUND: why, and until when. https://github.com/...
```

`lint-comments` refuses everything else.

## Output

Every command prints JSON, and a tool in `execute` returns the same JSON as the command. Only `--help` and `--version` are text.
Fields say what they hold: `waitedMs`, `startedByBloodbend`.

## Built in

Before you write a helper, look for it in Blood's `std` and in the packages that come with Blood. Don't write what they already
have.

## Versions

bloodbend stays at 0.0.x: raise only the last number, until the owner says to raise the minor one. The owner is its only user, so
nothing has to stay compatible.
