{ lib, ... }:

{
  ray.features."services/alkin" = {
    requires.allOf = [ "services/cloudflared" ];

    options = {
      autoStart = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Start the Alkin gateway automatically.";
      };

      domain = lib.mkOption {
        type = lib.types.str;
        description = "Public hostname served by the Alkin gateway.";
      };

      port = lib.mkOption {
        type = lib.types.port;
        default = 3080;
        description = "Local port the Alkin gateway listens on.";
      };

      jetstreamUrl = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = "wss://jetstream2.us-east.bsky.network/subscribe";
        description = "Optional Jetstream WebSocket URL for live public record indexing.";
      };

      embeddingUrl = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Optional OpenAI-compatible embeddings API base URL.";
      };

      embeddingModel = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Optional embeddings model name when embeddingUrl is set.";
      };

      environmentSecret = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Optional declared agenix secret EnvironmentFile (e.g. for ALKIN_EMBEDDING_API_KEY).";
      };
    };

    nixos =
      { settings, ... }:
      {
        config,
        featureEnabled,
        inputs,
        ...
      }:
      let
        secret =
          if settings.environmentSecret != null then
            config.age.secrets.${settings.environmentSecret}
          else
            null;
      in
      {
        imports = [ inputs.alkin.nixosModules.default ];

        services.alkin = {
          enable = true;
          port = settings.port;
          publicUrl = "https://${settings.domain}";
          jetstreamUrl = settings.jetstreamUrl;
          embeddingUrl = settings.embeddingUrl;
          embeddingModel = settings.embeddingModel;
          environmentFiles = lib.optional (secret != null) secret.path;
        };

        systemd.services.alkin = {
          wantedBy = lib.mkForce (lib.optional settings.autoStart "multi-user.target");
          restartTriggers = lib.optional (secret != null) secret.file;
        };
      }
      // lib.optionalAttrs (featureEnabled "services/uptarn-agent" && settings.autoStart) {
        ray.uptarn.unitChecks = [
          {
            key = "alkin";
            label = "Alkin";
            group = "services";
            unit = "alkin.service";
          }
        ];
      };
  };
}
