{ lib, hostvars, ... }:

let
    v = hostvars;
    bool = builtins.toJSON;

    columns = [
        [
            "=== HOST ==="
            "Host = ${v.host}"
            ""
            "=== SYSTEM ==="
            "Kernel = ${v.kernel}"
            "Desktop = ${v.desktop}"
            "Video = ${v.video}"
            "EAC = ${bool v.eac}"
        ]
        [
            "=== BOOTLOADER ==="
            "Timeout = ${toString v.bootloaderTimeout}"
            "Windows Boot Entry = ${v.windowsBootEntry}"
            ""
            "=== HARDWARE ==="
            "VM Tools = ${bool v.vmTools}"
            "Laptop = ${bool v.laptop}"
        ]
        [
            "=== MONITORS ==="
            "Primary = ${v.prMonitor}"
            "Secondary = ${v.seMonitor}"
            "Third = ${v.thMonitor}"
            "Fourth = ${v.foMonitor}"
            "Fifth = ${v.fiMonitor}"
            ""
            "=== BRIGHTNESS ==="
            "Display MBV = ${toString v.displayMBV}"
            "Laptop Display MBV = ${toString v.laptopDisplayMBV}"
        ]
    ];

    maximum = lib.foldl' lib.max 0;

    height = maximum (map builtins.length columns);

    formatColumn = column:
        let
            width = maximum (map builtins.stringLength column);
        in
            builtins.genList (i:
                let
                    line = if i < builtins.length column
                        then builtins.elemAt column i
                        else "";
                in
                    line + lib.concatStrings (
                        lib.replicate
                            (width - builtins.stringLength line)
                            " "
                    )
            ) height;

    formatted = map formatColumn columns;

    report = lib.concatStringsSep "\n" (
        builtins.genList (i:
            lib.concatStringsSep "    " (
                map (column: builtins.elemAt column i) formatted
            )
        ) height
    );

in

{
    system.extraDependencies = builtins.trace ("\n" + report + "\n") [];
}
