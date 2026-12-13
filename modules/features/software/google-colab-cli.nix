{
  ray.features."software/google-colab-cli".home =
    _:
    { pkgs, ... }:
    {
      home.packages = [ pkgs.so1ve.google-colab-cli ];
    };
}
