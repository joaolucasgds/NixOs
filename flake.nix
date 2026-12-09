{
    description = "The best flake that's ever lived";

    inputs = {
        nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

        home-manager = { 
            url = "github:nix-community/home-manager";
            inputs.nixpkgs.follows = "nixpkgs";
        };

        nix-flatpak.url = "github:gmodena/nix-flatpak/latest";

        nvf = {
            url = "github:NotAShelf/nvf";
            inputs.nixpkgs.follows = "nixpkgs";
        };

        wallpapers = {
            url = "https://github.com/joaolucasgds/Wallpapers/releases/download/WallpapersV2/Wallpapers.tar.gz";
            flake = false;
        };

        lanzaboote = { 
            url = "github:nix-community/lanzaboote/v1.2.0";#Don't forget to change this version from time to time
            inputs.nixpkgs.follows = "nixpkgs";
        };

        zen-browser = {
            url = "github:0xc000022070/zen-browser-flake";
            inputs = {
                # IMPORTANT: To ensure compatibility with the latest Firefox version, use nixpkgs-unstable.
                nixpkgs.follows = "nixpkgs";
                home-manager.follows = "home-manager";
            };
        };

        metrolist = {
            url = "github:MetrolistGroup/Metrolist";
            inputs.nixpkgs.follows = "nixpkgs";
        };

        dms = {
            url = "github:AvengeMedia/DankMaterialShell/stable";
            inputs.nixpkgs.follows = "nixpkgs";
        };

        cachyos = {
            url = "github:xddxdd/nix-cachyos-kernel";
            # Doing this would introduce possible incompatibility, but i am afraid of package duplication
            # inputs.nixpkgs.follows = "nixpkgs";
        };
    };

    outputs = { nixpkgs, ... }@inputs: 
        let
            hostNameList = [ "LoqNix" ];
        in
    {
        nixosConfigurations = builtins.listToAttrs (map (host: {
            name = host;
            value = nixpkgs.lib.nixosSystem{
                system = "x86_64-linux";
                specialArgs = { 
                    inherit inputs;
                    hostvars = import ./hosts/${host}/variables.nix { choosenHost = host; };
                };
                modules = [
                    ./hosts/${host}/configuration.nix
                ];
            };
        })hostNameList);
    };
}
