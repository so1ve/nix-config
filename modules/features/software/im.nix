{
  ray.features = {
    "software/dingtalk".home =
      _:
      { pkgs, ... }:
      {
        home.packages = [ pkgs.so1ve.dingtalk ];
      };

    "software/qq".nixos =
      _:
      { inputs, ... }:
      {
        imports = [ inputs.linuxqq-wayland-fix.nixosModules.default ];

        programs.linuxqq-wayland-fix.enable = true;
      };

    "software/qq".home =
      _:
      {
        lib,
        osConfig,
        pkgs,
        ...
      }:
      let
        # Disable the global lsfg-vk implicit Vulkan layer; it segfaults QQ's
        # ANGLE Vulkan GPU process and forces a fallback that breaks screen share.
        qqLauncher = pkgs.writeShellScriptBin "linuxqq-wayland-fix" ''
          export DISABLE_LSFGVK="''${DISABLE_LSFGVK:-1}"
          exec ${osConfig.programs.linuxqq-wayland-fix.package}/bin/linuxqq-wayland-fix "$@"
        '';
      in
      {
        home.packages = [ qqLauncher ];

        xdg.desktopEntries.qq = {
          name = "QQ";
          comment = "QQ";
          exec = "${lib.getExe qqLauncher} %U";
          icon = "qq";
          terminal = false;
          categories = [ "Network" ];
          settings.StartupWMClass = "QQ";
        };

        # Hide the upstream repair entry after replacing the default QQ entry.
        xdg.dataFile."applications/linuxqq-wayland-fix.desktop".text = ''
          [Desktop Entry]
          Hidden=true
        '';
      };

    "software/telegram-web" = {
      requires.allOf = [ "software/chrome" ];
      nixos = _: {
        ray.chromeWebApps = [
          {
            url = "https://web.telegram.org/k/";
            custom_name = "Telegram Web";
            appId = "nigookeodlehlnjcpdfifmophdcbjoma";
          }
        ];
      };
    };

    "software/cinny" = {
      requires.allOf = [ "software/chrome" ];
      nixos = _: {
        ray.chromeWebApps = [
          {
            url = "https://app.cinny.in/";
            custom_name = "Cinny";
            appId = "bcngdmpegpihnheapppgoniglphkpfhm";
          }
        ];
      };
    };

    "software/discord" = {
      requires.allOf = [ "software/chrome" ];
      nixos = _: {
        ray.chromeWebApps = [
          {
            url = "https://discord.com/app";
            custom_name = "Discord";
            appId = "pliiebkcmokkgndfalahlmimanmbjlab";
          }
        ];
      };
    };

    "software/oopz" = {
      requires.allOf = [ "software/chrome" ];
      nixos = _: {
        ray.chromeWebApps = [
          {
            url = "https://web.oopz.cn/";
            custom_name = "Oopz";
            appId = "hgbpnngkjfhcnkdakkemekcknmjdhfkc";
          }
        ];
      };
    };

    "software/rust-zulip" = {
      requires.allOf = [ "software/chrome" ];
      nixos = _: {
        ray.chromeWebApps = [
          {
            url = "https://rust-lang.zulipchat.com/";
            custom_name = "Rust Zulip";
            appId = "doaomjibpoemjdfcplalmkmdhgaadood";
          }
        ];
      };
    };
  };
}
