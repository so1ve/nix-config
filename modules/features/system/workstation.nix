{
  ray.features."system/workstation" = {
    requires.allOf = [ "system/core" ];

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
          networkmanager.enable = true;
          nftables.enable = true;
          firewall.enable = true;
        };

        # Desktop services recover naturally when connectivity arrives, so do
        # not hold up boot waiting for NetworkManager to declare itself online.
        systemd.services.NetworkManager-wait-online.enable = false;

        services.fwupd.enable = true;
        services.printing.enable = true;

        users.users.${username}.extraGroups = [ "networkmanager" ];
      };
  };
}
