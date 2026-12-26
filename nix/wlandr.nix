{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  zig_0_16,
}:
stdenvNoCC.mkDerivation {
  pname = "wlandr";
  version = "0.1.0-e72f4c9";
  src = fetchFromGitHub {
    owner = "pithings";
    repo = "wland";
    rev = "e72f4c9c7577b7549a80096d028f5d255aa86df0";
    hash = "sha256-VKjgZQ1pOOgSWhCQ+2tDEZmdn+LFW/ywPybAm0bRWaM=";
  };
  nativeBuildInputs = [ zig_0_16 ];

  buildPhase = ''
    export ZIG_GLOBAL_CACHE_DIR=$TMPDIR/zig ZIG_LOCAL_CACHE_DIR=$TMPDIR/zig-local
    zig build release -Dversion=$version --color off
  '';

  installPhase = ''
    install -Dm755 zig-out/release/wlandr-linux-x64 $out/bin/wlandr
    install -Dm644 -t $out/share/licenses/wlandr LICENSE
  '';

  meta = {
    description = "Headless Wayland compositor that streams its windows";
    homepage = "https://github.com/pithings/wland";
    license = lib.licenses.mpl20;
    platforms = [ "x86_64-linux" ];
    mainProgram = "wlandr";
  };
}
