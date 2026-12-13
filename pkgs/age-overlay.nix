# FIXME: Remove this overlay once age 1.4.0 is in nixpkgs
_: prev: {
  age = prev.age.overrideAttrs (
    finalAttrs: old: {
      version = "1.4.0";
      src = old.src.override {
        tag = "v${finalAttrs.version}";
        hash = "sha256-nigbTdhVWlG9Hc6zuMg2Fdxub3AxMul9YIlV1yGhKtA=";
      };
    }
  );
}
