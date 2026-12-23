{ lib, ... }:

{
  ray.features."services/bluesky-pds" = {
    requires.allOf = [
      "security/agenix"
      "services/cloudflared"
    ];

    options = {
      autoStart = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Start the Bluesky PDS automatically.";
      };

      domain = lib.mkOption {
        type = lib.types.str;
        description = "Public hostname served by the Bluesky PDS.";
      };

      port = lib.mkOption {
        type = lib.types.port;
        default = 3002;
        description = "Local port the Bluesky PDS listens on.";
      };

      environmentSecret = lib.mkOption {
        type = lib.types.str;
        default = "bluesky-pds-env";
        description = "Declared agenix secret containing PDS runtime secrets.";
      };

      crawlers = lib.mkOption {
        type = lib.types.str;
        default = "https://bsky.network";
        description = "Comma-separated ATProto relay/crawler URLs.";
      };

      blobUploadLimit = lib.mkOption {
        type = lib.types.str;
        default = "52428800";
        description = "Maximum uploaded blob size in bytes.";
      };

      recoveryDidKey = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Optional offline cold recovery public key (did:key:...) prepended to did:plc rotationKeys.";
      };
    };

    nixos =
      { settings, ... }:
      {
        config,
        featureEnabled,
        pkgs,
        ...
      }:
      {
        services.bluesky-pds = {
          enable = true;
          package = pkgs.so1ve.bluesky-pds;
          pdsadmin.enable = true;
          goat.enable = true;
          environmentFiles = [ config.age.secrets.${settings.environmentSecret}.path ];
          settings = {
            PDS_HOSTNAME = settings.domain;
            PDS_PORT = settings.port;
            PDS_DATA_DIRECTORY = "/var/lib/pds";
            PDS_BLOBSTORE_DISK_LOCATION = "/var/lib/pds/blocks";
            PDS_INVITE_REQUIRED = "true";
            PDS_CRAWLERS = settings.crawlers;
            PDS_BLOB_UPLOAD_LIMIT = settings.blobUploadLimit;
            PDS_RECOVERY_DID_KEY = settings.recoveryDidKey;
            PDS_SPACES_MIGRATION_JITTER_WINDOW_MS = "0";
          };
        };

        systemd.services.bluesky-pds = {
          wantedBy = lib.mkForce (lib.optional settings.autoStart "multi-user.target");
          restartTriggers = [ config.age.secrets.${settings.environmentSecret}.file ];
        };
      }
      // lib.optionalAttrs (featureEnabled "services/uptarn-agent" && settings.autoStart) {
        ray.uptarn.unitChecks = [
          {
            key = "bluesky-pds";
            label = "Bluesky PDS";
            group = "services";
            unit = "bluesky-pds.service";
          }
        ];
      };
  };
}
