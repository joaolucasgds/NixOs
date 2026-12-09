__:

{
    zramSwap = {
        enable = true;
        algorithm = "lz4";
        memoryPercent = 50;
        memoryMax = 8 * 1024 * 1024 * 1024;
        priority = 100;
    };
}

