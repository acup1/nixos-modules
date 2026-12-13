# Use the host libraries so that wlroots and the NixOS graphics driver
# load the same glibc and Mesa ABI. The source and Cargo lock stay pinned.
{pkgs}: let
  rev = "28237f19c41eb259eb59cd7242ab2e9ab4f010716614306f648e05f23979f8a0";
  src = builtins.fetchTarball {
    name = "source";
    url = "https://codeload.github.com/acup1/miniwm/tar.gz/${rev}";
    sha256 = "sha256-XC7e8Udr9k/VpVM5cjkfdYPcDjdXN+YSsC5sC/JtrIs=";
  };
in
  pkgs.callPackage (src + "/package.nix") {}
