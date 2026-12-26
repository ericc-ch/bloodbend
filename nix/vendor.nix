# WORKAROUND: Blood can't fetch psychoscript until its manifest says `source: .Blood` for regex; then make it a Git dependency in app/package.blood and delete this file. https://github.com/anomalyco/psychoscript/blob/336a8a58be83523a3045b5095ba48cc81cdfa249/blood/psychoscript/package.blood
{
  runCommand,
  zstd,
  blood-src,
  psychoscript-src,
  wlandr,
}:
runCommand "bloodbend-vendor" { nativeBuildInputs = [ zstd ]; } ''
  mkdir -p $out/psychoscript
  cp -r ${psychoscript-src}/blood/psychoscript/{package.blood,src} $out/psychoscript
  cp -r ${blood-src}/pkg/regex $out/regex
  chmod -R u+w $out
  echo 'Package { name: "regex", caps: [] }' > $out/regex/package.blood

  mkdir $out/wlandr
  cp ${wlandr}/share/licenses/wlandr/LICENSE $out/wlandr
  echo 'Package { name: "wlandr", caps: [] }' > $out/wlandr/package.blood
  {
    echo 'namespace wlandr'
    echo
    echo 'pub const VERSION: str = "${wlandr.version}"'
    echo "pub const SIZE: u64 = $(stat --format=%s ${wlandr}/bin/wlandr)"
    echo "pub const ZSTD_BASE64: str = \"$(zstd --ultra -22 --stdout ${wlandr}/bin/wlandr | base64 --wrap=0)\""
  } > $out/wlandr/wlandr.blood

  find $out -name '*_tests.blood' -delete
''
