{config, lib, ...}: let
  keys = {
    cuda-maintainers = "0dq3bujKpuEPMCX6U4WylrUD8RtTaDL9aNMvl/fZYmo=";
    devenv = "w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw=";
    hyprland = "a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc=";
    nix-community = "mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs=";
  };
  enabled = lib.filter (name: config.components.cachix.providers.${name}) (lib.attrNames keys);
  urls = map (name: "https://${name}.cachix.org") enabled;
in {
  options.components.cachix.providers = lib.mapAttrs (
    name: _: lib.mkEnableOption "the ${name} Cachix cache"
  ) keys;

  config.nix.settings = lib.mkIf (enabled != []) {
    substituters = urls;
    trusted-substituters = urls;
    trusted-public-keys = map (name: "${name}.cachix.org-1:${keys.${name}}") enabled;
  };
}
