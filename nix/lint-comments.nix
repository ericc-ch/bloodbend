{
  ast-grep,
  blood,
  blood-src,
  formats,
  runCommand,
  tree-sitter,
  writeShellApplication,
}:
let
  grammar = tree-sitter.buildGrammar {
    language = "blood";
    inherit (blood) version;
    src = "${blood-src}/editors/tree-sitter";
    generate = true;
  };
  sgconfig = (formats.yaml { }).generate "sgconfig.yml" {
    ruleDirs = [ "rules" ];
    customLanguages.blood = {
      libraryPath = "${grammar}/parser";
      extensions = [ "blood" ];
    };
  };
  config = runCommand "bloodbend-lint-comments" { } ''
    install -D ${sgconfig} $out/sgconfig.yml
    install -D ${./lint-comments.yml} $out/rules/no-comments.yml
  '';
in
writeShellApplication {
  name = "lint-comments";
  runtimeInputs = [ ast-grep ];
  text = ''ast-grep scan --config ${config}/sgconfig.yml --custom-languages allow --no-ignore hidden "$@"'';
}
