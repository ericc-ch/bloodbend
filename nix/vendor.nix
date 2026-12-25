# Psychoscript and the regex package it needs, as members of our workspace.
#
# WORKAROUND: Blood can't fetch psychoscript itself. Its manifest takes regex from its own workspace,
# which psychoscript's repository doesn't have. Once it says `source: .Blood`, make it a Git
# dependency in app/package.blood and delete this file.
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
  # The tests need packages that programs don't.
  find $out -name '*_tests.blood' -delete
''
