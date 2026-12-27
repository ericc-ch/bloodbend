# niri

The [niri](https://github.com/YaLTeR/niri) side of the `desktop.Compositor` service: windows and launching over its
JSON socket, screenshots, mouse and keyboard over Wayland. It also starts a niri as a window on a running desktop.

```text
Dep { name: "dbus", source: .Git { url: "https://github.com/ericc-ch/bloodbend.git", rev: "COMMIT", path: "pkg/dbus" }, caps: [.Clock, .Env, .Net] }
Dep { name: "desktop", source: .Git { url: "https://github.com/ericc-ch/bloodbend.git", rev: "COMMIT", path: "pkg/desktop" }, caps: [] }
Dep { name: "fds", source: .Git { url: "https://github.com/ericc-ch/bloodbend.git", rev: "COMMIT", path: "pkg/fds" }, caps: [.Fs, .Net], allow_ffi: true }
Dep { name: "niri", source: .Git { url: "https://github.com/ericc-ch/bloodbend.git", rev: "COMMIT", path: "pkg/niri" }, caps: [.Clock, .Env, .Fs, .Net, .Process, .Scheduler], allow_ffi: true }
```

It starts programs through `child`, so also add `Grant { via: ["niri", "child"], caps: [.Process] }` to `grants`.

A function that works in any compositor needs `desktop.Compositor`. Whoever calls it says which one, by providing its
layer. `niri.Compositor` takes the instance, whether it is the user's own, the bus to ask about the screen lock, and the
file that window pictures are written to.

```blood
namespace consumer

priv fn window_titles() -> Vec<str> needs { desktop.Compositor } fails { desktop.Error } {
    desktop.Compositor.windows()?.map { w => w.title.clone() }
}

priv fn titles_in(mine: niri.Instance, system_bus: dbus.Address) -> Vec<str> needs { fds.Fds, std.sys.Clock, std.sys.Fs, std.sys.Net, std.sys.Poll, std.sys.Unix, std.tasks.Tasks } fails { desktop.Error } {
    provide { niri.Compositor(mine, .TheUsers, system_bus, "/tmp/niri-window.png") } { window_titles()? }
}
```

`niri.Instance { name, pid, display, socket }` holds the name that its window ids start with, as in `niri:12`, its
process, its Wayland socket and the path in `NIRI_SOCKET`.
