{
  lib,
  stdenvNoCC,
  cacert,
  xwayland-satellite,
  blood,
  vendor,
  wlandr,
  commit,
}:
let
  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [
      ../app
      ../pkg
      ../workspace.blood
      ../package.lock
      ../blood-lint.json
    ];
  };

  packages = stdenvNoCC.mkDerivation {
    name = "bloodbend-packages";
    inherit src;
    nativeBuildInputs = [
      blood
      cacert
    ];
    buildPhase = ''
      cp -r ${vendor} vendor
      export HOME=$TMPDIR BLOOD_CACHE_DIR=$TMPDIR/cache BLOOD_PKG_CACHE=$TMPDIR/packages
      blood pkg fetch
    '';
    installPhase = ''
      rm -rf $TMPDIR/packages/git
      cp -r $TMPDIR/packages $out
    '';
    dontFixup = true;
    outputHashMode = "recursive";
    outputHash = "sha256-YqnzudA6sj+jUfdsiNDohs1zionwkI9NiABbqEbIh28=";
  };
in
stdenvNoCC.mkDerivation {
  pname = "bloodbend";
  version = builtins.head (
    builtins.match ".*const VERSION: str = \"([^\"]+)\".*" (builtins.readFile ../app/main.blood)
  );
  inherit src;

  nativeBuildInputs = [ blood ];

  postPatch = ''
    substituteInPlace app/main.blood \
      --replace-fail 'COMMIT: str = "unknown"' 'COMMIT: str = "${commit}"' \
      --replace-fail 'WLANDR: str = "wlandr"' 'WLANDR: str = "${lib.getExe wlandr}"' \
      --replace-fail 'XWAYLAND_SATELLITE: str = "auto"' 'XWAYLAND_SATELLITE: str = "${lib.getExe xwayland-satellite}"'
  '';

  configurePhase = ''
    cp -r ${vendor} vendor
    export HOME=$TMPDIR BLOOD_CACHE_DIR=$TMPDIR/cache BLOOD_OFFLINE=1
    export BLOOD_PKG_CACHE=$TMPDIR/packages
    cp -r ${packages} $BLOOD_PKG_CACHE
    chmod -R u+w $BLOOD_PKG_CACHE
  '';

  preBuildPhases = [ "lintPhase" ];
  lintPhase = ''
    blood check
    blood lint --dead app pkg/* | tee lint.txt
    grep -qx "ok: 0 lint findings" lint.txt
  '';

  buildPhase = ''
    blood build bloodbend.main -o bloodbend
  '';

  installPhase = ''
    install -Dm755 -t $out/bin bloodbend
    install -Dm644 -t $out/share/licenses/bloodbend pkg/dbus/LICENSE-dbus-blood
  '';

  meta = {
    description = "Computer use for Wayland";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "bloodbend";
  };
}
