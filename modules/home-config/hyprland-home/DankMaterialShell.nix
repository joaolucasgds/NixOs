{ inputs, config, pkgs, ...}: 

{
    imports = [
        inputs.dms.homeModules.dank-material-shell
    ];

    programs.dank-material-shell = {
        enable = true;

        systemd = {
            enable = true;
            restartIfChanged = true;
        };

        managePluginSettings = true;
        plugins = {

            dankKDEConnect = {
                enable = true;
                src = "${pkgs.fetchFromGitHub {
                    owner = "duxlabs-dev";
                    repo = "dux-plugins";
                    rev = "f1a7714d97cca1da09d08ab488499a8d8a23794c";#github:f1a7714d97cca1da09d08ab488499a8d8a23794c
                    hash = "sha256-xdrjkkaByuyUFypgMLKdKs+9y0RdzqI1JTeUnx1lqp4=";#sha256-xdrjkkaByuyUFypgMLKdKs+9y0RdzqI1JTeUnx1lqp4=
                }}/DankKDEConnect";
            };

            wallpaperCarousel = {
                enable = true;
                src = "${pkgs.fetchFromGitHub {
                    owner = "motor-dev";
                    repo = "wallpaperCarousel";
                    rev = "0ed803b40736359d3b32aa9cd3aaf342b3695759";#github:0ed803b40736359d3b32aa9cd3aaf342b3695759
                    hash = "sha256-Il96KqrTNS00sQDpd2jX+NjgGa74RqKBELxE7sM5OO0=";#sha256-Il96KqrTNS00sQDpd2jX+NjgGa74RqKBELxE7sM5OO0= 
                }}";

                settings = {
                    wallpaperDirectory = "${config.home.homeDirectory}/Pictures/Wallpapers";
                };
            };
        };

        enableSystemMonitoring = true;     # System monitoring widgets (dgop)
        enableVPN = true;                  # VPN management widget
        enableDynamicTheming = true;       # Wallpaper-based theming (matugen)
        enableAudioWavelength = true;      # Audio visualizer (cava)
        enableCalendarEvents = true;       # Calendar integration (khal)
    };

    xdg.configFile."matugen/config.toml".text = ''
        [config]

        [templates.metrolist]
        input_path = "${pkgs.writeText "metrolist.properties"
            (builtins.readFile "${inputs.metrolist}/docs/matugen-template.properties")}"
        output_path = "${config.xdg.configHome}/metrolist/matugen.properties"
    '';
}

