import os
import signal
import sys

from jeepney import DBusAddress, HeaderFields, MessageType, new_error, new_method_call, new_method_return, new_signal
from jeepney.bus_messages import message_bus
from jeepney.io.blocking import open_dbus_connection
from jeepney.low_level import Endianness

EVERYTHING = "ybnqiuxtdsogaya(su)a{sv}av(ii)vasa{us}aai"
VALUES = (
    200,
    True,
    -2,
    65535,
    -3,
    4000000000,
    -5000000000,
    18000000000000000000,
    1.5,
    "h\u00e9llo",
    "/a/b",
    "a{sv}",
    b"\x00\x01\xff",
    [("x", 1), ("y", 2)],
    {"k": ("i", -1), "l": ("as", ["a"])},
    [("s", "x"), ("v", ("u", 7))],
    (1, -1),
    ("(ii)", (2, 3)),
    [],
    {},
    [[1], [], [2, 3]],
)

bus = sys.argv[1]
daemon = int(sys.argv[2])
conn = open_dbus_connection(bus)
conn.send_and_get_reply(message_bus.RequestName("test.Peer"))
emitter = DBusAddress("/test", interface="test.Signals")
later = []


def answer(call, signature="", body=(), endian=Endianness.little):
    reply = new_method_return(call, signature or None, body)
    reply.header.endianness = endian
    conn.send(reply)


def refuse(call, text):
    conn.send(new_error(call, "test.Error.Refused", "s", (text,)))


def call_back(sender, interface, member, signature=None, body=()):
    message = new_method_call(DBusAddress("/back", bus_name=sender, interface=interface), member, signature, body)
    serial = next(conn.outgoing_serial)
    conn.send(message, serial=serial)
    while True:
        reply = conn.receive(timeout=5)
        if reply.header.fields.get(HeaderFields.reply_serial) == serial:
            return reply


print("ready", flush=True)
while True:
    call = conn.receive()
    if call.header.message_type != MessageType.method_call:
        continue
    fields = call.header.fields
    member = fields.get(HeaderFields.member)
    sender = fields.get(HeaderFields.sender)
    signature = fields.get(HeaderFields.signature, "")
    if member == "Everything":
        answer(call, EVERYTHING, VALUES)
    elif member == "EverythingBig":
        answer(call, EVERYTHING, VALUES, Endianness.big)
    elif member == "Check":
        if signature == EVERYTHING and call.body == VALUES:
            answer(call)
        else:
            refuse(call, f"got {signature} {call.body!r}")
    elif member == "Get":
        answer(call, "v", (("s", ".".join(call.body)),))
    elif member == "Set":
        if call.body == ("test.Peer", "Colour", ("s", "red")):
            answer(call)
        else:
            refuse(call, f"got {call.body!r}")
    elif member == "Echo":
        answer(call, signature, call.body)
    elif member == "Fail":
        refuse(call, "as asked")
    elif member == "Later":
        later.append(call)
    elif member == "Release":
        for held in later:
            answer(held, "s", ("late",))
        later.clear()
        answer(call)
    elif member == "Emit":
        count, big = call.body
        for i in range(count):
            message = new_signal(emitter, "Tick", "us", (i, "tick"))
            if big:
                message.header.endianness = Endianness.big
            conn.send(message)
        answer(call)
    elif member == "PingMe":
        reply = call_back(sender, "org.freedesktop.DBus.Peer", "Ping")
        answer(call, "b", (reply.header.message_type == MessageType.method_return,))
    elif member == "CallMe":
        answer(call)
        first = call_back(sender, "test.Back", "Hello", "s", ("hi",))
        second = call_back(sender, "test.Back", "Refuse")
        outcome = (first.body[0], second.header.fields.get(HeaderFields.error_name, ""), second.body[0])
    elif member == "Outcome":
        answer(call, "sss", outcome)
    elif member == "Stop":
        os.kill(daemon, signal.SIGKILL)
        break
    else:
        refuse(call, f"no method {member}")
