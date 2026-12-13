{pkgs, ...}: let
  miniwm = import ../package.nix {inherit pkgs;};
  session = import ../session.nix {
    inherit pkgs;
    name = "miniwm";
    title = "miniWM";
    command = "${miniwm}/bin/miniwm";
  };
in {
  imports = [(import ../../../lib/package-options.nix "miniwm" [{
    id = "miniwm";
    package = miniwm;
    definitions.services.displayManager.sessionPackages = [session];
  }])];
}
