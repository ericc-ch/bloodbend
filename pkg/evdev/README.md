# evdev

Tells how long ago someone last used a real mouse or keyboard, by reading Linux input devices. It is the Linux side of
the `desktop.Human` service, so it needs `desktop` too. The user must be able to read `/dev/input`, usually by being in
the `input` group.

```text
Dep { name: "desktop", source: .Git { url: "https://github.com/ericc-ch/bloodbend.git", rev: "COMMIT", path: "pkg/desktop" }, caps: [] }
Dep { name: "evdev", source: .Git { url: "https://github.com/ericc-ch/bloodbend.git", rev: "COMMIT", path: "pkg/evdev" }, caps: [.Clock, .Fs] }
```

`idle_ms` is in milliseconds, and is `.None` until the layer has seen input.

```blood
namespace consumer

priv fn idle(devices: str) -> Option<u64> needs { std.sys.Clock, std.sys.Fs } fails { desktop.Error } {
    provide { evdev.Human.Live(devices) } { desktop.Human.idle_ms()? }
}
```

`devices` is the folder that holds `event*`: `/dev/input`.
