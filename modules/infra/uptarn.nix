{
  config,
  inputs,
  lib,
  ...
}:

let
  inherit (lib) mkOption types;

  system = "x86_64-linux";
  pkgs = inputs.nixpkgs.legacyPackages.${system}.extend (import ../../pkgs/age-overlay.nix);
  cfg = config.ray.uptarn;

  nodeType = types.submodule {
    options = {
      id = mkOption {
        type = types.str;
        description = "Registered Uptarn node identifier.";
      };

      group = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Optional display group name for the node.";
      };

      isPublic = mkOption {
        type = types.nullOr types.bool;
        default = null;
        description = "Whether the node appears on the public status page (null leaves unchanged).";
      };

      primaryMount = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Mount path used for node disk summary (null sums all reported mounts).";
      };

      trafficResetDay = mkOption {
        type = types.nullOr (types.ints.between 1 31);
        default = null;
        description = "Day of month (1-31 UTC) when monthly traffic counters reset (null leaves unchanged).";
      };
    };
  };

  siteLinkType = types.submodule {
    options = {
      label = mkOption {
        type = types.str;
        description = "Display label for the status page navigation link.";
      };

      url = mkOption {
        type = types.str;
        description = "Target URL for the status page navigation link.";
      };
    };
  };

  jobType = types.submodule {
    options = {
      key = mkOption {
        type = types.str;
        description = "Stable push job key used for declarative reconciliation.";
      };

      label = mkOption {
        type = types.str;
        description = "Display label for the push job.";
      };

      schedule = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Optional human-readable schedule label.";
      };

      intervalSecs = mkOption {
        type = types.nullOr (types.ints.between 30 2592000);
        default = null;
        description = "Optional expected interval in seconds for server-side overdue alerts.";
      };

      graceSecs = mkOption {
        type = types.ints.between 30 604800;
        default = 3600;
        description = "Overdue grace window in seconds.";
      };
    };
  };

  monitorType = types.submodule {
    options = {
      id = mkOption {
        type = types.str;
        description = "Stable monitor identifier used for declarative reconciliation.";
      };

      name = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Display name of the monitor (required for hub-managed HTTP monitors; omit for agent-managed overrides).";
      };

      group = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Optional display group name for the monitor.";
      };

      url = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "HTTP(S) endpoint URL to probe (omit to override group/visibility on an agent-managed monitor).";
      };

      publicUrl = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Optional public link URL shown on the status page.";
      };

      method = mkOption {
        type = types.enum [
          "GET"
          "HEAD"
          "POST"
        ];
        default = "GET";
        description = "HTTP method used for probing.";
      };

      expectedStatusMin = mkOption {
        type = types.ints.between 100 599;
        default = 200;
        description = "Minimum acceptable HTTP status code.";
      };

      expectedStatusMax = mkOption {
        type = types.nullOr (types.ints.between 100 599);
        default = null;
        description = "Maximum acceptable HTTP status code (defaults to max(299, expectedStatusMin)).";
      };

      expectedBody = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Optional substring required in the HTTP response body.";
      };

      timeoutMs = mkOption {
        type = types.ints.between 500 30000;
        default = 8000;
        description = "HTTP probe timeout in milliseconds.";
      };

      intervalSecs = mkOption {
        type = types.ints.between 30 86400;
        default = 60;
        description = "Probe interval in seconds.";
      };

      enabled = mkOption {
        type = types.bool;
        default = true;
        description = "Whether the monitor is actively probed.";
      };

      isPublic = mkOption {
        type = types.nullOr types.bool;
        default = null;
        description = "Whether the monitor appears on the public status page (defaults to true for hub monitors; null leaves agent-managed visibility unchanged).";
      };
    };
  };

  renderNode =
    node:
    {
      inherit (node) id group;
      primary_mount = node.primaryMount;
    }
    // lib.optionalAttrs (node.isPublic != null) {
      is_public = node.isPublic;
    }
    // lib.optionalAttrs (node.trafficResetDay != null) {
      traffic_reset_day = node.trafficResetDay;
    };

  renderMonitor =
    mon:
    if mon.url == null then
      {
        inherit (mon) id group;
      }
      // lib.optionalAttrs (mon.isPublic != null) {
        is_public = mon.isPublic;
      }
      // lib.optionalAttrs (mon.publicUrl != null) {
        public_url = mon.publicUrl;
      }
    else
      assert lib.assertMsg (
        mon.name != null
      ) "ray.uptarn.monitors.${mon.id}: name is required when url is set";
      {
        inherit (mon)
          id
          name
          group
          url
          method
          enabled
          ;
        expected_status_min = mon.expectedStatusMin;
        timeout_ms = mon.timeoutMs;
        interval_secs = mon.intervalSecs;
        is_public = if mon.isPublic == null then true else mon.isPublic;
      }
      // lib.optionalAttrs (mon.publicUrl != null) {
        public_url = mon.publicUrl;
      }
      // lib.optionalAttrs (mon.expectedStatusMax != null) {
        expected_status_max = mon.expectedStatusMax;
      }
      // lib.optionalAttrs (mon.expectedBody != null) {
        expected_body = mon.expectedBody;
      };

  syncSpec =
    lib.optionalAttrs (cfg.hubUrl != null) {
      hub_url = cfg.hubUrl;
    }
    // lib.optionalAttrs (cfg.autoRegister != null) {
      auto_register = cfg.autoRegister;
    }
    // lib.optionalAttrs (cfg.siteTitle != null) {
      site_title = cfg.siteTitle;
    }
    // lib.optionalAttrs (cfg.siteLinks != null) {
      site_links = map (l: {
        inherit (l) label url;
      }) cfg.siteLinks;
    }
    // lib.optionalAttrs (cfg.nodes != null) {
      nodes = map renderNode cfg.nodes;
    }
    // lib.optionalAttrs (cfg.monitors != null) {
      monitors = map renderMonitor cfg.monitors;
    }
    // lib.optionalAttrs (cfg.jobs != null) {
      jobs = map (
        j:
        {
          inherit (j) key label;
          grace_secs = j.graceSecs;
        }
        // lib.optionalAttrs (j.schedule != null) {
          inherit (j) schedule;
        }
        // lib.optionalAttrs (j.intervalSecs != null) {
          interval_secs = j.intervalSecs;
        }
      ) cfg.jobs;
    };

  uptarnConfig = (pkgs.formats.json { }).generate "uptarn-config.json" syncSpec;

  uptarnCommand = pkgs.writeShellApplication {
    name = "uptarn-ctl";
    runtimeInputs = [
      cfg.package
      pkgs.coreutils
      pkgs.gnused
      pkgs.age
    ];
    text = ''
      set -euo pipefail

      token_tmp=""
      cleanup() {
        if [[ -n "$token_tmp" ]]; then
          rm -f "$token_tmp"
        fi
      }
      trap cleanup EXIT

      ${lib.optionalString (cfg.hubUrl != null) ''
        export UPTARN_SERVER="''${UPTARN_SERVER:-${cfg.hubUrl}}"
      ''}

      ${lib.optionalString (cfg.secretFile != null) ''
        if [[ -z "''${UPTARN_ADMIN_TOKEN:-}" && -z "''${UPTARN_ADMIN_TOKEN_FILE:-}" ]]; then
          identity="''${AGENIX_IDENTITY:-$HOME/.config/agenix/identity}"
          token_tmp="$(mktemp)"
          chmod 600 "$token_tmp"
          age -d -i "$identity" ${lib.escapeShellArg (toString cfg.secretFile)} \
            | sed -n 's/^admin_token:[[:space:]]*//p' \
            | tr -d "\"'\r" \
            > "$token_tmp"
          export UPTARN_ADMIN_TOKEN_FILE="$token_tmp"
        fi
      ''}

      cmd="''${1:-}"
      case "$cmd" in
        plan)
          shift
          uptarn sync ${uptarnConfig} --dry-run "$@"
          ;;
        apply)
          shift
          uptarn sync ${uptarnConfig} "$@"
          ;;
        config)
          cat ${uptarnConfig}
          ;;
        *)
          uptarn "$@"
          ;;
      esac
    '';
  };
in
{
  options.ray.uptarn = {
    package = mkOption {
      type = types.package;
      default = inputs.uptarn.packages.${system}.uptarn;
      description = "Uptarn CLI package used to reconcile the hub.";
    };

    hubUrl = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "https://status.example.com";
      description = "Base URL of the Uptarn hub.";
    };

    autoRegister = mkOption {
      type = types.nullOr types.bool;
      default = null;
      description = "Declarative auto-registration toggle (null leaves unchanged).";
    };

    siteTitle = mkOption {
      type = types.nullOr types.str;
      default = null;
      description = "Optional custom public status page title (null leaves unchanged).";
    };

    siteLinks = mkOption {
      type = types.nullOr (types.listOf siteLinkType);
      default = null;
      description = "Optional public status page header/footer links (null leaves unchanged).";
    };

    secretFile = mkOption {
      type = types.nullOr types.path;
      default = null;
      description = "Optional age-encrypted YAML file containing admin_token.";
    };

    nodes = mkOption {
      type = types.nullOr (types.listOf nodeType);
      default = null;
      description = "Ordered list of nodes and optional public visibility overrides.";
    };

    monitors = mkOption {
      type = types.nullOr (types.listOf monitorType);
      default = null;
      description = "Ordered list of hub-managed HTTP monitors.";
    };

    jobs = mkOption {
      type = types.nullOr (types.listOf jobType);
      default = null;
      description = "Optional list of hub-managed push jobs.";
    };
  };

  config.outputs = _: {
    packages.${system} = {
      uptarn = uptarnCommand;
      uptarn-config = uptarnConfig;
    };
  };
}
