# niri

Windows and outputs of the [niri](https://github.com/YaLTeR/niri) compositor, over its JSON socket: list, focus, close,
launch and take a window's picture. It is the niri side of the `desktop.Windows` service, so it needs `desktop` too. It
also starts a niri as a window on a running desktop.

```text
Dep { name: "desktop", source: .Git { url: "https://github.com/ericc-ch/bloodbend.git", rev: "COMMIT", path: "pkg/desktop" }, caps: [] }
Dep { name: "niri", source: .Git { url: "https://github.com/ericc-ch/bloodbend.git", rev: "COMMIT", path: "pkg/niri" }, caps: [.Clock, .Fs, .Net, .Process, .Scheduler] }
```

It starts programs through `child`, so also add `Grant { via: ["niri", "child"], caps: [.Process] }` to `grants`.

`niri.Instance { name, pid, display, socket }` holds the name that its window ids start with, as in `niri:12`, its
process, its Wayland socket and the path in `NIRI_SOCKET`. `niri.Windows.Niri` takes it, whether it is the user's own,
and the file that window pictures are written to.

```blood
namespace consumer

priv fn window_titles(at: niri.Instance) -> Vec<str> needs { std.sys.Clock, std.sys.Fs, std.sys.Net, std.sys.Unix, std.tasks.Tasks } fails { desktop.Error } {
    provide { niri.Windows.Niri(at, .TheUsers, "/tmp/niri-window.png") } {
        desktop.Windows.list()?.map { w => w.title.clone() }
    }
}
```
