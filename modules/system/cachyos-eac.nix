{ inputs, pkgs, lib, ... }:

{
    imports = [
        inputs.cachyos.nixosModules.cachyos-eac
        inputs.cachyos.nixosModules.epic-eac
        ./cachyos-eac-enrollment.nix
    ];

    nixpkgs.overlays = [
        inputs.cachyos.overlays.pinned
    ];

    cachyos-eac.enable = true;
    services.epic-eac.enable = true;

    # Delegate LSM configuration to CachyOS EAC and not nixos implict security module
    security.lsm = lib.mkForce [];

    # Fix systemdboot list order
    boot.loader.systemd-boot.sortKey = "cachyos";

    environment.systemPackages = [
        pkgs.sbctl
    ];
}
