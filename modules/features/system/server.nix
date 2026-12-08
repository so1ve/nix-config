{
  ray.features."system/server" = {
    requires.allOf = [
      "system/core"
      "security/sudo"
      "software/tailscale"
    ];

    nixos =
      _:
      { username, ... }:
      {
        boot = {
          kernelModules = [ "tcp_bbr" ];
          kernel.sysctl = {
            "net.core.default_qdisc" = "fq";
            "net.ipv4.tcp_congestion_control" = "bbr";
            "net.ipv4.tcp_mtu_probing" = 1;
          };
        };

        networking = {
          nftables.enable = true;
          firewall.enable = true;
        };

        services = {
          openssh = {
            enable = true;
            settings = {
              AllowUsers = [ username ];
              AllowAgentForwarding = false;
              PasswordAuthentication = false;
              KbdInteractiveAuthentication = false;
              PermitRootLogin = "no";
            };
          };
        };
      };
  };
}
