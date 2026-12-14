{config, lib, modulesPath, ...}: let
  cfg = config.components.server-minimal;
in {
  imports = [(modulesPath + "/profiles/minimal.nix")];

  options.components.server-minimal = {
    maxJobs = lib.mkOption {
      type = lib.types.ints.positive;
      default = 1;
      description = "Maximum number of simultaneous local Nix builds.";
    };
    cores = lib.mkOption {
      type = lib.types.ints.positive;
      default = 1;
      description = "CPU cores available to each local Nix build.";
    };
    downloadJobs = lib.mkOption {
      type = lib.types.ints.positive;
      default = 2;
      description = "Concurrent Nix substitutions.";
    };
  };

  config.nix.settings = {
    max-jobs = lib.mkDefault cfg.maxJobs;
    cores = lib.mkDefault cfg.cores;
    max-substitution-jobs = lib.mkDefault cfg.downloadJobs;
    auto-optimise-store = lib.mkDefault true;
  };
}
