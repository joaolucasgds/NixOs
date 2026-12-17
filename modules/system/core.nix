{ lib, ... }:

{
    # These configs are standard across almost any machine i could own

    # Time & Locale
    time.timeZone = "America/Sao_Paulo";
    i18n.defaultLocale = "en_US.UTF-8";
    i18n.extraLocaleSettings = {
        LC_ADDRESS = "pt_BR.UTF-8";
        LC_IDENTIFICATION = "pt_BR.UTF-8";
        LC_MEASUREMENT = "pt_BR.UTF-8";
        LC_MONETARY = "pt_BR.UTF-8";
        LC_NAME = "pt_BR.UTF-8";
        LC_NUMERIC = "pt_BR.UTF-8";
        LC_PAPER = "pt_BR.UTF-8";
        LC_TELEPHONE = "pt_BR.UTF-8";
        LC_TIME = "pt_BR.UTF-8";
    };

    console.keyMap = "br-abnt2";

    # Audio (Pipewire)
    security.rtkit.enable = true;
    services.pipewire = {
        enable = true;
        alsa.enable = true;
        alsa.support32Bit = true;
        pulse.enable = true;

        # Android virtual microphone
        extraConfig.pipewire-pulse."androidmic" = {
            "pulse.cmd" = [
                {
                    cmd = "load-module";
                    args = "module-null-sink sink_name=phone_mic_sink sink_properties=device.description=PhoneMic";
                }
                {
                    cmd = "load-module";
                    args = "module-remap-source master=phone_mic_sink.monitor source_name=phone_mic_source source_properties=device.description=PhoneMicrophone";
                }
            ];
        };
    };

    # Make sudo ask for rootpw
    security.sudo.extraConfig = ''
        Defaults rootpw
    '';

    hardware.bluetooth.enable = true;

    documentation.nixos.enable = false;

    nix.settings = {
        substituters = lib.mkForce [
            "https://cache.nixos.org/"
        ];

        trusted-public-keys = lib.mkForce [
            "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        ];

        trusted-substituters = lib.mkForce [];
        trusted-users = lib.mkForce [ "root" ];

        extra-substituters = lib.mkForce [];
        extra-trusted-public-keys = lib.mkForce [];
        extra-trusted-substituters = lib.mkForce [];
        extra-trusted-users = lib.mkForce [];

        require-sigs = lib.mkForce true;
        accept-flake-config = lib.mkForce false;
        sandbox = lib.mkForce true;
        sandbox-fallback = lib.mkForce false;

        experimental-features = [ "nix-command" "flakes" ];
        auto-optimise-store = true;
        warn-dirty = false;
    };
    nix.extraOptions = lib.mkForce "";
}

