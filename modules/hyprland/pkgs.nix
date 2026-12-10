{ pkgs, ... }:

{
    #Packages for hyprland rice
    environment.systemPackages = [
        pkgs.wl-kbptr
        pkgs.wlrctl
        pkgs.playerctl
    ];

    programs.kdeconnect.enable = true;
}
