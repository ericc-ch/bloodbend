{
  lib,
  runCommand,
  blood,
  blood-src,
  dbus,
  git,
}:
runCommand "bloodbend-libraries"
  {
    nativeBuildInputs = [
      blood
      dbus
      git
    ];
    repository = lib.fileset.toSource {
      root = ../.;
      fileset = lib.fileset.unions [
        ../app
        ../pkg
        ../workspace.blood
      ];
    };
    consumer = ./libraries;
  }
  ''
    export HOME=$TMPDIR BLOOD_CACHE_DIR=$TMPDIR/cache BLOOD_PKG_CACHE=$TMPDIR/packages BLOOD_PKG_ALLOW_LOCAL=1
    export GIT_AUTHOR_NAME=check GIT_AUTHOR_EMAIL=check@localhost GIT_COMMITTER_NAME=check GIT_COMMITTER_EMAIL=check@localhost

    commit() {
      git -C "$1" init --quiet --initial-branch=main
      git -C "$1" add --all
      git -C "$1" commit --quiet --message=check
    }

    cp -r --no-preserve=mode $repository clone
    commit clone

    mkdir -p official/pkg
    cp -r --no-preserve=mode ${blood-src}/pkg/image official/pkg
    echo 'Workspace { members: ["pkg/*"] }' > official/workspace.blood
    commit official
    git -C official tag v${blood.version}
    export BLOOD_PKG_OFFICIAL_REPO=$PWD/official

    cp -r --no-preserve=mode $consumer project
    substituteInPlace project/package.blood --replace-fail @repository@ file://$PWD/clone
    for name in dbus fds niri evdev atspi; do
      awk -v file=project/$name '/^```blood$/{code=1;n++;next} /^```$/{code=0} code{print > (file n ".blood")}' clone/pkg/$name/README.md
    done
    flags=$(sed -n 's/^blood pkg add github:ericc-ch\/bloodbend@COMMIT //p' clone/pkg/dbus/README.md)
    revision=$(git -C clone rev-parse HEAD)

    cd project
    blood pkg add file://$TMPDIR/clone --rev $revision --name dbus $flags
    blood check

    dbus-daemon --config-file=${dbus}/share/dbus-1/session.conf --address=unix:path=$TMPDIR/bus --fork
    export DBUS_SESSION_BUS_ADDRESS=unix:path=$TMPDIR/bus

    run() {
      blood build $1.main -o $1
      ./$1 | tee output
    }
    run example_call
    grep -q '^this bus is ' output
    run example_call_all
    grep -qx 'owned by org.freedesktop.DBus' output
    run example_signal
    grep -q ' appeared or went$' output

    mkdir input
    printf '\1\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\1\0\36\0\1\0\0\0' > input/event0
    blood build example_atspi.main -o example_atspi
    ./example_atspi 2>&1 | tee output
    grep -qx "accessibility is off" output
    export INPUT_DIR=$PWD/input
    run consumer
    grep -qx 'fds: shared' output
    grep -qx 'evdev: saw input' output
    touch $out
  ''
