{
  ray.features."hardware/ryzen-boost" = {
    nixos =
      _:
      { pkgs, ... }:
      let
        ryzenBoostAcpi =
          pkgs.runCommand "ryzen-boost-acpi"
            {
              nativeBuildInputs = with pkgs; [
                acpica-tools
                cpio
              ];
            }
            ''
              mkdir -p "$out" kernel/firmware/acpi
              iasl -p ./ssdt-ryzen-boost "${./ryzen-boost/ssdt.asl}"
              cp ssdt-ryzen-boost.aml kernel/firmware/acpi/ssdt-ryzen-boost.aml
              find kernel | LC_ALL=C sort | cpio --reproducible -o -H newc > "$out/ssdt-ryzen-boost.cpio"
            '';
      in
      {
        boot.initrd.prepend = [ "${ryzenBoostAcpi}/ssdt-ryzen-boost.cpio" ];
      };
  };
}
