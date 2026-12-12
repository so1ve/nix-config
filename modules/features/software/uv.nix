{ lib, ... }:
{
  ray.features."software/uv" = {
    options = {
      settings = lib.mkOption {
        type = lib.types.attrs;
        default = { };
        description = "Configuration written to uv.toml via programs.uv.settings.";
      };

      tools = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Tools to install declaratively with uv tool.";
      };

      pruneTools = lib.mkEnableOption "uninstalling uv tools not listed in tools";
    };

    home =
      { settings, ... }:
      {
        home.sessionPath = [ "$HOME/.local/bin" ];

        programs.uv = {
          enable = true;
          inherit (settings) settings;
          tool = {
            packages = settings.tools;
            prune = settings.pruneTools;
          };
        };
      };
  };
}
