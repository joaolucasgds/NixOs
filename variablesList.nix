vars@{
    kernel,
    desktop,
    video,
    bootloaderTimeout,
    windowsBootEntry,
    flatpak,
    vmTools,
    laptop,
    zram,
    gitSigningPubKey,
    prMonitor,
    seMonitor,
    thMonitor,
    foMonitor,
    fiMonitor,
    displayMBV,
    laptopDisplayMBV,
    host,
    eac
}:

assert builtins.isString kernel;
assert builtins.isString desktop;
assert builtins.isString video;
assert builtins.isInt bootloaderTimeout;
assert builtins.isString windowsBootEntry;
assert builtins.isBool vmTools;
assert builtins.isBool laptop;
assert builtins.isBool zram;
assert builtins.isBool flatpak;
assert builtins.isString gitSigningPubKey;
assert builtins.isString prMonitor;
assert builtins.isString seMonitor;
assert builtins.isString thMonitor;
assert builtins.isString foMonitor;
assert builtins.isString fiMonitor;
assert builtins.isInt displayMBV;
assert builtins.isInt laptopDisplayMBV;
assert builtins.isString host;
assert builtins.isBool eac;

vars

