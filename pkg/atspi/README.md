# atspi

A client for AT-SPI, the accessibility interface of Linux desktops: which applications and windows describe
themselves, what is in a window, pressing a control, writing into a field and moving the keyboard to one. It
knows nothing about the window manager or about bloodbend. `caps: [.Clock, .Env, .Net]`, on top of
[`dbus`](../dbus/README.md).

To use it from another project, add it as a `path:` git dependency on a commit of this repository. It brings
`dbus`; a program that names the session bus, as the example does, depends on `dbus` itself too, at the same
commit:

```sh
blood pkg add github:ericc-ch/bloodbend@COMMIT --path pkg/atspi --caps .Clock,.Env,.Net
blood pkg add github:ericc-ch/bloodbend@COMMIT --path pkg/dbus --caps .Clock,.Env,.Net
```

## Rules

- `Client.open` takes the session bus and a timeout. The timeout is how long the application may take to
  answer up to 128 questions, not a limit on the whole `read`: a large window on a slow machine takes as long
  as it needs, and an application that stops answering fails after the timeout. Open a client for one piece
  of work and `close` it.
- `enable` sets `org.a11y.Status.IsEnabled`. Applications that were already running may need a restart.
- An `Object` is a bus name and a path. It is only as alive as the application: a control can be gone by the
  time it is used. `identify` returns the role and name it has now, or `.None` if it doesn't answer.
- `read` returns the objects below the ones given, level by level, with `children` as indices into `nodes`.
  Objects that are neither showing nor visible are left out with everything below them, as are objects that
  don't answer.
- `Limits` bounds the nodes and the depth of one `read`. If either is reached, `Tree.cut` says which.
- `name` is the object's name, or for some controls the text of its labels. `text` is filled for fields, and
  for prose that has no name and no text children. Both are whole, however long.
- `role` is an enum and is what to compare. `role_name` is the application's word for it, for showing.
- `press` picks an action by its non-localized name, from a list of those that mean "press". With none it
  fails with `CannotPress`, which carries the names the control has.
- `set_text` returns `false` if the control didn't take the text.
- `focus` returns once the control says it is focused, and otherwise fails with `CannotFocus`.
- Failures are `atspi.Error`. A desktop without an accessibility bus is `Error.Off`.
- `Client.spot` gives the middle of an element inside its window, and the size the application says that window has. It asks
  the application which element is at that point, and fails with `Covered` if it's another one. Compare the size with the
  window on the screen before you use the point: some toolkits count the shadow too.

## Limits

- An application describes what it chooses to. Names can be empty, states stale or never set, and a press or
  a write can be accepted and do nothing. Read again to see what happened.
- Chromium and Electron build a page's tree only after they are first asked, so the first `read` can hold the
  window's own controls and no page. They also don't say which of their windows is focused, and their fields
  don't take `set_text`.
- GTK 4 doesn't let another program move the keyboard: `focus` fails with `CannotFocus`.
- GTK 4 also names things on hidden tabs when asked what is at a position. `spot` skips what GTK doesn't list as a child
  of the window. GTK can also miss an open popup there, and `spot` then takes the control below it.
- A Flatpak application reaches the bus through a proxy, so `Application.pid` is the proxy's process and not
  the one its window belongs to.
- There are no events: nothing tells you that a window changed. There is no matching of AT-SPI windows to
  windows of the compositor; `Window` has a title and states to do that with.

## The windows and one tree

```blood
namespace example_atspi

priv fn show(tree: atspi.Tree, at: u64) needs { std.sys.Stdio } fails { std.sys.IoError } {
    let node = tree.nodes[at]
    let indent = "  ".repeat(node.depth.to_u64())
    std.sys.Stdio.write_out("$indent${node.role_name} \"${node.name}\" ${node.text}\n")?
    for child in node.children { show(tree, child)? }
}

priv fn list(session: dbus.Address) needs { std.sys.Clock, std.sys.Env, std.sys.Net, std.sys.Poll, std.sys.Stdio, std.sys.Unix } fails { atspi.Error, std.sys.IoError } {
    let client = atspi.Client.open(session, std.time.seconds(10))?
    defer client.close()
    let windows: Vec<atspi.Window> = []
    for app in client.applications(.None)? {
        for window in client.windows_of(app)? {
            std.sys.Stdio.write_out("${app.pid} ${app.toolkit}: ${window.title}\n")?
            windows.push(window.clone())
        }
    }
    if windows.is_empty() { return }
    let tree = client.read([windows[0].object.clone()], atspi.Limits { nodes: 500, depth: 40 })?
    for i in 0..tree.nodes.len() {
        if tree.nodes[i].depth == 0 { show(tree, i)? }
    }
    if tree.cut.is_some() { std.sys.Stdio.write_out("(not all of it)\n")? }
}

pub fn main() needs { std.sys.Clock, std.sys.Env, std.sys.Net, std.sys.Poll, std.sys.Stdio, std.sys.Unix } fails { dbus.Error } {
    let session = dbus.Address.session()?
    try { list(session)? } catch {
        std.sys.IoError { path, kind } => std.sys.Stdio.eprintln("$path: $kind")
        e => std.sys.Stdio.eprintln(e.message())
    }
}
```
