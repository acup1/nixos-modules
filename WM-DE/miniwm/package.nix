# Use the host libraries so that wlroots and the NixOS graphics driver
# load the same glibc and Mesa ABI. The source and Cargo lock stay pinned.
{pkgs}: let
  rev = "5e1d73155a204b5619063e23ffcb7f343d60a6df942bd089652f733714473f31";
  src = builtins.fetchTarball {
    name = "source";
    url = "https://codeload.github.com/acup1/miniwm/tar.gz/${rev}";
    sha256 = "sha256-R5sdunFLrhn62ixE6Qbc+prKRcWEBtU+j6AbX1F/Z3g=";
  };
in
  pkgs.callPackage (src + "/package.nix") {}
