# wayland

A Wayland client for wlroots-style compositors such as sway and niri: take a screenshot
(`zwlr_screencopy_manager_v1` version 3) and act with a virtual pointer (`zwlr_virtual_pointer_manager_v1`)
and keyboard (`zwp_virtual_keyboard_manager_v1`), and commits text as an input method. It needs `std`, the official `image` package and `fds`,
which calls C to pass file descriptors.

## Screenshot

The example saves the first output as `shot.png`.

```blood
namespace wayland_check.example_screenshot

priv fn shoot(mut c: wayland.Connection) -> image.Image needs { fds.Fds, std.sys.Fs, std.sys.Net } fails { wayland.Error } {
    c.load_globals()?
    let screencopy = wayland.Screencopy.bind(mut c)?
    if screencopy.outputs.is_empty() { fail wayland.Error.NoSuchOutput { name: "" } }
    screencopy.capture(mut c, screencopy.outputs[0].clone(), .None, .Hidden)?
}

pub fn main() -> u8 {
    provide { std.sys.Host, fds.Sys, fds.Fds.Live } {
        try {
            let c = wayland.Connection.new(wayland.connect_env()?)
            defer c.close()
            std.sys.Fs.write("shot.png", image.png_encode(shoot(mut c)?)?)?
            0
        } catch {
            std.sys.IoError { path, kind } => { std.sys.Stdio.eprintln("$path: $kind"); 1 }
            image.Error.Malformed | image.Error.Unsupported | image.Error.PixelLimit { .. } => { std.sys.Stdio.eprintln("the picture can't be encoded"); 1 }
            e => { std.sys.Stdio.eprintln(e.message()); 1 }
        }
    }
}
```

`capture_toplevel` takes the picture of one window, also of a hidden one, by its identifier in `ext_foreign_toplevel_list_v1`. It
needs `ext_image_copy_capture_manager_v1` and `ext_foreign_toplevel_image_capture_source_manager_v1`, as in sway 1.12.

## Input

The example clicks the middle of the screen, then presses the A key.

```blood
namespace wayland_check.example_input

const KEYMAP: str = """
    xkb_keymap {
    xkb_keycodes { include "evdev+aliases(qwerty)" };
    xkb_types { include "complete" };
    xkb_compatibility { include "complete" };
    xkb_symbols { include "pc+us+inet(evdev)" };
    };
    """

const KEY_A: u32 = 30

priv fn act(mut c: wayland.Connection) needs { fds.Fds, std.sys.Clock, std.sys.Fs, std.sys.Net } fails { wayland.Error } {
    c.load_globals()?
    let pointer = wayland.VirtualPointer.create(mut c)?
    let keyboard = wayland.VirtualKeyboard.create(mut c)?
    keyboard.set_keymap(c, KEYMAP)?
    let _ = c.sync()?
    std.sys.Clock.sleep(std.time.millis(200))

    let out = wayland.Requests.new()
    pointer.motion_absolute(mut out, 0, 1, 1, 2, 2)
    pointer.frame(mut out)
    pointer.button(mut out, 0, .Left, .Pressed)
    pointer.frame(mut out)
    pointer.button(mut out, 0, .Left, .Released)
    pointer.frame(mut out)
    pointer.wheel(mut out, 0, .Vertical, 15, 1)
    pointer.frame(mut out)
    keyboard.modifiers(mut out, 0, 0, 0, 0)
    keyboard.key(mut out, 0, KEY_A, .Pressed)
    keyboard.key(mut out, 0, KEY_A, .Released)
    pointer.destroy(mut out)
    keyboard.destroy(mut out)
    c.send(out.bytes)?
    let _ = c.sync()?
}

pub fn main() -> u8 {
    provide { std.sys.Host, fds.Sys, fds.Fds.Live } {
        try {
            let c = wayland.Connection.new(wayland.connect_env()?)
            defer c.close()
            act(mut c)?
            0
        } catch { e => { std.sys.Stdio.eprintln(e.message()); 1 } }
    }
}
```

## Input method

`InputMethod` commits text into the focused text field over `zwp_input_method_manager_v2`, without key events.
`create` is `.None` when the compositor has no such manager. `activation` waits up to the time you give for a
focused app that takes text input, and is `.None` when none does or another input method holds the seat.
`commit` adds the text to your `Requests`: send them and `sync`.

## Connect

- `connect(path)` connects to a socket. `socket_path()` follows libwayland: `WAYLAND_DISPLAY`, or `wayland-0`;
  an absolute name as it is, any other under `XDG_RUNTIME_DIR`.
- `Connection.new` takes the descriptor over, and `close` closes it.
- `connect_env()` takes the descriptor in `WAYLAND_SOCKET` if there is one, and otherwise connects to
  `socket_path()`. Unlike libwayland, it doesn't mark that descriptor close-on-exec or remove the variable,
  because `std` can do neither.

## Limits

- `sync` waits for the compositor, not for the focused app. An app that is hung or slow can be disconnected
  by the compositor if thousands of events pile up for it. Pace long input yourself.
- A process killed between a button press and its release can leave the button held: niri does, sway
  releases it.
- Nothing has a deadline of its own. Wrap a call in `with_timeout` when the compositor may not answer.
- On a seat with no other keyboard or pointer, apps learn of a virtual device only when it appears. Events
  sent right away can be lost, which is why the input example waits.
- Screenshots are in the output's physical pixels, turned upright. `Region` is in logical coordinates.
- Only the 32-bit RGB shared-memory formats are read: ARGB, XRGB, ABGR and XBGR.
- `outputs` is as it was at `Screencopy.bind`. Bind again on a new connection after outputs change.
