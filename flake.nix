{
  description = "bloodbend: computer use for Wayland, written in Blood";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/23bf3288d87fd6d46b0f2ef6e7050b770839f5d6";
    blood-src = {
      url = "github:anomalyco/blood/v0.0.29";
      flake = false;
    };
    psychoscript-src = {
      url = "github:anomalyco/psychoscript/336a8a58be83523a3045b5095ba48cc81cdfa249";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      blood-src,
      psychoscript-src,
      ...
    }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      blood = pkgs.callPackage ./nix/blood.nix { inherit blood-src; };
      wlandr = pkgs.callPackage ./nix/wlandr.nix { };
      vendor = pkgs.callPackage ./nix/vendor.nix { inherit blood-src psychoscript-src wlandr; };
      bloodbend = pkgs.callPackage ./nix/bloodbend.nix {
        inherit
          blood
          blood-src
          psychoscript-src
          vendor
          wlandr
          ;
        commit = self.shortRev or self.dirtyShortRev or "unknown";
      };
      lint-comments = pkgs.callPackage ./nix/lint-comments.nix { inherit blood blood-src; };
      sanitized = bloodbend.overrideAttrs {
        pname = "bloodbend-asan";
        buildPhase = "blood build bloodbend.main --dev --asan -o bloodbend";
      };
      desktopWith =
        bloodbend:
        pkgs.writeShellApplication {
          name = "bloodbend-desktop";
          runtimeInputs = [
            bloodbend
            pkgs.cage
            pkgs.dbus
            pkgs.niri
            pkgs.gnugrep
            pkgs.util-linux
          ];
          runtimeEnv = {
            BUS_CONFIG = pkgs.writeText "bus.conf" ''
              <!DOCTYPE busconfig PUBLIC "-//freedesktop//DTD D-Bus Bus Configuration 1.0//EN" "http://www.freedesktop.org/standards/dbus/1.0/busconfig.dtd">
              <busconfig>
                <type>session</type>
                <listen>unix:tmpdir=/tmp</listen>
                <servicedir>${pkgs.at-spi2-core}/share/dbus-1/services</servicedir>
                <policy context="default">
                  <allow send_destination="*" eavesdrop="true"/>
                  <allow eavesdrop="true"/>
                  <allow own="*"/>
                </policy>
              </busconfig>
            '';
            NIRI_CONFIG = ./nix/desktop.kdl;
            XDG_DATA_DIRS = pkgs.lib.makeSearchPath "share" [
              pkgs.at-spi2-core
              pkgs.gnome-text-editor
            ];
          };
          excludeShellChecks = [ "SC2329" ];
          text = builtins.readFile ./nix/desktop.sh;
        };
      e2ePartsWith =
        bloodbend:
        let
          part =
            name: topics:
            pkgs.writeShellApplication {
              name = "bloodbend-e2e-${name}";
              runtimeInputs = [
                bloodbend
                (desktopWith bloodbend)
                pkgs.chromium
                pkgs.firefox
                pkgs.glib
                pkgs.gnome-calculator
                pkgs.gnome-text-editor
                pkgs.gtk4.dev
                pkgs.hyprland
                pkgs.mesa-demos
                pkgs.niri
                pkgs.sway-unwrapped
                pkgs.wev
                pkgs.xwayland
                pkgs.xwayland-satellite
                pkgs.zenity
              ];
              runtimeEnv.EXAMPLES = ./examples;
              excludeShellChecks = [ "SC1091" ];
              text =
                pkgs.lib.concatMapStrings (topic: builtins.readFile ./nix/e2e/${topic}.sh) ([ "setup" ] ++ topics)
                + "\necho \"$checks\"\n";
            };
        in
        builtins.mapAttrs part {
          apps = [
            "help"
            "calculator"
            "launch"
            "x11"
          ];
          browsers = [
            "background"
            "chromium"
            "firefox"
          ];
          compositors = [
            "compositor"
            "examples"
            "tabs"
          ];
          input = [
            "typing"
            "mouse"
            "keyboard"
            "execute"
            "holding"
            "coverage"
            "gtk"
            "reading"
            "stop"
            "daemon"
          ];
          niri = [
            "niri"
            "isolated"
          ];
          sway = [ "sway" ];
          hyprland = [ "hyprland" ];
        };
      e2e = pkgs.writeShellApplication {
        name = "bloodbend-e2e";
        runtimeInputs = builtins.attrValues (e2ePartsWith bloodbend);
        text = builtins.readFile ./nix/e2e.sh;
      };
    in
    {
      packages.${system} = {
        inherit
          blood
          bloodbend
          wlandr
          ;
        desktop = desktopWith bloodbend;
        inherit e2e;
        default = bloodbend;
        release = pkgs.callPackage ./nix/release.nix { inherit bloodbend; };
        ci-cache = pkgs.linkFarm "bloodbend-ci-cache" {
          inherit blood lint-comments wlandr;
          blood-src = blood-src.outPath;
          psychoscript-src = psychoscript-src.outPath;
        };
      };

      checks.${system} =
        pkgs.lib.mapAttrs' (part: script: {
          name = "vm-${part}";
          value = pkgs.callPackage ./nix/niri-vm.nix {
            bloodbend = sanitized;
            name = "bloodbend-${part}";
            packages = [ ];
            script = ''
              print(alice("systemd-run --user --wait --pipe -E WLR_RENDERER=pixman ${pkgs.lib.getExe script}"))
            '';
          };
        }) (removeAttrs (e2ePartsWith sanitized) [ "hyprland" ])
        // {
          inherit bloodbend;
          lint = bloodbend.overrideAttrs {
            pname = "bloodbend-lint";
            buildPhase = ''
              blood check
              blood lint --dead app pkg/* | tee lint.txt
              grep -qx "ok: 0 lint findings" lint.txt
            '';
            installPhase = "touch $out";
          };
          dbus = pkgs.callPackage ./nix/dbus-test.nix { inherit blood; };
          wayland = pkgs.callPackage ./nix/wayland-test.nix { inherit bloodbend; };
          comments = pkgs.runCommand "bloodbend-lint-comments" { nativeBuildInputs = [ lint-comments ]; } ''
            lint-comments ${./.}
            touch $out
          '';
          vm = pkgs.callPackage ./nix/vm.nix { bloodbend = sanitized; };
          vm-hyprland = pkgs.callPackage ./nix/hyprland-vm.nix { bloodbend = sanitized; };
          nix =
            pkgs.runCommand "bloodbend-nix-lint"
              {
                nativeBuildInputs = [
                  pkgs.deadnix
                  pkgs.nixfmt
                  pkgs.statix
                ];
              }
              ''
                cd ${
                  pkgs.lib.fileset.toSource {
                    root = ./.;
                    fileset = pkgs.lib.fileset.unions [
                      ./flake.nix
                      ./nix
                    ];
                  }
                }
                nixfmt --check flake.nix nix/*.nix
                statix check .
                deadnix --fail .
                touch $out
              '';
        };

      devShells.${system}.default = pkgs.mkShell {
        packages = [
          blood
          lint-comments
          pkgs.xwayland-satellite
        ];
        shellHook = ''
          root=$(git rev-parse --show-toplevel)
          rm -rf "$root/vendor"
          cp -r --no-preserve=mode ${vendor} "$root/vendor"
        '';
      };

      homeModules.default = {
        home.packages = [ bloodbend ];
        systemd.user.services.bloodbend = {
          Unit = {
            Description = "bloodbend computer-use daemon";
            After = [ "graphical-session.target" ];
          };
          Service = {
            ExecStart = "${bloodbend}/bin/bloodbend daemon start";
            Restart = "on-failure";
            RestartSec = 1;
          };
          Install.WantedBy = [ "graphical-session.target" ];
        };
      };

      formatter.${system} = pkgs.nixfmt;
    };
}
