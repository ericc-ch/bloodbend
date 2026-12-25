# Checks and builds bloodbend offline, with the pinned compiler.
{
  lib,
  stdenvNoCC,
  cacert,
  blood,
  vendor,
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

  # Blood's own packages, as package.lock pins them. After changing the lock, set
  # `outputHash` to lib.fakeHash and copy the hash that the next build prints.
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
    # The Git clones aren't reproducible, and an offline build doesn't read them.
    installPhase = ''
      rm -rf $TMPDIR/packages/git
      cp -r $TMPDIR/packages $out
    '';
    dontFixup = true;
    outputHashMode = "recursive";
    outputHash = "sha256-j9dloy36nrHEFhMxXvwZpIB2HLMj4x0iiWAv5rYkB/o=";
  };
in
stdenvNoCC.mkDerivation {
  pname = "bloodbend";
  version = "0.3.0";
  inherit src;

  nativeBuildInputs = [ blood ];

  configurePhase = ''
    cp -r ${vendor} vendor
    export HOME=$TMPDIR BLOOD_CACHE_DIR=$TMPDIR/cache BLOOD_OFFLINE=1
    export BLOOD_PKG_CACHE=$TMPDIR/packages
    cp -r ${packages} $BLOOD_PKG_CACHE
    chmod -R u+w $BLOOD_PKG_CACHE
  '';

  doCheck = true;
  checkPhase = ''
    blood check
    # Lint exits with success when all it has is advice, so this looks for the zero.
    blood lint --dead app pkg/* | tee lint.txt
    grep -qx "ok: 0 lint findings" lint.txt
  '';

  buildPhase = ''
    blood build bloodbend.main -o bloodbend
  '';

  installPhase = ''
    install -Dm755 -t $out/bin bloodbend
  '';

  meta = {
    description = "Computer use for Wayland";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "bloodbend";
  };
}
