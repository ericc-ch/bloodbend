{
  description = "bloodbend: computer use for Wayland, written in Blood";

  inputs = {
    # The revision ~/nixos-config uses, so both share one glibc and one Clang.
    nixpkgs.url = "github:nixos/nixpkgs/23bf3288d87fd6d46b0f2ef6e7050b770839f5d6";
    # Keep this tag, nix/blood.nix and `toolchain` in workspace.blood in step.
    blood-src = {
      url = "github:anomalyco/blood/v0.0.23";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      blood-src,
    }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      blood = pkgs.callPackage ./nix/blood.nix { inherit blood-src; };
      bloodbend = pkgs.callPackage ./nix/bloodbend.nix { inherit blood; };
      desktop = pkgs.writeShellApplication {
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
              <!-- bloodbend-desktop says where to listen. -->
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
        };
        text = builtins.readFile ./nix/desktop.sh;
      };
      e2e = pkgs.writeShellApplication {
        name = "bloodbend-e2e";
        runtimeInputs = [
          bloodbend
          desktop
          pkgs.gnome-calculator
          pkgs.wev
          pkgs.zenity
        ];
        text = builtins.readFile ./nix/e2e.sh;
      };
    in
    {
      packages.${system} = {
        inherit
          blood
          bloodbend
          desktop
          e2e
          ;
        default = bloodbend;
      };

      checks.${system} = {
        # Runs Blood's check and lint before it builds the binary.
        inherit bloodbend;
        vm = pkgs.callPackage ./nix/vm.nix { inherit bloodbend e2e; };
      };

      devShells.${system}.default = pkgs.mkShell { packages = [ blood ]; };

      # Runs the daemon inside the niri session, so it inherits NIRI_SOCKET and WAYLAND_DISPLAY.
      homeModules.default = {
        home.packages = [ bloodbend ];
        systemd.user.services.bloodbend = {
          Unit = {
            Description = "bloodbend computer-use daemon";
            PartOf = [ "niri.service" ];
            After = [ "niri.service" ];
          };
          Service = {
            ExecStart = "${bloodbend}/bin/bloodbend serve";
            Restart = "on-failure";
          };
          Install.WantedBy = [ "niri.service" ];
        };
      };

      formatter.${system} = pkgs.nixfmt;
    };
}
