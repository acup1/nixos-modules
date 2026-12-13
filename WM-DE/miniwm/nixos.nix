{lib, ...}: {
  imports = [
    ../common/nixos.nix
    (import ../../lib/component-packages.nix "miniwm" "system")
  ] ++ lib.filesystem.listFilesRecursive ./configuration;
}
