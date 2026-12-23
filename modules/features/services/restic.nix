{ lib, ... }:

let
  volumePolicyType = lib.types.submodule {
    options = {
      exclude = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Exclude patterns relative to the volume.";
      };

      requiredFiles = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Files that must exist and be nonempty before backing up.";
      };
    };
  };
in
{
  ray.features."services/restic" = {
    multiple = true;

    requires = settings: {
      allOf = [
        "security/agenix"
      ]
      ++ lib.optional (settings.podman.all || settings.podman.volumes != { }) "virtualisation/podman";
    };

    options = {
      mountPoint = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "NFS mount point that holds the Restic repository.";
      };

      repository = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Direct Restic repository URL (mutually exclusive with mountPoint).";
      };

      rcloneConfigSecret = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Declared agenix secret containing the rclone configuration.";
      };

      rcloneOptions = lib.mkOption {
        type = lib.types.attrsOf (
          lib.types.oneOf [
            lib.types.str
            lib.types.bool
          ]
        );
        default = { };
        description = "Rclone options passed to Restic via RCLONE_* environment variables.";
      };

      passwordSecret = lib.mkOption {
        type = lib.types.str;
        default = "restic-password";
        description = "Declared agenix secret containing the Restic repository password.";
      };

      compression = lib.mkOption {
        type = lib.types.enum [
          "auto"
          "max"
          "off"
        ];
        default = "auto";
        description = "Restic backup compression mode.";
      };

      paths = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Directories to back up.";
      };

      requiredFiles = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Files that must exist and be nonempty before backing up.";
      };

      exclude = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Restic exclude patterns.";
      };

      schedule = lib.mkOption {
        type = lib.types.str;
        default = "daily";
        description = "Calendar expression for the backup timer.";
      };

      pruneOpts = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Retention options passed to restic forget.";
      };

      podman = {
        all = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Back up all declared Podman volumes on the host.";
        };

        volumes = lib.mkOption {
          type = lib.types.attrsOf volumePolicyType;
          default = { };
          description = "Declared Podman volumes to back up, with optional per-volume settings.";
        };
      };
    };

    nixos =
      { name, settings }:
      {
        config,
        featureEnabled,
        pkgs,
        ...
      }:
      let
        inherit (settings) mountPoint;
        host = config.networking.hostName;
        unit = "restic-backups-${name}";
        runtime = "/run/${unit}";
        exports = "${runtime}/sqlite";
        secret = settings.passwordSecret;
        repository = if mountPoint != null then "${mountPoint}/restic" else settings.repository;
        hasPodman = settings.podman.all || settings.podman.volumes != { };
        declaredVolumes = if hasPodman then config.virtualisation.quadlet.volumes else { };
        selectedVolumes =
          if settings.podman.all then
            declaredVolumes
          else
            lib.getAttrs (builtins.attrNames settings.podman.volumes) declaredVolumes;
        volumeData = volume: "/var/lib/containers/storage/volumes/${volume.podmanName}/_data";
        paths = settings.paths ++ map volumeData (builtins.attrValues selectedVolumes);
        volumePolicyPaths =
          key:
          builtins.concatLists (
            lib.mapAttrsToList (
              volumeName: policy: map (path: "${volumeData declaredVolumes.${volumeName}}/${path}") policy.${key}
            ) settings.podman.volumes
          );
        exclude = settings.exclude ++ volumePolicyPaths "exclude";
        requiredFiles = settings.requiredFiles ++ volumePolicyPaths "requiredFiles";
        snapshotConfig = pkgs.writeText "${unit}-sqlite.json" (
          builtins.toJSON {
            roots =
              if mountPoint == null then
                paths
              else
                lib.filter (path: path != mountPoint && !lib.hasPrefix "${mountPoint}/" path) paths;
            ignoredDirectories = exclude;
          }
        );
        rcloneWrapper = pkgs.writeShellApplication {
          name = "restic-rclone-${name}";
          runtimeInputs = [
            pkgs.coreutils
            pkgs.rclone
          ];
          text = ''
            umask 077
            dir="''${RESTIC_CACHE_DIR:-/tmp}"
            mkdir -p "$dir"
            conf="$dir/rclone.conf"
            install -m 0600 ${
              lib.escapeShellArg config.age.secrets.${settings.rcloneConfigSecret}.path
            } "$conf.$$"
            mv -f "$conf.$$" "$conf"
            export RCLONE_CONFIG="$conf"
            exec rclone "$@"
          '';
        };
      in
      {
        assertions = [
          {
            assertion = (settings.mountPoint != null) != (settings.repository != null);
            message = "services/restic (${name}): set exactly one of mountPoint or repository";
          }
        ];

        services.restic.backups.${name} = {
          inherit repository exclude;
          inherit (settings) pruneOpts;
          passwordFile = config.age.secrets.${secret}.path;
          initialize = true;
          paths = paths ++ [ exports ];
          timerConfig = {
            OnCalendar = settings.schedule;
            Persistent = true;
          };
          extraBackupArgs = [
            "--compression=${settings.compression}"
            "--one-file-system"
            "--exclude-caches"
            "--exclude-file=${runtime}/sqlite-excludes"
          ];
          backupPrepareCommand = ''
            #!${pkgs.runtimeShell}
            set -euo pipefail
            umask 077
            ${lib.optionalString (mountPoint != null) ''

              if ! source=$(${lib.getExe' pkgs.util-linux "findmnt"} -rn -t nfs,nfs4 -o SOURCE --target ${lib.escapeShellArg mountPoint}) \
                || [[ "$source" != ${lib.escapeShellArg config.fileSystems.${mountPoint}.device} ]]; then
                echo "Expected the configured NFS export at "${lib.escapeShellArg mountPoint} >&2
                exit 1
              fi
            ''}
            ${lib.concatMapStringsSep "\n" (path: "test -d ${lib.escapeShellArg path}") paths}
            ${lib.concatMapStringsSep "\n" (path: "test -s ${lib.escapeShellArg path}") requiredFiles}
            ${lib.getExe pkgs.python3} ${./restic/snapshot-sqlite.py} \
              ${snapshotConfig} ${exports} ${runtime}/sqlite-excludes
          '';
          runCheck = true;
        }
        // lib.optionalAttrs (settings.rcloneConfigSecret != null) {
          extraOptions = [ "rclone.program=${lib.getExe rcloneWrapper}" ];
        }
        // lib.optionalAttrs (settings.rcloneOptions != { }) {
          inherit (settings) rcloneOptions;
        };

        systemd.services.${unit} = {
          serviceConfig.RuntimeDirectoryMode = "0700";
        }
        // lib.optionalAttrs (mountPoint != null) {
          unitConfig.RequiresMountsFor = [ mountPoint ];
        };
      }
      // lib.optionalAttrs (featureEnabled "services/uptarn-agent") {
        ray.uptarn.timerJobs = [
          {
            key = "restic-${name}";
            label = "${host} Restic (${name})";
            unit = "${unit}.service";
            timer = "${unit}.timer";
            inherit (settings) schedule;
          }
        ];
      };
  };
}
