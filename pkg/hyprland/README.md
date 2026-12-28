# hyprland

Windows and outputs of the [Hyprland](https://hypr.land) compositor, over its IPC socket: list, focus, close, launch and take
a window's picture. It is the Hyprland side of the `desktop.Windows` and `desktop.Lock` services, so it needs `desktop` too. It
also starts a Hyprland, as a window in another compositor.

`hyprland.Instance { name, pid, display, socket }` holds the name that its window ids start with, as in `hyprland:18000000`, its
process, its Wayland socket and its IPC socket. `hyprland.instance_of` finds it for a running process.
`hyprland.Windows.Hyprland` takes it, whose it is, and a file that `launch` may write a script to.

```blood
namespace consumer

priv fn window_titles(at: hyprland.Instance) -> Vec<str> needs { fds.Fds, std.sys.Fs, std.sys.Net, std.sys.Unix, std.tasks.Tasks } fails { desktop.Error } {
    provide { hyprland.Windows.Hyprland(at, .TheUsers, "/tmp/hyprland-launch") } {
        desktop.Windows.list()?.map { w => w.title.clone() }
    }
}
```

- It needs Hyprland 0.55 or newer with a Lua configuration, because it sends its commands as Lua.
- Hyprland can't start without a GPU, or without a screen. It also ends at once inside a sway or a wland, which lack
  protocols that it needs.
- Hyprland first tries to take over the computer's own screen and only then opens as a window. `hyprland.run` sets
  `LIBSEAT_BACKEND=none`, which leaves it only the window.
