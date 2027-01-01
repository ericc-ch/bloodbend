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
  version = "0.0.29";

  src = fetchurl {
    url = "https://github.com/anomalyco/blood/releases/download/v${finalAttrs.version}/blood-${finalAttrs.version}-linux-x86_64.tar.gz";
    sha256 = "9b79537d6096747979ea1d63d92a14aacd4a041ab8e1b4c6e8e74329ab421083";
  };
  sourceRoot = ".";

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
  ];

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
