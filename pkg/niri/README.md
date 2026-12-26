# niri

Windows and outputs of the [niri](https://github.com/YaLTeR/niri) compositor, over its JSON socket: list, focus, close,
launch and take a window's picture. It is the niri side of the `desktop.Windows` service, so it needs `desktop` too.

```text
Dep { name: "desktop", source: .Git { url: "https://github.com/ericc-ch/bloodbend.git", rev: "COMMIT", path: "pkg/desktop" }, caps: [] }
Dep { name: "niri", source: .Git { url: "https://github.com/ericc-ch/bloodbend.git", rev: "COMMIT", path: "pkg/niri" }, caps: [.Clock, .Env, .Fs, .Net, .Scheduler] }
```

`niri` brings `socket` with it, so also add `Grant { via: ["niri", "socket"], caps: [.Net] }` to `grants`.

`niri.socket_path()` reads `NIRI_SOCKET`. `niri.Windows.Niri` takes the name that its window ids
start with, as in `niri:12`, and the file that window pictures are written to.

```blood
namespace consumer

priv fn window_titles(socket: str) -> Vec<str> needs { std.sys.Clock, std.sys.Fs, std.sys.Net, std.sys.Unix, std.tasks.Tasks } fails { desktop.Error } {
    provide { niri.Ipc.Live(socket), niri.Windows.Niri("niri", "/tmp/niri-window.png") } {
        desktop.Windows.list()?.map { w => w.title.clone() }
    }
}
```
