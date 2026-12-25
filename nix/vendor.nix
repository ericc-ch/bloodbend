# WORKAROUND: Blood can't fetch psychoscript until its manifest says `source: .Blood` for regex; then make it a Git dependency in app/package.blood and delete this file. https://github.com/anomalyco/psychoscript/blob/336a8a58be83523a3045b5095ba48cc81cdfa249/blood/psychoscript/package.blood
{
  runCommand,
  blood-src,
  psychoscript-src,
}:
runCommand "bloodbend-vendor" { } ''
  mkdir -p $out/psychoscript
  cp -r ${psychoscript-src}/blood/psychoscript/{package.blood,src} $out/psychoscript
  cp -r ${blood-src}/pkg/regex $out/regex
  chmod -R u+w $out
  echo 'Package { name: "regex", caps: [] }' > $out/regex/package.blood
  find $out -name '*_tests.blood' -delete
''
