# The release compiler, patched to run on NixOS.
#
# A std-store is sealed to one exact compiler binary. Patching the interpreter
# changes the binary, so the release's std-store is dropped and sealed again
# from the source of the same version.
{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  clang,
  git,
  blood-src,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "blood";
  version = "0.0.23";

  src = fetchurl {
    url = "https://github.com/anomalyco/blood/releases/download/v${finalAttrs.version}/blood-${finalAttrs.version}-linux-x86_64.tar.gz";
    sha256 = "22bc7b4896607dfc0d69dab91db54416b94367b81646e77d12054f682866ec9a";
  };
  sourceRoot = ".";

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
  ];

  # Nothing may touch the binary after the std-store is sealed to it.
  dontAutoPatchelf = true;
  dontPatchELF = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    install -Dm755 -t $out/libexec/blood blood
    autoPatchelf $out/libexec/blood

    cp -r ${blood-src} $TMPDIR/blood-src
    chmod -R u+w $TMPDIR/blood-src
    (
      cd $TMPDIR/blood-src
      export HOME=$TMPDIR BLOOD_CACHE_DIR=$TMPDIR/cache BLOOD_CC=${lib.getExe clang}
      $out/libexec/blood/blood build --std-store $out/libexec/blood/std-store
    )

    makeWrapper $out/libexec/blood/blood $out/bin/blood \
      --set BLOOD_CC ${lib.getExe clang} \
      --set BLOOD_TOOLCHAIN_AUTO 0 \
      --prefix PATH : ${lib.makeBinPath [ git ]}

    runHook postInstall
  '';

  meta = {
    description = "Compiler for the Blood language";
    homepage = "https://blood-lang.org";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "blood";
  };
})
