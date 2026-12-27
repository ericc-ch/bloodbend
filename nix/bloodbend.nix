{
  lib,
  stdenvNoCC,
  symlinkJoin,
  cacert,
  musl,
  blood,
  blood-src,
  psychoscript-src,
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
      ../LICENSE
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
    outputHash = "sha256-VGLCgb2zABe4OJi/JaI+yjvECO8nXQ+SBVDycbExIxU=";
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
    substituteInPlace app/main.blood --replace-fail 'COMMIT: str = "unknown"' 'COMMIT: str = "${commit}"'
  '';

  configurePhase = ''
    cp -r ${vendor} vendor
    export HOME=$TMPDIR BLOOD_CACHE_DIR=$TMPDIR/cache BLOOD_OFFLINE=1
    export BLOOD_PKG_CACHE=$TMPDIR/packages
    cp -r ${packages} $BLOOD_PKG_CACHE
    chmod -R u+w $BLOOD_PKG_CACHE
  '';

  env = {
    BLOOD_CPU = "generic";
    BLOOD_MUSL_SYSROOT = symlinkJoin {
      name = "musl-sysroot";
      paths = [
        musl.dev
        musl.out
      ];
    };
  };

  preBuildPhases = [ "lintPhase" ];
  lintPhase = ''
    blood check
    blood lint --dead app pkg/* | tee lint.txt
    grep -qx "ok: 0 lint findings" lint.txt
  '';

  buildPhase = ''
    blood build bloodbend.main --target x86_64-unknown-linux-musl -o bloodbend
  '';

  installPhase = ''
    install -Dm755 -t $out/bin bloodbend
    install -Dm644 -t $out/share/licenses/bloodbend LICENSE pkg/dbus/LICENSE-dbus-blood
    install -Dm644 -t $out/share/licenses/blood ${blood-src}/{LICENSE,THIRD-PARTY-NOTICES.md,UNICODE-LICENSE.txt}
    install -Dm644 -t $out/share/licenses/psychoscript ${psychoscript-src}/LICENSE
    install -Dm644 -t $out/share/licenses/wlandr vendor/wlandr/LICENSE
    echo "The source code of the wlandr inside bloodbend: ${wlandr.src.url}" > $out/share/licenses/wlandr/SOURCE
    mkdir $out/share/licenses/musl
    tar -xzf ${musl.src} --strip-components=1 -C $out/share/licenses/musl musl-${musl.version}/COPYRIGHT
  '';

  meta = {
    description = "Computer use for Wayland";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "bloodbend";
  };
}
