{ pkgs, ... }:

let
    signingKey = pkgs.cachyosKernels.cachyos-eac-signing-key;
    certificate = "${signingKey}/cachyos-eac-ca.crt";
    script = ./scripts/cachyos-eac-enroll.py;

    # Use the standard sbctl hierarchy, without inheriting unrelated db additions.
    sbctlConfig = pkgs.writeText "cachyos-eac-sbctl.conf" ''
        keydir: /var/lib/sbctl/keys
        guid: /var/lib/sbctl/GUID
        files_db: /var/lib/sbctl/files.json
        bundles_db: /var/lib/sbctl/bundles.json
        landlock: true
        db_additions: []
    '';

    # Pure build-time check: never access EFI variables in the build sandbox.
    certificateCheck = pkgs.runCommand "cachyos-eac-certificate-verified" {
        nativeBuildInputs = [ pkgs.python3 pkgs.openssl ];
    } ''
        python3 ${script} ${certificate} ${sbctlConfig} --certificate-only
        touch "$out"
    '';

    enrollment = pkgs.writeShellApplication {
        name = "cachyos-eac-enroll";
        runtimeInputs = with pkgs; [ python3 openssl sbctl coreutils ];
        text = ''
            test -f ${certificateCheck}
            exec python3 ${script} ${certificate} ${sbctlConfig} "$@"
        '';
    };
in
{
    # Only imported in EAC mode. Not exposed as a user command.
    boot.loader.systemd-boot.extraInstallCommands = ''
        ${enrollment}/bin/cachyos-eac-enroll
    '';
}
