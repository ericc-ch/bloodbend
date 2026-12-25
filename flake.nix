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
    in
    {
      packages.${system} = {
        inherit blood bloodbend;
        default = bloodbend;
      };

      # The package build runs check and test before it builds the binary.
      checks.${system}.default = bloodbend;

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
