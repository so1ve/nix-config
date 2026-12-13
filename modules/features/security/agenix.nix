{
  ray.features."security/agenix" = {
    nixos =
      _:
      {
        inputs,
        username,
        ...
      }:
      {
        imports = [ inputs.agenix.nixosModules.default ];

        nixpkgs.overlays = [
          (import ../../../pkgs/age-overlay.nix)
          inputs.agenix.overlays.default
        ];

        age.identityPaths = [ "/home/${username}/.config/agenix/identity" ];
      };

    home =
      _:
      {
        config,
        inputs,
        pkgs,
        ...
      }:
      {
        imports = [ inputs.agenix.homeManagerModules.default ];

        age.identityPaths = [ "${config.xdg.configHome}/agenix/identity" ];

        home.packages = [
          pkgs.age
          pkgs.agenix
        ];

        home.shellAliases.ae = "agenix -i ~/.config/agenix/identity -e";
      };
  };
}
