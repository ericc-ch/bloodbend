{
  lib,
  runCommand,
  writeText,
  python3,
  dbus,
  blood,
}:
let
  python = python3.withPackages (packages: [ packages.jeepney ]);
  busConfig = writeText "bus.conf" ''
    <!DOCTYPE busconfig PUBLIC "-//freedesktop//DTD D-Bus Bus Configuration 1.0//EN" "http://www.freedesktop.org/standards/dbus/1.0/busconfig.dtd">
    <busconfig>
      <type>session</type>
      <listen>unix:tmpdir=/tmp</listen>
      <policy context="default">
        <allow send_destination="*" eavesdrop="true"/>
        <allow eavesdrop="true"/>
        <allow own="*"/>
      </policy>
    </busconfig>
  '';
in
runCommand "bloodbend-dbus-check"
  {
    nativeBuildInputs = [
      blood
      dbus
      python
    ];
    src = lib.fileset.toSource {
      root = ../.;
      fileset = lib.fileset.unions [
        ../pkg/dbus
        ../pkg/dbus-test
      ];
    };
  }
  ''
    export HOME=$TMPDIR BLOOD_CACHE_DIR=$TMPDIR/cache BLOOD_OFFLINE=1
    cp -r --no-preserve=mode $src work
    cd work
    echo 'Workspace { members: ["pkg/**"], toolchain: "${blood.version}" }' > workspace.blood
    awk -v dir=pkg/dbus-test '
      /^```blood$/ { n++; on = 1; next }
      /^```$/ { on = 0 }
      on { print > (dir "/example" n ".blood") }
    ' pkg/dbus/README.md

    blood check
    blood lint --dead pkg/* | tee lint.txt
    grep -qx "ok: 0 lint findings" lint.txt
    blood build dbus_check.main -o check
    for example in example_call example_call_all example_signal; do
      blood build $example.main -o $example
    done

    mkfifo address
    dbus-daemon --config-file=${busConfig} --nofork --print-address=3 3>address &
    daemon=$!
    export DBUS_SESSION_BUS_ADDRESS=$(head -n1 address)
    export DBUS_SYSTEM_BUS_ADDRESS=$DBUS_SESSION_BUS_ADDRESS

    for example in example_call example_call_all example_signal; do
      timeout 30 ./$example
    done

    mkfifo peer
    python -I $src/pkg/dbus-test/peer.py "$DBUS_SESSION_BUS_ADDRESS" $daemon >peer &
    exec 4<peer
    read -r ready <&4
    timeout 120 ./check
    wait
    touch $out
  ''
