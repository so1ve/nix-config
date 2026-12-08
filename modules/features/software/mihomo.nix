{
  ray.features."software/mihomo" = {
    requires.allOf = [
      "security/agenix"
      "software/chrome"
    ];

    nixos =
      _:
      {
        config,
        lib,
        pkgs,
        username,
        ...
      }:
      {
        age.secrets.mihomo-config.owner = username;

        services.mihomo = {
          enable = true;
          tunMode = true;
          processesInfo = true;
          configFile = config.age.secrets.mihomo-config.path;
          webui = pkgs.zashboard;
        };

        # Avoid making the first proxy startup depend on downloading its GeoIP
        # and GeoSite databases through a proxy that is not running yet.
        systemd.services.mihomo = {
          # Mihomo can initialize its TUN and listeners before connectivity is
          # established.  Waiting for DHCP here only delays the whole desktop.
          requires = lib.mkForce [ ];
          wants = [ "network.target" ];
          after = lib.mkForce [ "network.target" ];
          # Skip the startup IPv6 probe so TUN keeps IPv6 enabled even when
          # Mihomo boots before DHCP/RA assigns a global IPv6 address.
          environment.SKIP_SYSTEM_IPV6_CHECK = "1";
          restartTriggers = [ config.age.secrets.mihomo-config.file ];
          serviceConfig.BindReadOnlyPaths = [
            "${pkgs.dbip-country-lite.mmdb}:/var/lib/private/mihomo/Country.mmdb"
            "${pkgs.v2ray-domain-list-community}/share/v2ray/geosite.dat:/var/lib/private/mihomo/geosite.dat"
          ];
        };

        # Use systemd-resolved for Split DNS so Tailscale MagicDNS (~*.ts.net)
        # resolves directly over tailscale0 while all other queries go to Mihomo.
        services.resolved = {
          enable = true;
          settings.Resolve = {
            DNS = [ "127.0.0.1:1053" ];
            FallbackDNS = [ ];
            Domains = [ "~." ];
            DNSSEC = false;
            Cache = false;
            LLMNR = false;
            MulticastDNS = false;
          };
        };

        # Keep NetworkManager from pushing DHCP DNS servers into systemd-resolved
        # so non-Tailscale queries always flow through Mihomo's fake-ip resolver.
        networking.networkmanager.dns = lib.mkForce "none";

        # Strict reverse-path filtering can reject traffic routed through the
        # TUN interface.
        networking.firewall.checkReversePath = "loose";

        ray.chromeWebApps = [
          {
            url = "http://127.0.0.1:9090/ui/";
            custom_name = "Zashboard";
            appId = "mjpchadnnjebmmlokgplpbdaipbpiofb";
          }
        ];
      };

    home =
      _:
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        mihomoConfig = "/run/agenix/mihomo-config";
        zashboardAppId = "mjpchadnnjebmmlokgplpbdaipbpiofb";

        showZashboardSecret = pkgs.writeShellApplication {
          name = "zashboard-secret";
          runtimeInputs = [ pkgs.yq-go ];
          text = ''
            exec yq --unwrapScalar '.secret // ""' \
              ${lib.escapeShellArg mihomoConfig}
          '';
        };
      in
      {
        home.packages = [ showZashboardSecret ];

        xdg = {
          configFile."mihomo/config.yaml" = {
            source = config.lib.file.mkOutOfStoreSymlink mihomoConfig;
            force = true;
          };

          # Use Chrome's desktop ID so the declarative fallback and Chrome's
          # generated shortcut resolve to one application in the launcher.
          desktopEntries."chrome-${zashboardAppId}-Default" = {
            name = "Zashboard";
            exec = "google-chrome-stable --profile-directory=Default --app-id=${zashboardAppId}";
            icon = "${pkgs.zashboard}/pwa-512x512.png";
            terminal = false;
            categories = [ "Network" ];
            settings.StartupWMClass = "crx_${zashboardAppId}";
          };
        };
      };
  };
}
