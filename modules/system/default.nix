{ lib, hostvars, ... }:

{
    imports = [

        ./home.nix
        ./flatpak.nix
        ./fonts.nix
        ./inputmethod.nix
        ./services.nix
        ./firewall.nix
        ./garbage-collection.nix
        ./core.nix
        ./systempkgs.nix
        ./security.nix
        ./info.nix

    ] ++ lib.optionals hostvars.zram [
        ./zram.nix
    ] ++ lib.optionals (!hostvars.eac) [
        ./secureboot.nix
    ] ++ lib.optionals hostvars.eac [
        ./cachyos-eac.nix
    ] ++ lib.optionals hostvars.vmTools [
        ./vm.nix
    ] ++ lib.optionals ( hostvars.video == "nvidia") [
        ./nvidia.nix #Waiting for the day i can comment this out
    ] ++ lib.optionals hostvars.laptop [
        ./power-monitor.nix
    ];
}

