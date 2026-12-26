{
  runCommand,
  bloodbend,
}:
runCommand "bloodbend-release-${bloodbend.version}" { } ''
  mkdir -p $out bloodbend
  cp ${bloodbend}/bin/bloodbend bloodbend
  cp -r ${bloodbend}/share/licenses bloodbend
  chmod -R u+w bloodbend
  tar --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner -czf $out/bloodbend-linux-x86_64.tar.gz bloodbend
''
