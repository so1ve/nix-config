{
  ray.features."desktop/media" = {
    nixos =
      _:
      { pkgs, ... }:
      {
        # FIXME: Remove this pin once the Bluetooth reconnect/A2DP regression is fixed upstream:
        # https://github.com/bluez/bluez/issues/2524
        hardware.bluetooth.package = pkgs.so1ve.bluez-5_86;

        services = {
          pulseaudio.enable = false;

          pipewire = {
            enable = true;
            alsa.enable = true;
            alsa.support32Bit = true;
            pulse.enable = true;
            wireplumber.extraConfig."50-bluetooth" = {
              "wireplumber.settings" = {
                "bluetooth.autoswitch-to-headset-profile" = false;
              };
              "monitor.bluez.properties" = {
                # High-bitrate dual-channel SBC-XQ causes packet drops on this
                # adapter and interferes with multipoint headsets.
                "bluez5.enable-sbc-xq" = false;
              };
            };
          };
        };

        security.rtkit.enable = true;
      };
  };
}
