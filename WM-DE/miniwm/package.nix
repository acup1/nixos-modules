# Use the host libraries so that wlroots and the NixOS graphics driver
# load the same glibc and Mesa ABI. The source and Cargo lock stay pinned.
{pkgs}: let
  rev = "f4011be0984d27f3d7cc0750ce117daa75ce13d5a915052e62f55d7598a870e2";
  src = builtins.fetchTarball {
    name = "source";
    url = "https://codeload.github.com/acup1/miniwm/tar.gz/${rev}";
    sha256 = "sha256-clVUpilJSfkNsKhBS7cJsv8qN+DSxTF0XbxXDZXFf44=";
  };
in
  pkgs.callPackage (src + "/package.nix") {}
