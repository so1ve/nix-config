{
  ray.features = {
    "software/gaming" = {
      nixos =
        _:
        { pkgs, ... }:
        let
          endfieldWrap = pkgs.writeShellApplication {
            name = "endfield-wrap";
            runtimeInputs = [ pkgs.procps ];
            text = builtins.readFile ./gaming/endfield-wrap.sh;
          };

          # Keep the lsfg-vk implicit Vulkan layer opt-in (ENABLE_LSFGVK=1) so it
          # does not inject into unrelated Vulkan processes (QQ, Etch, launchers).
          lsfgVkOptIn =
            pkgs.runCommand "lsfg-vk-opt-in"
              {
                nativeBuildInputs = [ pkgs.jq ];
                inherit (pkgs.lsfg-vk) meta;
              }
              ''
                mkdir -p "$out/bin" "$out/lib" "$out/share/vulkan/implicit_layer.d"
                ln -s "${pkgs.lsfg-vk}/bin/"* "$out/bin/"
                ln -s "${pkgs.lsfg-vk}/lib/"* "$out/lib/"
                jq '.layer.enable_environment = { "ENABLE_LSFGVK": "1" }' \
                  "${pkgs.lsfg-vk}/share/vulkan/implicit_layer.d/VkLayer_LSFGVK_frame_generation.json" \
                  > "$out/share/vulkan/implicit_layer.d/VkLayer_LSFGVK_frame_generation.json"
              '';
        in
        {
          boot.kernelModules = [ "ntsync" ];

          environment.systemPackages = with pkgs; [
            endfieldWrap
            lsfgVkOptIn
            lsfg-vk-ui
          ];

          hardware.graphics.extraPackages = [ lsfgVkOptIn ];

          programs = {
            gamemode.enable = true;
            gamescope.enable = true;

            steam = {
              enable = true;
              extraPackages = [ lsfgVkOptIn ];
              extraCompatPackages = with pkgs; [
                dwproton-bin
                proton-ge-bin
              ];
            };
          };
        };

      home = _: {
        programs.mangohud.enable = true;
      };
    };

    "software/netease-cloud-game" = {
      requires.allOf = [ "software/chrome" ];
      nixos = _: {
        ray.chromeWebApps = [
          {
            url = "https://cg.163.com/";
            custom_name = "网易云游戏";
            appId = "jfmfhdlohbopnadjpiopnfkncjkjaihl";
          }
        ];
      };
    };

    "software/endfield-cloud-game" = {
      requires.allOf = [ "software/chrome" ];
      nixos = _: {
        ray.chromeWebApps = [
          {
            url = "https://endfield.hypergryph.com/cloud";
            custom_name = "云·终末地";
            appId = "jgjehckfkoefhaehfbpjfpeggilbkije";
          }
        ];
      };
    };

    "software/hmcl".home =
      _:
      { pkgs, ... }:
      let
        hmclScaled = pkgs.symlinkJoin {
          name = "hmcl-scaled";
          paths = [ pkgs.so1ve.hmcl ];
          nativeBuildInputs = [ pkgs.makeWrapper ];
          postBuild = ''
            # Intentionally kept at 2x scaling instead of 1.75 for better font rendering
            wrapProgram "$out/bin/hmcl" --set GDK_SCALE 2
          '';
        };
      in
      {
        home.packages = [ hmclScaled ];
      };
  };
}
