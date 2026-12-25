# Checks, tests and builds bloodbend offline, with the pinned compiler.
{
  lib,
  stdenvNoCC,
  cacert,
  blood,
}:
let
  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [
      ../app
      ../pkg
      ../workspace.blood
      ../package.lock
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
    outputHash = "sha256-AyCGbhfHzCWn9KM2NPZ/ldNMB5AIwZTY6ogsgP68oG0=";
  };
in
stdenvNoCC.mkDerivation {
  pname = "bloodbend";
  version = "0.2.0";
  inherit src;

  nativeBuildInputs = [ blood ];

  configurePhase = ''
    export HOME=$TMPDIR BLOOD_CACHE_DIR=$TMPDIR/cache BLOOD_OFFLINE=1
    export BLOOD_PKG_CACHE=$TMPDIR/packages
    cp -r ${packages} $BLOOD_PKG_CACHE
    chmod -R u+w $BLOOD_PKG_CACHE
  '';

  doCheck = true;
  checkPhase = ''
    blood check
    blood lint
    blood test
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
