# fds

Anonymous shared memory (`memfd_create`) and sending a file descriptor over a Unix socket (`SCM_RIGHTS`), which Blood's
standard library can't do yet. Linux only. It calls libc.

```text
Dep { name: "fds", source: .Git { url: "https://github.com/ericc-ch/bloodbend.git", rev: "COMMIT", path: "pkg/fds" }, caps: [.Fs, .Net], allow_ffi: true }
```

Provide `fds.Sys` and `fds.Fds.Live` in `main`. A program can only provide `fds.Sys` when `fds` is its own dependency,
also when another package, such as `wayland`, already brings it.

```blood
namespace consumer

priv fn through_memory(text: str) -> str needs { fds.Fds, std.sys.Fs } fails { std.sys.IoError } {
    let memory = fds.Fds.memory(text.len())?
    defer std.sys.Fs.close_quiet(move memory)
    std.sys.Fs.write_all(memory, std.bytes.of_str(text))?
    let read = std.sys.Fs.read_exact_at(memory, 0, text.len())?
    std.text.from_utf8_slice(read) catch { std.Malformed { .. } => "" }
}
```

`fds.Fds.send(socket, bytes, descriptor)` sends the bytes with the descriptor. Nothing here receives descriptors.
