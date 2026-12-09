{ pkgs, config, ... }:

{
    qt = {
        enable = true;
        platformTheme.name = "qtct";
    };

    dconf.settings = {
        "org/gnome/desktop/interface" = {
            color-scheme = "prefer-dark";
            gtk-theme = "adw-gtk3";
        };
    };

    home.packages = [
        pkgs.adw-gtk3 
        pkgs.adwaita-icon-theme
    ];

    #Putting this here so i never have to press the "Apply GTK colors" or "Apply QT colors" button on new installs
    xdg.configFile = {
        # Let GTK4 apps load the palette DMS generates for each wallpaper.
        "gtk-4.0/gtk.css".text = ''
            @import url("dank-colors.css");

            /* Proton VPN — Matugen integration */

            @define-color background-norm @window_bg_color;
            @define-color background-weak @card_bg_color;
            @define-color background-strong @sidebar_bg_color;

            @define-color primary @accent_color;

            @define-color interaction-norm @accent_bg_color;
            @define-color interaction-norm-hover shade(@accent_bg_color, 1.1);
            @define-color interaction-norm-active shade(@accent_bg_color, 0.9);

            @define-color interaction-weak @card_bg_color;
            @define-color interaction-weak-hover shade(@card_bg_color, 1.15);
            @define-color interaction-weak-active shade(@card_bg_color, 1.3);

            @define-color text-norm @window_fg_color;
            @define-color text-weak alpha(@window_fg_color, 0.7);
            @define-color text-hint alpha(@window_fg_color, 0.5);
            @define-color text-disabled alpha(@window_fg_color, 0.3);
            @define-color text-invert @window_bg_color;

            @define-color link-norm @accent_color;
            @define-color link-hover shade(@accent_color, 1.1);
            @define-color link-active shade(@accent_color, 0.9);

            @define-color field-norm @view_bg_color;
            @define-color border-norm alpha(@window_fg_color, 0.2);
            @define-color border-weak alpha(@window_fg_color, 0.1);
            @define-color focus-ring @accent_color;

            .proton-app button.primary:not(:disabled) {
                color: @accent_fg_color;
            }

            .proton-app entry text selection,
            .proton-app treeview.view:selected {
                color: @accent_fg_color;
            }
        '';

        "gtk-3.0/gtk.css".text = ''
            @import url("dank-colors.css");
        '';

        # Use the native qt6ct palette for apps such as hyprland-share-picker.
        "qt6ct/qt6ct.conf".text = ''
            [Appearance]
            custom_palette=true
            color_scheme_path=${config.xdg.configHome}/qt6ct/colors/matugen.conf
        '';

        # Expose the live KDE palette under the filename KDE Connect reads.
        "dms-kde/kdeglobals".source =
            config.lib.file.mkOutOfStoreSymlink
                "${config.xdg.dataHome}/color-schemes/DankMatugen.colors";
    };

    xdg.systemDirs.config = [ "${config.xdg.configHome}/dms-kde" ];
}
