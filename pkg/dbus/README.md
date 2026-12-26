# dbus

A D-Bus client for Blood. Every name, type, expected reply and timeout is written out by the caller.

It is two packages:

- `dbus.protocol` (`protocol/`): names, values, the wire format and the state of a connection. Bytes go
  in, bytes and events come out. No I/O, no clock, no environment (`caps: []`).
- `dbus`: the socket, the waiting and the deadlines (`caps: [.Clock, .Env, .Net]`). `std` only.

To use it from another project, add it as a `path:` git dependency on a commit of this repository
(`dbus.protocol` comes with it):

```sh
blood pkg add github:ericc-ch/bloodbend@COMMIT --path pkg/dbus --caps .Clock,.Env,.Net
```

## Rules

- `BusName`, `ObjectPath`, `InterfaceName`, `MemberName` and `ErrorName` are types of their own. `parse`
  checks the text once and fails with `Invalid`.
- `Type` has one case per wire type, so a signature is never written as text: `[.Str]`,
  `[.Dict { key: .Str, value: .Variant }]`, `[.Array(.Struct([.Str, .Path]))]`. `Signature` is only the
  value of the wire type `g`.
- A `Value` has one variant per wire type, and `Value.Bytes` for `.Array(.Byte)`. `as_...` returns that
  type or fails with `WrongType`; it never converts, widens or looks inside a variant. `as_variant`
  unwraps one.
- `Call.get` and `Call.set` build the calls of `org.freedesktop.DBus.Properties`.
- A `Call` states its destination, path, interface, member, arguments, the types of the reply and
  the timeout. A reply of other types is `Error.WrongType`.
- A call that cannot be encoded is `Error.Refused` and nothing of it is sent.
- The timeout of each call in `call_all` counts from the start of `call_all`. At most 128 calls are
  unanswered at once, which is the limit of a system bus.
- Signals and calls to this connection come out of `next_event`, whether or not anyone asked for them
  (the bus sends `NameAcquired` to every connection). When 16384 of them wait, further ones are counted
  and reported as `Overflow`. A connection that has ended says why with `Closed`.
- The one thing answered without the caller is `org.freedesktop.DBus.Peer.Ping`, because the
  specification demands a reply. It is answered while the connection is waiting in `call`, `call_all` or
  `next_event`. Every other call is an `Event.Call` to answer with `reply` or `reply_error`.

Not supported: serving objects (properties, introspection), tracking the owner of a name, passing file
descriptors, abstract sockets and transports other than `unix:path=`.

## A call

```blood
namespace example_call

pub fn main() needs { std.sys.Clock, std.sys.Env, std.sys.Net, std.sys.Poll, std.sys.Stdio, std.sys.Unix } fails { dbus.Error, dbus.protocol.Invalid, dbus.protocol.WrongType, std.sys.IoError } {
    let bus = dbus.Connection.open(dbus.Address.session()?, std.time.seconds(5))?
    defer bus.close()
    let reply = bus.call(dbus.Call {
        destination: dbus.protocol.BusName.parse("org.freedesktop.DBus")?
        path: dbus.protocol.ObjectPath.parse("/org/freedesktop/DBus")?
        interface: dbus.protocol.InterfaceName.parse("org.freedesktop.DBus")?
        member: dbus.protocol.MemberName.parse("GetId")?
        args: []
        returns: [.Str]
        timeout: std.time.seconds(2)
    })?
    std.sys.Stdio.write_out("this bus is ${reply[0].as_str()?}\n")?
}
```

## Many calls at once

The calls are sent without waiting for each other. Each has its own result.

```blood
namespace example_call_all

priv fn owner(name: str) -> dbus.Call fails { dbus.protocol.Invalid } {
    dbus.Call {
        destination: dbus.protocol.BusName.parse("org.freedesktop.DBus")?
        path: dbus.protocol.ObjectPath.parse("/org/freedesktop/DBus")?
        interface: dbus.protocol.InterfaceName.parse("org.freedesktop.DBus")?
        member: dbus.protocol.MemberName.parse("GetNameOwner")?
        args: [.Str(name.clone())]
        returns: [.Str]
        timeout: std.time.seconds(2)
    }
}

pub fn main() needs { std.sys.Clock, std.sys.Env, std.sys.Net, std.sys.Poll, std.sys.Stdio, std.sys.Unix } fails { dbus.Error, dbus.protocol.Invalid, dbus.protocol.WrongType, std.sys.IoError } {
    let bus = dbus.Connection.open(dbus.Address.session()?, std.time.seconds(5))?
    defer bus.close()
    let results = bus.call_all([owner("org.freedesktop.DBus")?, owner("org.example.Nobody")?])
    for result in results {
        match result {
            .Ok(body) => std.sys.Stdio.write_out("owned by ${body[0].as_str()?}\n")?,
            .Err(e) => std.sys.Stdio.write_out("${e.message()}\n")?,
        }
    }
}
```

## A signal

The bus sends a signal only to those who asked for it with `add_match`.

```blood
namespace example_signal

pub fn main() needs { std.sys.Clock, std.sys.Env, std.sys.Net, std.sys.Poll, std.sys.Stdio, std.sys.Unix } fails { dbus.Error, dbus.protocol.Invalid, dbus.protocol.WrongType, std.sys.IoError } {
    let address = dbus.Address.session()?
    let bus = dbus.Connection.open(address, std.time.seconds(5))?
    defer bus.close()
    let changed = dbus.protocol.MemberName.parse("NameOwnerChanged")?
    bus.add_match(dbus.Match {
        sender: .Some(dbus.protocol.BusName.parse("org.freedesktop.DBus")?)
        path: .None
        interface: .Some(dbus.protocol.InterfaceName.parse("org.freedesktop.DBus")?)
        member: .Some(changed.clone())
        arg0: .None
    }, std.time.seconds(2))?

    let other = dbus.Connection.open(address, std.time.seconds(5))?
    defer other.close()

    loop {
        match bus.next_event(std.time.seconds(2)) {
            .Some(.Signal(signal)) => {
                if signal.member != changed { continue }
                std.sys.Stdio.write_out("${signal.args[0].as_str()?} appeared or went\n")?
                break
            }
            .Some(.Closed { why }) => fail dbus.Error.Closed(why.clone()),
            .Some(_) => continue,
            .None => break,
        }
    }
}
```

## Credit

The values, the wire format, the message and address code and the structure of the two packages come
from [dbus.blood](https://github.com/rvben/dbus.blood) by Ruben J. Jongejan, under the MIT license in
[LICENSE-dbus-blood](LICENSE-dbus-blood).
