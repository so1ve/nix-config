{ lib, ... }:

{
  ray.features."services/mx2tg" = {
    requires.allOf = [ "security/agenix" ];

    options = {
      autoStart = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Start the mx2tg bridge service automatically on boot.";
      };

      homeserver = lib.mkOption {
        type = lib.types.str;
        description = "Matrix homeserver base URL (e.g. https://matrix.so1ve.dev).";
      };

      userId = lib.mkOption {
        type = lib.types.str;
        description = "Matrix user ID that mx2tg logs in as (e.g. @i:so1ve.dev).";
      };

      supergroupId = lib.mkOption {
        type = lib.types.int;
        description = "Telegram Forum supergroup chat ID.";
      };

      allowedUserId = lib.mkOption {
        type = lib.types.int;
        description = "Telegram user ID allowed to send messages and run commands.";
      };

      deviceName = lib.mkOption {
        type = lib.types.str;
        default = "mx2tg";
        description = "Display name of the Matrix device.";
      };

      envSecret = lib.mkOption {
        type = lib.types.str;
        default = "mx2tg-env";
        description = "Declared agenix secret EnvironmentFile providing MX2TG_TELEGRAM_BOT_TOKEN (and optional MX2TG_* overrides).";
      };

      settings = lib.mkOption {
        type = lib.types.attrs;
        default = { };
        description = "Additional TOML configuration merged into /etc/mx2tg/config.toml.";
      };
    };

    nixos =
      { settings, ... }:
      {
        config,
        featureEnabled,
        inputs,
        pkgs,
        ...
      }:
      let
        pkg = inputs.mx2tg.packages.${pkgs.stdenv.hostPlatform.system}.default;
        tomlFormat = pkgs.formats.toml { };
        baseConfig = {
          data_dir = "/var/lib/mx2tg";
          log_level = "info";
          matrix = {
            inherit (settings) homeserver;
            user_id = settings.userId;
            device_name = settings.deviceName;
            auto_accept_dm_invites = true;
            encrypt_new_dms = true;
          };
          telegram = {
            supergroup_id = settings.supergroupId;
            allowed_user_id = settings.allowedUserId;
          };
          bridge = {
            auto_bridge_dms = true;
            sync_edits = true;
            sync_redactions = true;
            sync_reactions = true;
            sync_typing = true;
            sync_read_receipts = true;
          };
        };
        configFile = tomlFormat.generate "mx2tg.toml" (lib.recursiveUpdate baseConfig settings.settings);
      in
      {
        environment = {
          systemPackages = [ pkg ];
          etc."mx2tg/config.toml".source = configFile;
        };

        users = {
          users.mx2tg = {
            isSystemUser = true;
            group = "mx2tg";
            home = "/var/lib/mx2tg";
          };
          groups.mx2tg = { };
        };

        systemd.services.mx2tg = {
          description = "mx2tg Matrix to Telegram Forum Topics bridge";
          wantedBy = lib.optional settings.autoStart "multi-user.target";
          wants = [ "network-online.target" ];
          after = [
            "network-online.target"
          ]
          ++ lib.optional (featureEnabled "services/matrix") "tuwunel.service";
          restartTriggers = [
            configFile
            config.age.secrets.${settings.envSecret}.file
          ];
          serviceConfig = {
            Type = "simple";
            User = "mx2tg";
            Group = "mx2tg";
            StateDirectory = "mx2tg";
            StateDirectoryMode = "0700";
            EnvironmentFile = config.age.secrets.${settings.envSecret}.path;
            ExecStart = "${lib.getExe pkg} --config /etc/mx2tg/config.toml";
            Restart = "on-failure";
            RestartSec = "5s";
            NoNewPrivileges = true;
            ProtectSystem = "strict";
            ProtectHome = true;
            PrivateTmp = true;
            PrivateDevices = true;
            ProtectKernelTunables = true;
            ProtectKernelModules = true;
            ProtectControlGroups = true;
            RestrictNamespaces = true;
          };
        };
      }
      // lib.optionalAttrs (featureEnabled "services/uptarn-agent" && settings.autoStart) {
        ray.uptarn.unitChecks = [
          {
            key = "mx2tg";
            label = "mx2tg";
            unit = "mx2tg.service";
          }
        ];
      };
  };
}
