# Use the host libraries so that wlroots and the NixOS graphics driver
# load the same glibc and Mesa ABI. The source and Cargo lock stay pinned.
{pkgs}: let
  rev = "db4d71d73a2076611b452ccce6d8bff0bba9d30edb119b370328d2b12fe53537";
  src = builtins.fetchTarball {
    name = "source";
    url = "https://codeload.github.com/acup1/miniwm/tar.gz/${rev}";
    sha256 = "sha256-74TlRw5e0/y0e2/BpdtKX1wgvIWz2hmNNCIHAKlQnOI=";
  };
in
  pkgs.callPackage (src + "/package.nix") {}
