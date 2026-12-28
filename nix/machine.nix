{ pkgs, ... }:
{
  virtualisation = {
    cores = 4;
    memorySize = 4096;
    qemu.options = [
      "-vga none"
      "-device virtio-gpu-pci"
    ];
  };
  hardware.graphics.enable = true;
  documentation.enable = false;
  nix.enable = false;
  security.pam.services.swaylock = { };
  services = {
    gnome.at-spi2-core.enable = true;
    speechd.enable = false;
  };
  users.users.alice = {
    isNormalUser = true;
    password = "secret";
  };
  fonts.packages = [ pkgs.dejavu_fonts ];
}
