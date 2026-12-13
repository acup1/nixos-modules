# Use the host libraries so that wlroots and the NixOS graphics driver
# load the same glibc and Mesa ABI. The source and Cargo lock stay pinned.
{pkgs}: let
  rev = "365d48bf3c32ac3645036de9109c13cb9ee589cd8a675ec46a6e35b2c78abeb9";
  src = builtins.fetchTarball {
    name = "source";
    url = "https://codeload.github.com/acup1/miniwm/tar.gz/${rev}";
    sha256 = "sha256-yfXA5VVGMnwKZlmW1w8aFo13gorISLOLdc71YU96QNI=";
  };
in
  pkgs.callPackage (src + "/package.nix") {}
