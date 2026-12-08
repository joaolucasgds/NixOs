{ inputs, pkgs, lib, ... }:

{
    imports = [
        inputs.cachyos.nixosModules.cachyos-eac
        inputs.cachyos.nixosModules.epic-eac
    ];

    nixpkgs.overlays = [
        inputs.cachyos.overlays.pinned
    ];

    cachyos-eac.enable = true;
    services.epic-eac.enable = true;

    # Delegate LSM configuration to CachyOS EAC and not nixos implict security module
    security.lsm = lib.mkForce [];

    environment.systemPackages = [
        pkgs.sbctl
    ];
}
