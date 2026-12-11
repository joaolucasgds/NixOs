__:

{
    boot.kernelParams = [ "zswap.enabled=0" ];
    boot.kernel.sysctl."vm.swappiness" = 100;

    zramSwap = {
        enable = true;
        algorithm = "lz4";
        memoryPercent = 50;
        memoryMax = 8 * 1024 * 1024 * 1024;
        priority = 100;
    };
}

