{ config, lib, ... }:

{
    home.activation.metrolistSettings =
        lib.hm.dag.entryAfter [ "writeBoundary" ] ''
            CONFIG_DIR="${config.xdg.configHome}/metrolist"
            SETTINGS="$CONFIG_DIR/settings.properties"

            mkdir -p "$CONFIG_DIR"
            touch "$SETTINGS"

            sed -i \
                -e '/^matugenTheme=/d' \
                -e '/^minimizeToTrayOnClose=/d' \
                -e '/^desktopTrayToggleOnClick=/d' \
                "$SETTINGS"

            cat >> "$SETTINGS" <<EOF

            matugenTheme=true
            minimizeToTrayOnClose=true
            desktopTrayToggleOnClick=true
            EOF
        '';
}
