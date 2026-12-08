{ lib, ... }:
{
  ray.features."desktop/waywallen" = {
    requires.allOf = [ "desktop/niri" ];

    options.plugins = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Waywallen plugins";
    };

    home =
      { settings, ... }:
      { pkgs, ... }:
      {
        home.packages = [
          (pkgs.so1ve.waywallen.override {
            inherit (settings) plugins;
          })
        ];
      };
  };
}
