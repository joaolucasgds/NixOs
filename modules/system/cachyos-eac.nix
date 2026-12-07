{ inputs, pkgs, ... }:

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

    environment.systemPackages = [
        pkgs.sbctl
    ];
}
