{ choosenHost }:

let
    kernelList =  [ 
        "linuxPackages_latest"       #0
        "linuxPackages_zen"          #1 
        "linuxPackages_xanmod"       #2
        "linuxPackages_xanmod_latest"#3
        "linuxPackages-cachyos-eac"  #4
    ];
    desktopList = [ 
        "hyprland"#0 
        "gnome"   #1
        "none"    #2
    ];
    videoList = [ 
        "nvidia"#0
        "amd"   #1
        "intel" #2
    ];
    bootloaderTimeoutList = [
        0 #0
        5 #1
        10#2
    ];
    #                                                                                                       11
    windowsBootEntryList = [ "0000" "0001" "0002" "0003" "0004" "0005" "0006" "0007" "0008" "0009" "0010" "None"];

    #Setting here
    kernel = builtins.elemAt kernelList 0;
    desktop = builtins.elemAt desktopList 0;
    video = builtins.elemAt videoList 0;

    bootloaderTimeout = builtins.elemAt bootloaderTimeoutList 0;

    #efibootmgr to discover
    windowsBootEntry = builtins.elemAt windowsBootEntryList 4;
in

{
    host = builtins.trace "Host = ${choosenHost}" choosenHost;
    kernel = builtins.trace "Kernel = ${kernel}" kernel;
    desktop = builtins.trace "Desktop = ${desktop}" desktop;
    video = builtins.trace "Video = ${video}" video;
    bootloaderTimeout = builtins.trace "BLT = ${toString bootloaderTimeout}" bootloaderTimeout;
    windowsBootEntry = builtins.trace "WindowsBootEntry = ${windowsBootEntry}" windowsBootEntry;
    eac = kernel == "linuxPackages-cachyos-eac";

    #Then i set here too which is dumb, should only be one spot
    vmTools = false;
    laptop = true;

    #automatic github key would be better
    gitSigningPubKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAgZ1T0HJbldDUbQR1OwLym/46ECcYySP1VQslBTNjTt joaolucasgdesouza@gmail.com";

    # Monitor setup Details ||| grep . /sys/class/drm/*/status
    prMonitor = "HDMI-A-1";
    seMonitor = "eDP-1";
    thMonitor = "";
    foMonitor = "";
    fiMonitor = ""; 

    # Display minimun brightness value
    displayMBV= 0;
    laptopDisplayMBV = 50;

    #Would be cool if rebuild had a way to check for maintainerless pkgs
}

