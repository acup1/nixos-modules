# Use the host libraries so that wlroots and the NixOS graphics driver
# load the same glibc and Mesa ABI. The source and Cargo lock stay pinned.
{pkgs}: let
  rev = "255e05f05be1a1b9f7ff71eb34235e8003b0ac38abbeb95e0172d8dcf5b1562a";
  src = builtins.fetchTarball {
    name = "source";
    url = "https://codeload.github.com/acup1/miniwm/tar.gz/${rev}";
    sha256 = "sha256-lz6RKJlPg8e3ZcwzBb7CQZ1Wnn3ARnet/pkZ5Zz3I+U=";
  };
in
  pkgs.callPackage (src + "/package.nix") {}
