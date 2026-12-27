# sway

Windows and outputs of the [sway](https://swaywm.org) compositor, over its IPC socket: list, focus, close, launch and take a
window's picture. It is the sway side of the `desktop.Windows` service, so it needs `desktop` too. It also starts a sway,
without a screen or as a window in another compositor.

`sway.Instance { name, pid, display, socket }` holds the name that its window ids start with, as in `sway:12`, its process, its
Wayland socket and the path in `SWAYSOCK`. `sway.Windows.Sway` takes it, and a file that `launch` may write a script to.

```blood
namespace consumer

priv fn window_titles(at: sway.Instance) -> Vec<str> needs { fds.Fds, std.sys.Fs, std.sys.Net, std.sys.Unix, std.tasks.Tasks } fails { desktop.Error } {
    provide { sway.Windows.Sway(at, "/tmp/sway-launch") } {
        desktop.Windows.list()?.map { w => w.title.clone() }
    }
}
```

- The picture of one window needs a sway with `ext_foreign_toplevel_image_capture_source_manager_v1`, such as 1.12. It works for
  hidden windows too.
- `sway.run` starts a sway and makes its virtual mouse and keyboard before any app runs. Without a screen, sway has no other
  devices, and an app that starts first can miss the first events of a new one.
- sway's IPC doesn't tell whether the screen is locked. No window has the focus then.
