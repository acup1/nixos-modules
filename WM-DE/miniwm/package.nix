# Use the host libraries so that wlroots and the NixOS graphics driver
# load the same glibc and Mesa ABI. The source and Cargo lock stay pinned.
{pkgs}: let
  rev = "3acc4b89f92c65f4b9f25134e56c5f8404c3086686f9427cd9d807e665d1de1d";
  src = builtins.fetchTarball {
    name = "source";
    url = "https://codeload.github.com/acup1/miniwm/tar.gz/${rev}";
    sha256 = "sha256-kHqCtaqO7LqrrWIFEbaFV8zi5samL33Fw9NbUwG1s4I=";
  };
in
  pkgs.callPackage (src + "/package.nix") {}
