{
  ray.features."system/performance" = {
    nixos = _: {
      boot = {
        kernelParams = [
          "zswap.enabled=1"
          "zswap.compressor=zstd"
          "zswap.max_pool_percent=20"
          "zswap.shrinker_enabled=1"
        ];
        kernel.sysctl = {
          "vm.swappiness" = 60;
          "vm.page-cluster" = 0;
          "vm.vfs_cache_pressure" = 100;
        };
      };

      services.scx-loader = {
        enable = true;
        config = {
          default_sched = "scx_lavd";
          scheds.scx_lavd.auto_mode = [ "--autopower" ];
        };
      };

      systemd.settings.Manager = {
        DefaultTimeoutStartSec = "15s";
        DefaultTimeoutStopSec = "10s";
      };
    };
  };
}
